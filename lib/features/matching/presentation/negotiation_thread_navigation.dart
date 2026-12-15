import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// Chemin du fil de négociation du prix d'un trajet (`/bids/:bidId/negotiation`).
String bidNegotiationThreadPath(String bidId) => '/bids/$bidId/negotiation';

/// Nombre d'écrans à refermer pour revenir à l'écran de [location] déjà
/// ouvert dans [matches] (pile du routeur, du bas vers le haut), nul s'il n'y
/// est pas ou s'il est déjà au-dessus.
///
/// Seule la pile racine est lue : un écran dans un onglet du shell ne se
/// retrouve pas en refermant des écrans plein écran. Comparé sur le chemin
/// seul (`?archived=true` compris dans le même écran) ; l'exemplaire le plus
/// haut l'emporte.
@visibleForTesting
int? popsBackTo(List<RouteMatchBase> matches, String location) {
  for (var i = matches.length - 1; i >= 0; i--) {
    final match = matches[i];
    if (match is ShellRouteMatch) continue;
    if (match.matchedLocation == location) {
      final pops = matches.length - 1 - i;
      return pops == 0 ? null : pops;
    }
  }
  return null;
}

/// Revient à l'écran de [location] s'il est déjà ouvert sous l'écran
/// courant, en refermant ceux qui le couvrent. Rend faux sans rien faire
/// s'il n'est pas dans la pile : à l'appelant de l'ouvrir.
bool popBackTo(BuildContext context, String location) {
  final router = GoRouter.maybeOf(context);
  if (router == null) return false;
  final pops = popsBackTo(
    router.routerDelegate.currentConfiguration.matches,
    location,
  );
  if (pops == null) return false;
  for (var i = 0; i < pops; i++) {
    router.pop();
  }
  return true;
}

/// Ouvre le fil de négociation de [bidId].
///
/// Recette du 15/12 (E3) : « Voir les propositions » du chat empilait un
/// second exemplaire du fil par-dessus le premier, resté ouvert dessous avec
/// des boutons d'un état dépassé (Accepter / Contre-proposer / Refuser après
/// l'accord). Si le fil est déjà dans la pile (chat ouvert par « Discuter »
/// depuis le fil, éventuellement par la fiche du colis), on y revient ; le
/// fil se relit en revenant au-dessus. Chat ouvert d'ailleurs (Messages,
/// notification) : le fil s'ouvre normalement.
void openBidNegotiationThread(BuildContext context, String bidId) {
  final path = bidNegotiationThreadPath(bidId);
  if (popBackTo(context, path)) return;
  unawaited(context.push<void>(path));
}
