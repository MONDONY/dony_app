import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/features/handover_confirmation/presentation/declaration_labels.dart'
    show firstNameOf;
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart'
    show BidPaymentMethod;
import 'package:dony/features/matching/data/models/mobile_money_network.dart';
import 'package:dony/features/payments/data/payout_account_label.dart';
import 'package:dony/features/shopping/bloc/shopping_reserve_cubit.dart';
import 'package:dony/features/shopping/domain/shopping_price_display.dart';
import 'package:dony/l10n/l10n.dart';

/// Au-delà, « Envoyer à {prénom} » ne tient plus sur une ligne à 360 dp.
const int _maxNameLength = 18;

/// Prénom du voyageur en milieu de phrase, « le voyageur » sans prénom.
String reserveTravelerMid(AppLocalizations l, AnnouncementModel trip) {
  final first = firstNameOf(trip.traveler?.displayName);
  return first.isEmpty ? l.shoppingTravelerFallbackMid : first;
}

/// Prénom du voyageur en début de phrase, « Le voyageur » sans prénom.
String reserveTravelerStart(AppLocalizations l, AnnouncementModel trip) {
  final first = firstNameOf(trip.traveler?.displayName);
  return first.isEmpty ? l.shoppingTravelerFallback : first;
}

/// Prénom du voyageur, nul s'il est inconnu ou trop long pour une ligne.
String? _shortName(AnnouncementModel trip) {
  final first = firstNameOf(trip.traveler?.displayName);
  return first.isEmpty || first.length > _maxNameLength ? null : first;
}

/// « Réserver Moussa » : titre de l'écran.
String reserveTitle(AppLocalizations l, AnnouncementModel trip) =>
    switch (_shortName(trip)) {
      final String name => l.shoppingReserveTitle(name),
      null => l.shoppingReserveTitleGeneric,
    };

/// « Envoyer à Moussa » : bouton de la relecture.
String reserveSendLabel(AppLocalizations l, AnnouncementModel trip) =>
    switch (_shortName(trip)) {
      final String name => l.shoppingReserveSend(name),
      null => l.shoppingReserveSendGeneric,
    };

/// Question de l'étape affichée.
String reserveQuestion(AppLocalizations l, ShoppingReserveState state) =>
    switch (state.step) {
      ShoppingReserveStep.parcel => l.shoppingReserveParcelTitle(
        reserveTravelerMid(l, state.trip),
      ),
      ShoppingReserveStep.recipient => l.shoppingReserveWhoTitle(
        state.trip.arrivalCity,
      ),
      ShoppingReserveStep.method => l.shoppingReserveMethodTitle,
      ShoppingReserveStep.review => l.shoppingReserveReviewTitle,
    };

/// Ce qui éteint le bouton, dit juste au-dessus de lui ; nul quand la carte de
/// la liste le dit déjà à l'écran.
String? reserveMissingNote(
  AppLocalizations l,
  ShoppingReserveMissing missing, {
  required bool review,
}) => switch (missing) {
  ShoppingReserveMissing.items => review ? l.shoppingProposalNoItems : null,
  ShoppingReserveMissing.value => l.shoppingReserveMissingValue,
  ShoppingReserveMissing.recipientName || ShoppingReserveMissing.recipientPhone
      when review =>
    l.shoppingReserveMissingRecipient,
  ShoppingReserveMissing.recipientName => l.shoppingReserveMissingName,
  ShoppingReserveMissing.recipientPhone => l.shoppingReserveMissingPhone,
  ShoppingReserveMissing.method => l.shoppingReserveMissingMethod,
  ShoppingReserveMissing.price => l.shoppingReserveMissingPrice,
  ShoppingReserveMissing.customs => l.shoppingReserveMissingCustoms,
};

/// Boutique de la liste, à défaut le site de son premier article.
String reserveMerchant(AppLocalizations l, ShoppingReserveState state) {
  final name =
      state.draft.merchantName?.trim() ??
      state.items.firstOrNull?.merchantName.trim() ??
      '';
  return name.isEmpty ? l.shoppingReserveShop : name;
}

/// Moyen choisi, à la relecture : « Par carte, après son accord ».
String reserveMethodLine(AppLocalizations l, BidPaymentMethod? method) =>
    switch (method) {
      BidPaymentMethod.cash => l.shoppingReserveByCash,
      BidPaymentMethod.mobileMoney => l.shoppingReserveByMobileMoney,
      null => l.shoppingReserveNobody,
      _ => l.shoppingReserveByCard,
    };

String reserveMethodIcon(BidPaymentMethod? method) => switch (method) {
  BidPaymentMethod.cash => 'banknote',
  BidPaymentMethod.mobileMoney => 'smartphone',
  _ => 'credit-card',
};

/// Moyen proposé, à l'étape du paiement.
String reserveMethodTitle(AppLocalizations l, BidPaymentMethod method) =>
    switch (method) {
      BidPaymentMethod.cash => l.shoppingReserveMethodCash,
      BidPaymentMethod.mobileMoney => l.shoppingReserveMethodMobileMoney,
      _ => l.shoppingReserveMethodCard,
    };

/// Sous le moyen : quand, où, ou les opérateurs du voyageur ([networks], vides
/// tant qu'ils sont inconnus).
String reserveMethodHint(
  AppLocalizations l,
  BidPaymentMethod method,
  AnnouncementModel trip,
  List<MobileMoneyNetwork> networks,
) => switch (method) {
  BidPaymentMethod.cash => l.shoppingReserveMethodCashHint(trip.arrivalCity),
  BidPaymentMethod.mobileMoney =>
    networks.isEmpty
        ? l.shoppingReserveMethodMobileMoneyHint
        : _networkNames(networks),
  _ => l.shoppingReserveMethodCardHint(reserveTravelerMid(l, trip)),
};

/// « Wave, Orange Money » ; la même marque dans deux pays prend le code du
/// pays (« Orange CI, Orange SN »), comme sur la fiche du trajet.
String _networkNames(List<MobileMoneyNetwork> networks) => {
  for (final n in networks)
    brandCountryLabel(
      brand: n.brand,
      country: n.country,
      fallback: n.label,
      all: [for (final o in networks) (brand: o.brand, country: o.country)],
    ),
}.join(', ');

/// [amount] en [currency] dans la devise du lecteur (« 11 800 F CFA »), nul
/// quand c'est la même ou qu'aucun taux n'est connu.
String? reserveReaderPrice(double amount, String currency) {
  final converted = shoppingConvertedPrice(
    amount,
    currency,
    reader: shoppingReaderCurrency(),
  );
  return converted == null
      ? null
      : formatPriceIn(converted.amount, converted.currency.code);
}
