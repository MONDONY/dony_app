import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/presentation/shopping_parcel_labels.dart';
import 'package:dony/l10n/l10n.dart';

/// Titre de l'écran : « Colis Zara », « Achat en ligne » sans nom de boutique.
String shoppingParcelTitle(AppLocalizations l, BidModel bid) {
  final merchant = bid.shopping?.merchantName.trim() ?? '';
  return merchant.isEmpty
      ? l.shoppingRequestTitleBare
      : l.shoppingParcelTitle(merchant);
}

/// Sous le nom de l'interlocuteur : le départ du voyageur, dit à celui qui lit.
/// Nul sans date.
String? shoppingParcelDepartureLine(
  AppLocalizations l,
  BidModel bid, {
  required bool isSender,
}) {
  final departure = bid.departureDate;
  if (departure == null) return null;
  final day = shoppingDayLabel(l, departure);
  if (bid.hasDeparted) return l.shoppingParcelLeft(day);
  return isSender ? l.shoppingParcelLeaves(day) : l.shoppingParcelYouLeave(day);
}
