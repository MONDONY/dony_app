/// Motif d'identifiant accepté dans un lien profond paramétré : un UUID, rien
/// d'autre (même garde que les autres liens paramétrés : une correspondance
/// par simple préfixe laisserait passer `yadony://bids/../admin`).
final RegExp _uuidPattern = RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-'
  r'[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
);

/// Valeurs de `?action=` que la fiche du colis sait ouvrir (`/bids/:bidId`
/// dans `router.dart`) : régénération du code, encart du supplément, carte
/// de la modification, commande d'un achat en ligne accepté. Toute autre
/// valeur est retirée, la fiche s'ouvre alors simplement.
const kBidDetailDeepLinkActions = {
  'new-code',
  'supplement',
  'amendment',
  'shopping-order',
};

/// Résout `yadony://bids/{uuid}` (deeplink des notifications d'un colis côté
/// back, `NotificationDeeplink` : HANDOVER_CONFIRMATION_PENDING, BID_ACCEPTED,
/// TRIP_ARRIVED…) vers la fiche du colis, avec `?action=` quand le back
/// l'ajoute (`new-code`, `supplement`, `amendment`).
///
/// Seule la forme exacte à un segment est acceptée : les chemins plus longs
/// du même hôte (`/mobile-money/awaiting`, `/supplements/…`, `/amendments/…`)
/// restent à `resolveMobileMoneyAwaitingDeepLink`.
String? resolveBidDetailDeepLink(Uri uri) {
  if (uri.scheme != 'yadony' || uri.host != 'bids') return null;
  final segments = uri.pathSegments;
  if (segments.length != 1 || !_uuidPattern.hasMatch(segments.first)) {
    return null;
  }
  final action = uri.queryParameters['action'];
  final query = kBidDetailDeepLinkActions.contains(action)
      ? '?action=$action'
      : '';
  return '/bids/${segments.first}$query';
}
