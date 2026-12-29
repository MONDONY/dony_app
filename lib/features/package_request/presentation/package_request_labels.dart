import 'package:dony/core/pricing/commission_pricing.dart';
import 'package:dony/features/package_request/data/models/package_request_search_item.dart';
import 'package:dony/features/package_request/data/models/parcel_size.dart';
import 'package:dony/features/package_request/data/models/payment_method.dart';
import 'package:dony/features/package_request/data/models/price_display.dart';
import 'package:dony/features/package_request/data/models/price_estimate.dart';
import 'package:dony/features/package_request/data/models/thread_pricing.dart';
import 'package:dony/features/package_request/data/package_request_limits.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:intl/intl.dart';

/// Libellé affiché d'une taille de colis.
extension ParcelSizeL10n on ParcelSize {
  String label(AppLocalizations l) => switch (this) {
    ParcelSize.small => l.parcelSizeSmall,
    ParcelSize.medium => l.parcelSizeMedium,
    ParcelSize.large => l.parcelSizeLarge,
  };
}

/// Libellé affiché du badge de confiance d'une estimation de prix
/// (`make_offer_bottom_sheet.dart`, `_EstimationBanner`). `wireName`
/// (`HIGH`/`MEDIUM`/`LOW`) reste la valeur de donnée utilisée pour le mapping
/// de couleur du badge — seul l'affichage passe par cette extension.
extension PriceEstimateConfidenceL10n on PriceEstimateConfidence {
  String confidenceLabel(AppLocalizations l) => switch (this) {
    PriceEstimateConfidence.high => l.negotiationMakeOfferConfidenceHigh,
    PriceEstimateConfidence.medium => l.negotiationMakeOfferConfidenceMedium,
    PriceEstimateConfidence.low => l.negotiationMakeOfferConfidenceLow,
  };
}

/// Libellé affiché d'un moyen de paiement.
extension PaymentMethodL10n on PaymentMethod {
  String label(AppLocalizations l) {
    switch (this) {
      case PaymentMethod.stripe:
        return l.paymentMethodCard;
      case PaymentMethod.cash:
        return l.paymentMethodCash;
      case PaymentMethod.wave:
        return 'Wave'; // i18n-ignore — nom de marque
      case PaymentMethod.orangeMoney:
        return 'Orange Money'; // i18n-ignore — nom de marque
      case PaymentMethod.mobileMoney:
        return l.paymentMethodMobileMoney;
    }
  }
}

/// Libellé de prix du fil de négociation, adapté au rôle du lecteur.
///
/// - Le voyageur voit son net : « Tu reçois 35,00 € ».
/// - L'expéditeur voit le brut qu'il paie : « Tu paies 39,20 € » ([gross],
///   montant du serveur, s'il est fourni ; sinon le brut servi pour le prix
///   courant du fil ou le calcul de [pricer], grille figée du fil ; taux
///   unique sans [pricer]).
String threadPriceLabel(
  AppLocalizations l,
  double net,
  double? gross,
  bool isTraveler, [
  String? currencyCode,
  ThreadPricer? pricer,
]) {
  if (isTraveler) {
    return l.requestThreadYouReceive(PriceDisplay.money(net, currencyCode));
  }
  final p = pricer ?? ThreadPricer(currency: currencyCode ?? 'EUR');
  final g = gross ?? p.servedGrossFor(net) ?? p.priceFor(net).gross;
  return l.requestThreadYouPay(PriceDisplay.money(g, currencyCode));
}

/// Fourchette de poids autorisée pour une demande d'envoi, dérivée de
/// [PackageRequestLimits] plutôt que retapée en dur.
String weightRangeLabel(AppLocalizations l) => l.requestWeightRange(
  formatKg(l, PackageRequestLimits.minWeightKg),
  formatKg(l, PackageRequestLimits.maxWeightKg),
);

/// Formate un poids en kilos — décimale unique avec le séparateur de la
/// langue (virgule en français, point en anglais), entier sans décimale.
/// Anciennement figé sur la virgule quelle que soit la langue.
String formatKg(AppLocalizations l, double v) =>
    NumberFormat('#0.#', l.localeName).format(v);

/// Nom de repli affiché quand le profil expéditeur n'a pas de nom (compte
/// invité, ancien payload sans `senderDisplayName`).
String senderFallbackName(AppLocalizations l) => l.requestSenderFallbackName;

/// Tolérance compacte « ±Nj » (« j » = jour, traduit en « d » en anglais).
/// Réutilisée par toutes les cartes de demande affichant une date souhaitée.
String toleranceCompactLabel(AppLocalizations l, int days) =>
    l.requestToleranceDays(days);

/// Nombre d'avis reçus par un expéditeur (« N avis » / « N reviews »).
String reviewCountLabel(AppLocalizations l, int count) =>
    l.requestReviewCount(count);

/// Date courte « jour/mois/année » sans mot. Le français garde l'ancien
/// rendu brut sans zéro de tête (`DateFormat.yMd` en ajoute un — 06/10/2026
/// au lieu de 6/10/2026 — ce qui changerait le texte affiché) ; l'anglais
/// utilise le squelette `yMd`, qui n'a pas de rendu antérieur à préserver.
String shortDayMonthYear(AppLocalizations l, DateTime date) =>
    l.localeName == 'fr'
    ? '${date.day}/${date.month}/${date.year}'
    : DateFormat.yMd(l.localeName).format(date);

/// Date courte « jour/mois » sans année ni mot. Même raison que
/// [shortDayMonthYear] : `DateFormat.Md('fr')` ajoute un zéro de tête que
/// l'ancien rendu n'avait pas.
String shortDayMonth(AppLocalizations l, DateTime date) => l.localeName == 'fr'
    ? '${date.day}/${date.month}'
    : DateFormat.Md(l.localeName).format(date);

/// Montant à afficher pour une demande et son libellé, `null` sans budget.
///
/// Vue par un voyageur, elle montre ce qu'il TOUCHE, le net (targetPriceEur),
/// frais de service Yadony exclus (payés par l'expéditeur). Repli : net déduit
/// du brut par la grille ; à défaut (brut sous le minimum de frais), le brut
/// sous l'ancien libellé « Budget ». Jamais net et brut ensemble : ça
/// révélerait le taux de commission par soustraction. [ownRequest] :
/// l'expéditeur lui-même voit le budget qu'il paie (brut).
({String label, double amount, bool isNet})? requestBudget(
  AppLocalizations l,
  PackageRequestSearchItem item, {
  bool ownRequest = false,
}) {
  final gross = item.grossPriceEur;
  final net = ownRequest
      ? null
      : item.targetPriceEur ?? _netFromGross(gross, item.currency);
  final amount = net ?? gross ?? item.targetPriceEur;
  if (amount == null) return null;
  return (
    label: net != null ? l.requestCardTravelerReceives : l.requestPublicBudget,
    amount: amount,
    isNet: net != null,
  );
}

/// Net du voyageur contenu dans [gross], `null` sans brut ou quand le brut ne
/// couvre pas le minimum de frais de la grille.
double? _netFromGross(double? gross, String? currency) {
  if (gross == null) return null;
  try {
    return netForSenderGross(gross, currency);
  } on Object {
    return null;
  }
}
