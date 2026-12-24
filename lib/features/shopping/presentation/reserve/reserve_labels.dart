import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/features/handover_confirmation/presentation/declaration_labels.dart'
    show firstNameOf;
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart'
    show BidPaymentMethod;
import 'package:dony/features/shopping/bloc/shopping_reserve_cubit.dart';
import 'package:dony/features/shopping/domain/shopping_price_display.dart';
import 'package:dony/l10n/l10n.dart';

/// Au-delà, « Réserver {prénom} » ne tient plus sur une ligne à 360 dp.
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

/// « Réserver Moussa » : titre de l'écran et bouton d'envoi.
String reserveTitle(AppLocalizations l, AnnouncementModel trip) {
  final first = firstNameOf(trip.traveler?.displayName);
  return first.isEmpty || first.length > _maxNameLength
      ? l.shoppingReserveTitleGeneric
      : l.shoppingReserveTitle(first);
}

/// Boutique de la liste, à défaut le site de son premier article.
String reserveMerchant(AppLocalizations l, ShoppingReserveState state) {
  final name =
      state.draft.merchantName?.trim() ??
      state.items.firstOrNull?.merchantName.trim() ??
      '';
  return name.isEmpty ? l.shoppingReserveShop : name;
}

/// Ligne « Paiement du transport ».
String reserveMethodLine(AppLocalizations l, ShoppingReserveState state) =>
    switch (state.method) {
      BidPaymentMethod.cash => l.shoppingReserveByCash,
      BidPaymentMethod.mobileMoney => l.shoppingReserveByMobileMoney(
        reserveTravelerMid(l, state.trip),
      ),
      null => l.shoppingReserveMissingMethod,
      _ => l.shoppingReserveByCard(reserveTravelerMid(l, state.trip)),
    };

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
