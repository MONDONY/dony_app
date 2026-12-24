import 'dart:async';

import 'package:dony/core/services/analytics_service.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:posthog_flutter/posthog_flutter.dart';

/// Écrans (préfixes de chemin) qui ne sont **jamais** enregistrés dans le
/// replay de session : l'enregistrement est mis en pause tant que l'un d'eux
/// est affiché.
///
/// Les textes sont visibles dans le replay ; ces écrans affichent ou
/// collectent des données personnelles (identité, coordonnées, paiement par
/// carte, messages, destinataire, codes de remise). Tout écran de paiement
/// reste ici sans exception (`/payments`, `/payment`, `/stripe`, `/connect`,
/// et les paiements de colis sous `/bids/<id>`). Ajouter ici tout nouvel écran
/// de ce type.
const kReplaySensitivePathPrefixes = <String>[
  // Connexion : numéro, code reçu, e-mail, nom.
  '/auth/phone',
  '/auth/otp',
  '/auth/email',
  '/auth/email-otp',
  '/auth/profile-basics',
  '/auth/local',
  // Identité et paiement.
  '/kyc',
  '/payments',
  '/payment',
  '/stripe',
  '/connect',
  // Messages, assistant, appels, litiges.
  '/conversations',
  '/messages',
  '/chat',
  '/support',
  '/assistant',
  '/calls',
  '/disputes',
  '/cancellations',
  // Colis en cours : noms, coordonnées du destinataire, montants, codes.
  '/colis',
  '/receptions',
  '/negotiations',
  '/recipient-invitations',
  '/tracking/validate',
  '/tracking/confirm',
  '/tracking/scan',
  // Mode magasin : colis, prénoms des clients, magasin attendu.
  '/tracking/store',
  // Site d'un marchand dans l'app (WebView) : panier, adresse de livraison,
  // carte bancaire saisie à la caisse. La vitrine (`/shopping`) reste
  // enregistrée.
  '/shopping/site',
  // Réserver (nom et téléphone de qui récupère le colis, prix des articles) et
  // adresse du voyageur.
  '/shopping/proposer',
  '/shopping/adresse',
  // Invitation d'équipe (lien à usage unique, société, magasin) et
  // invitations reçues.
  '/invite',
  '/profile/invitations',
  // Compte et réglages : coordonnées, adresses, sécurité.
  '/profile/edit',
  '/profile/addresses',
  '/profile/recipients',
  '/profile/subscriptions',
  '/profile/upgrade-to-pro',
  // Numéro fiscal (déclaration DAC7) : jamais dans un enregistrement.
  '/profile/tax-info',
  '/account',
  // Réglages : seuls ceux qui touchent à la sécurité (code PIN, appareils),
  // aux personnes bloquées, à l'export des données ou à un texte libre
  // restent hors replay. Réglages, notifications, préférences et accessibilité
  // sont enregistrés.
  '/settings/security',
  '/settings/privacy',
  '/settings/data',
  '/settings/diagnostics',
  '/settings/report-incident',
];

/// Vrai si l'écran à [path] ne doit pas être enregistré.
///
/// Le détail d'un colis (`/bids/<id>…`) est sensible ; la création d'une
/// offre (`/bids/new`) ne l'est pas, ses champs étant masqués un à un. Le
/// profil (`/profile`) l'est aussi : nom, téléphone, e-mail et solde.
bool isReplaySensitivePath(String path) {
  if (path == '/profile') return true;
  if (path.startsWith('/bids/') && path != '/bids/new') return true;
  for (final prefix in kReplaySensitivePathPrefixes) {
    if (path == prefix || path.startsWith('$prefix/')) return true;
  }
  return false;
}

/// Chemin de l'écran affiché, y compris dans un onglet ou une page poussée.
///
/// Les onglets (`StatefulShellBranch`) tournent sur leur propre navigateur :
/// un changement d'onglet ne passe pas par les observateurs du routeur. On lit
/// donc la configuration du routeur, et on garde le chemin sensible s'il y en
/// a un entre l'adresse et la page la plus profonde.
String replayPathOf(RouteMatchList config) {
  final candidates = <String>[
    config.uri.path,
    if (config.isNotEmpty) config.last.matchedLocation,
  ];
  for (final path in candidates) {
    if (isReplaySensitivePath(path)) return path;
  }
  return candidates.first;
}

/// Pilote l'enregistrement du replay (mockable dans les tests).
abstract class ReplayRecordingControl {
  Future<void> stop();
  Future<void> resume();
}

class PosthogReplayRecordingControl implements ReplayRecordingControl {
  const PosthogReplayRecordingControl();

  @override
  Future<void> stop() => Posthog().stopSessionRecording();

  @override
  Future<void> resume() => Posthog().startSessionRecording();
}

/// Met le replay en pause sur les écrans sensibles et le reprend ensuite.
///
/// Ne reprend jamais sans consentement : un refus d'analytics garde le replay
/// éteint quel que soit l'écran.
class ReplayPrivacyObserver extends NavigatorObserver {
  ReplayPrivacyObserver({
    required String? Function() currentPath,
    required bool Function() consentGranted,
    ReplayRecordingControl control = const PosthogReplayRecordingControl(),
    Stream<void> Function()? consentChanges,
  }) : _currentPath = currentPath,
       _consentGranted = consentGranted,
       _control = control,
       _consentChanges = consentChanges;

  /// Observateur branché sur [AnalyticsService] : lit le consentement au
  /// moment de chaque changement d'écran. Le service n'est résolu qu'à la
  /// demande : le routeur est créé avant que l'injection soit prête (et sans
  /// elle dans les tests).
  factory ReplayPrivacyObserver.forAnalytics({
    required String? Function() currentPath,
    required AnalyticsService Function() analytics,
  }) => ReplayPrivacyObserver(
    currentPath: currentPath,
    consentGranted: () => analytics().isEnabled,
    consentChanges: () => analytics().consentChanges,
  );

  final String? Function() _currentPath;
  final bool Function() _consentGranted;
  final ReplayRecordingControl _control;
  final Stream<void> Function()? _consentChanges;

  bool _paused = false;
  StreamSubscription<void>? _consentSub;

  /// Visible dans les tests.
  bool get isPaused => _paused;

  /// Libère l'écoute du consentement.
  Future<void> dispose() async => _consentSub?.cancel();

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _refresh();

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _refresh();

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _refresh();

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      _refresh();

  /// Le chemin courant n'est à jour qu'après la transition de page : lu à la
  /// frame suivante.
  void _refresh() {
    WidgetsBinding.instance.addPostFrameCallback((_) => evaluate());
  }

  /// Écoute les changements de consentement dès que le service est prêt.
  /// Sans service (tests, démarrage), on réessaiera au prochain écran.
  void _listenToConsent() {
    if (_consentSub != null || _consentChanges == null) return;
    try {
      _consentSub = _consentChanges().listen((_) => evaluate(force: true));
    } catch (_) {
      // Service d'analytics pas encore enregistré.
    }
  }

  /// Recalcule l'état voulu. [force] renvoie l'ordre d'arrêt même si l'état
  /// est déjà « en pause » : un accord de consentement relance
  /// l'enregistrement sans que l'observateur le sache.
  ///
  /// N'échoue jamais : la vie privée du replay ne doit pas faire planter la
  /// navigation.
  void evaluate({bool force = false}) {
    try {
      _listenToConsent();
      final path = _currentPath();
      final shouldPause = path != null && isReplaySensitivePath(path);
      if (shouldPause && (force || !_paused)) {
        _paused = true;
        unawaited(_control.stop());
      } else if (!shouldPause && _paused) {
        _paused = false;
        if (_consentGranted()) unawaited(_control.resume());
      }
    } catch (_) {
      // Chemin ou service indisponible : aucun changement d'état.
    }
  }
}
