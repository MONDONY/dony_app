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
/// `https://yadony.com/c/…` (page publique, App Link / lien universel) ou
/// `yadony://external-parcel?…` (bouton « Ouvrir dans Yadony » de la page).
bool isExternalParcelLink(Uri uri) {
  if (uri.scheme == 'yadony') return uri.host == 'external-parcel';
  return uri.scheme == 'https' &&
      _isYadonyHost(uri.host) &&
      uri.pathSegments.isNotEmpty &&
      uri.pathSegments.first == _webPathPrefix;
}

/// Hôtes du site, `www.` compris (le lien universel ne couvre que
/// `yadony.com`, mais un lien collé `www.yadony.com/c/…` reste le nôtre).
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

/// Suit la session pour le jeton gardé : à la déconnexion (connecté puis
/// déconnecté) il est effacé, le compte suivant ne rattache jamais le colis
/// d'un lien ouvert par l'autre.
class ExternalClaimSessionWatcher {
  ExternalClaimSessionWatcher(this._store);

  final PendingExternalClaimStore _store;

  /// Dernier état connu (`null` avant le premier événement).
  bool? _wasSignedIn;

  void onAuthChanged({required bool signedIn}) {
    if (_wasSignedIn == true && !signedIn) {
      unawaited(_store.clear());
    }
    _wasSignedIn = signedIn;
  }
}
