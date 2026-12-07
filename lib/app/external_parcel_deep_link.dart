import 'dart:async';

import 'package:dony/app/open_deep_link.dart' show openLinkHosts;
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/external_parcels/data/pending_external_claim_store.dart';

/// Écran où s'affiche le rattachement d'un colis hors Yadony : l'onglet Suivi,
/// mode Suivre. **Sans le jeton** : il reste dans
/// [PendingExternalClaimStore], jamais dans une URL que GoRouter, Sentry ou
/// PostHog pourraient garder.
const String kExternalParcelLinkRoute = '/tracking?mode=suivre';

/// Préfixe de chemin du lien web de suivi (`https://yadony.com/c/{jeton}`).
const String _webPathPrefix = 'c';

/// [uri] a la forme d'un lien de suivi de colis hors Yadony, valide ou non :
/// `yadony://external-parcel?…` (bouton « Ouvrir dans Yadony » de la page
/// publique, seule entrée déclarée au système) ou `https://yadony.com/c/…`.
///
/// Le lien web n'est PAS un App Link vérifié (ni le manifeste Android ni
/// l'AASA ne le déclarent : l'app serait ouverte sur chaque lien de suivi,
/// même pour qui n'est pas le bon destinataire, au lieu de la page publique).
/// Il reste reconnu ici parce que cela ne coûte rien et sert quand le lien
/// arrive autrement (collé, ouvert par une autre app).
bool isExternalParcelLink(Uri uri) {
  if (uri.scheme == 'yadony') return uri.host == 'external-parcel';
  return uri.scheme == 'https' &&
      _isYadonyHost(uri.host) &&
      uri.pathSegments.isNotEmpty &&
      uri.pathSegments.first == _webPathPrefix;
}

/// Hôtes du site, `www.` compris (un lien collé `www.yadony.com/c/…` reste
/// le nôtre).
bool _isYadonyHost(String host) {
  final bare = host.startsWith('www.') ? host.substring(4) : host;
  return openLinkHosts.contains(bare);
}

/// Jeton porté par un lien de suivi, ou `null` si [uri] n'a pas exactement
/// l'une des deux formes ou si le jeton est vide, trop long ou mal formé.
String? resolveExternalParcelToken(Uri uri) {
  if (!isExternalParcelLink(uri)) return null;
  if (uri.scheme == 'yadony') {
    if (uri.pathSegments.any((s) => s.isNotEmpty)) return null;
    return PendingExternalClaimStore.normalize(uri.queryParameters['token']);
  }
  final segments = [
    for (final s in uri.pathSegments.skip(1))
      if (s.isNotEmpty) s,
  ];
  if (segments.length != 1) return null;
  return PendingExternalClaimStore.normalize(segments.single);
}

/// Traite un lien de suivi : le jeton est gardé (7 jours) puis l'onglet
/// Suivre s'ouvre par [dispatch], **sans le jeton dans la route**. C'est
/// l'écran Suivi qui consomme le jeton, une seule fois. Sans compte,
/// [dispatch] (la porte des liens profonds) retient la route jusqu'à la fin
/// de la connexion, du déverrouillage ou de l'inscription.
///
/// Rend `false` si [uri] n'est pas un lien de suivi. Un lien mal formé est
/// consommé sans rien ouvrir.
bool handleExternalParcelDeepLink(
  Uri uri, {
  required PendingExternalClaimStore store,
  required AnalyticsService analytics,
  required bool signedIn,
  required void Function(String route) dispatch,
}) {
  if (!isExternalParcelLink(uri)) return false;
  final token = resolveExternalParcelToken(uri);
  unawaited(
    analytics.logEvent(
      AnalyticsEvents.externalParcelLinkOpened,
      properties: {'signed_in': signedIn, 'valid': token != null},
    ),
  );
  if (token == null) return true;
  unawaited(store.save(token));
  dispatch(kExternalParcelLinkRoute);
  return true;
}

/// Vrai quand une connexion vient d'aboutir ([wasSignedIn] faux, [signedIn]
/// vrai) avec un jeton en attente et que la route de Suivi n'est pas déjà
/// retenue par la porte ([pendingRoute]). Couvre le visiteur sur une page
/// publique (`/home`) : la porte n'a rien retenu, car ce n'est pas une porte,
/// et le routeur a renvoyé le `go` vers la connexion, route perdue.
/// [wasSignedIn] nul : premier état connu (démarrage), pas une connexion.
bool shouldResumeExternalClaimAfterSignIn({
  required bool? wasSignedIn,
  required bool signedIn,
  required bool hasPendingToken,
  required String? pendingRoute,
}) =>
    wasSignedIn == false &&
    signedIn &&
    hasPendingToken &&
    pendingRoute != kExternalParcelLinkRoute;

/// Suit la session pour le jeton gardé :
/// - déconnexion (connecté puis déconnecté) : le jeton est effacé, le compte
///   suivant ne rattache jamais le colis d'un lien ouvert par l'autre ;
/// - connexion avec un jeton en attente : Suivre se rouvre par la porte des
///   liens ([shouldResumeExternalClaimAfterSignIn]), qui attend la sortie des
///   écrans de connexion ; Suivi consomme alors le jeton.
class ExternalClaimSessionWatcher {
  ExternalClaimSessionWatcher(
    this._store, {
    required String? Function() pendingRoute,
    required void Function(String route) dispatch,
  }) : _pendingRoute = pendingRoute,
       _dispatch = dispatch;

  final PendingExternalClaimStore _store;
  final String? Function() _pendingRoute;
  final void Function(String route) _dispatch;

  /// Dernier état connu (`null` avant le premier événement).
  bool? _wasSignedIn;

  void onAuthChanged({required bool signedIn}) {
    if (_wasSignedIn == true && !signedIn) {
      unawaited(_store.clear());
    } else if (shouldResumeExternalClaimAfterSignIn(
      wasSignedIn: _wasSignedIn,
      signedIn: signedIn,
      hasPendingToken: _store.current != null,
      pendingRoute: _pendingRoute(),
    )) {
      _dispatch(kExternalParcelLinkRoute);
    }
    _wasSignedIn = signedIn;
  }
}
