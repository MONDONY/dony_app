import 'dart:async';

import 'package:dony/app/deep_link_gate.dart' show topRouteLocation;
import 'package:dony/app/external_parcel_deep_link.dart'
    show kExternalParcelLinkRoute;
import 'package:dony/app/open_deep_link.dart' show openLinkHosts;
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/company_stores/data/pending_invite_token_store.dart';
import 'package:dony/features/company_stores/presentation/invite_routes.dart';
import 'package:dony/features/notifications/notification_route_resolver.dart'
    show isShellTabRoute;
import 'package:go_router/go_router.dart';

final RegExp _uuidPattern = RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-'
  r'[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
);

/// [uri] a la forme d'un lien d'invitation d'équipe, valide ou non :
/// `https://yadony.com/i/…` (lien WhatsApp, App Link / lien universel) ou
/// `yadony://invite?…` (bouton « Ouvrir dans Yadony » de la page `/i/`).
bool isInviteLink(Uri uri) {
  if (uri.scheme == 'yadony') return uri.host == 'invite';
  return uri.scheme == 'https' &&
      openLinkHosts.contains(uri.host) &&
      uri.pathSegments.isNotEmpty &&
      uri.pathSegments.first == 'i';
}

/// Jeton porté par un lien d'invitation, ou `null` si [uri] n'a pas
/// exactement l'une des deux formes ou si le jeton n'a pas le bon format.
String? resolveInviteToken(Uri uri) {
  if (!isInviteLink(uri)) return null;
  if (uri.scheme == 'yadony') {
    if (uri.pathSegments.any((s) => s.isNotEmpty)) return null;
    return PendingInviteTokenStore.normalize(uri.queryParameters['token']);
  }
  final segments = [
    for (final s in uri.pathSegments.skip(1))
      if (s.isNotEmpty) s,
  ];
  if (segments.length != 1) return null;
  return PendingInviteTokenStore.normalize(segments.single);
}

/// Traite un lien d'invitation : le jeton est gardé (7 jours) puis
/// l'aperçu s'ouvre par [dispatch], **sans le jeton dans la route**. Sans
/// compte, [dispatch] (la porte des liens profonds) retient l'aperçu
/// jusqu'à la fin de la connexion ou de l'inscription.
///
/// Rend `false` si [uri] n'est pas un lien d'invitation. Un lien
/// d'invitation mal formé est consommé sans rien ouvrir.
bool handleInviteDeepLink(
  Uri uri, {
  required PendingInviteTokenStore store,
  required AnalyticsService analytics,
  required bool signedIn,
  required void Function(String route) dispatch,
}) {
  if (!isInviteLink(uri)) return false;
  final token = resolveInviteToken(uri);
  unawaited(
    analytics.logEvent(
      AnalyticsEvents.companyInviteLinkOpened,
      properties: {'signed_in': signedIn, 'valid': token != null},
    ),
  );
  if (token == null) return true;
  unawaited(store.save(token));
  dispatch(kInviteRoute);
  return true;
}

/// Vrai quand une connexion vient d'aboutir ([wasSignedIn] faux, [signedIn]
/// vrai) avec un jeton en attente, et que l'aperçu n'est ni retenu par la
/// porte ([pendingRoute]) ni déjà affiché ([topLocation]). Couvre le
/// visiteur renvoyé vers la connexion par le routeur : la porte n'avait rien
/// retenu. [wasSignedIn] nul : premier état connu (démarrage), pas une
/// connexion.
bool shouldResumeInviteAfterSignIn({
  required bool? wasSignedIn,
  required bool signedIn,
  required bool hasPendingToken,
  required String? pendingRoute,
  required String topLocation,
}) =>
    wasSignedIn == false &&
    signedIn &&
    hasPendingToken &&
    pendingRoute != kInviteRoute &&
    topLocation != kInviteRoute &&
    !topLocation.startsWith('$kInviteRoute/');

/// Vrai quand [route] est l'aperçu d'invitation et que l'écran du dessus
/// ([topLocation]) l'est déjà : un second lien arrivé pendant l'aperçu
/// REMPLACE cet écran (nouveau cubit, nouveau jeton) au lieu d'empiler un
/// second aperçu sous lequel l'ancien accepterait le mauvais lien.
bool inviteReplacesTop(String route, String topLocation) =>
    route == kInviteRoute && topLocation == kInviteRoute;

/// Navigation d'un lien profond (`_navigateToRoute` de `app.dart`) : un
/// second aperçu d'invitation remplace le premier ([inviteReplacesTop]),
/// un onglet du shell passe par `go` (dont Suivre d'un lien de colis hors
/// Yadony, qui porte un `?mode=`), tout le reste est empilé.
void navigateToDeepLinkRoute(GoRouter router, String route) {
  if (inviteReplacesTop(route, topRouteLocation(router))) {
    unawaited(router.pushReplacement(route));
  } else if (isShellTabRoute(route) || route == kExternalParcelLinkRoute) {
    router.go(route);
  } else {
    unawaited(router.push(route));
  }
}

/// Suit la session pour le jeton d'invitation gardé :
/// - déconnexion (connecté → déconnecté) : le jeton est effacé, le compte
///   suivant ne verra jamais l'invitation de l'autre ;
/// - connexion avec un jeton en attente : l'aperçu se rouvre
///   ([shouldResumeInviteAfterSignIn]).
class InviteSessionWatcher {
  InviteSessionWatcher({
    required PendingInviteTokenStore store,
    required String? Function() pendingRoute,
    required String Function() topLocation,
    required void Function(String route) dispatch,
  }) : _store = store,
       _pendingRoute = pendingRoute,
       _topLocation = topLocation,
       _dispatch = dispatch;

  final PendingInviteTokenStore _store;
  final String? Function() _pendingRoute;
  final String Function() _topLocation;
  final void Function(String route) _dispatch;

  /// Dernier état connu (`null` avant le premier événement).
  bool? _wasSignedIn;

  void onAuthChanged({required bool signedIn}) {
    if (_wasSignedIn == true && !signedIn) {
      unawaited(_store.clear());
    } else if (shouldResumeInviteAfterSignIn(
      wasSignedIn: _wasSignedIn,
      signedIn: signedIn,
      hasPendingToken: _store.current != null,
      pendingRoute: _pendingRoute(),
      topLocation: _topLocation(),
    )) {
      _dispatch(kInviteRoute);
    }
    _wasSignedIn = signedIn;
  }
}

/// `yadony://invitation?linkId={uuid}` (invitation par pseudo) : écran des
/// invitations, feuille de celle-ci ouverte. Sans identifiant valable :
/// l'écran seul. `null` pour tout autre lien.
String? resolveCompanyInvitationDeepLink(Uri uri) {
  if (uri.scheme != 'yadony' || uri.host != 'invitation') return null;
  if (uri.pathSegments.any((s) => s.isNotEmpty)) return null;
  final linkId = uri.queryParameters[kCompanyInvitationLinkParam];
  if (linkId == null) return kCompanyInvitationsRoute;
  if (!_uuidPattern.hasMatch(linkId)) return null;
  return companyInvitationRoute(linkId);
}

/// Écran des invitations, feuille de [linkId] ouverte (UUID déjà validé).
String companyInvitationRoute(String linkId) =>
    '$kCompanyInvitationsRoute?$kCompanyInvitationLinkParam=$linkId';
