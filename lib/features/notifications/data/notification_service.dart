import 'dart:async';
import 'dart:io' show Platform;

import 'package:device_info_plus/device_info_plus.dart';
import 'package:dio/dio.dart';
import 'package:dony/core/config/api_config.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/firebase/firebase_options.dart';
import 'package:dony/core/network/api_client.dart';
import 'package:dony/core/services/device_id_service.dart';
import 'package:dony/core/services/error_reporting_service.dart';
import 'package:dony/core/services/firebase_session_probe.dart';
import 'package:dony/features/calls/data/stream_video_push.dart';
import 'package:dony/features/notifications/data/fcm_token_retry.dart';
import 'package:dony/features/notifications/data/notification_repository.dart';
import 'package:dony/features/notifications/notification_route_resolver.dart';
import 'package:dony/features/subscriptions/data/subscription_badge_consumer.dart';
import 'package:dony/features/support/bloc/support_unread_cubit.dart';
import 'package:dony/features/support/data/support_live_events.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:sentry_flutter/sentry_flutter.dart' show Breadcrumb, Sentry;

// Must be top-level — Firebase requirement for background handler
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Sonnerie d'un appel audio : affaire du SDK Stream, pas des notifications
  // Yadony (aucun ACK, aucune notification locale).
  if (isStreamVideoPush(message.data)) {
    await backgroundStreamVideoPushHandler(message.data);
    return;
  }
  if (kDebugMode) debugPrint('[FCM] Background message: ${message.messageId}');
  await ackCriticalFromBackground(message.data);
}

const _criticalTypes = {
  'PAYMENT_RELEASED',
  'DELIVERY_CONFIRMED',
  'DISPUTE_OPENED',
  'HANDOVER_REMINDER_H2',
  // Report du trajet d'un colis accepté : l'expéditeur doit répondre.
  'TRIP_RESCHEDULED',
};

/// Jamais affiché à l'utilisateur : remonté à Sentry uniquement.
const _fcmTokenUnavailableMessage =
    'FCM token null — appareil non enregistré'; // i18n-ignore

/// Jamais affiché à l'utilisateur : fil d'Ariane Sentry uniquement.
const _permissionDeniedMessage =
    'Notifications refusées dans les réglages système'; // i18n-ignore

/// Accuse réception d'une notification critique depuis l'isolate d'arrière-plan.
///
/// Sans ça, l'ACK ne partait que si l'application était au premier plan ou si
/// l'utilisateur tapait la notification. Le backend, lui, envoie un SMS 60 s
/// après une notification critique sans ACK : téléphone en poche, tout paiement
/// libéré ou toute livraison confirmée déclenchait donc un SMS, alors que le
/// push était bien arrivé. L'ACK mesurait l'ouverture, pas la réception.
///
/// Cet isolate ne partage rien avec l'app : ni GetIt, ni `ApiClient`, ni
/// `AuthInterceptor`. Tout est donc reconstruit à la main, et le moindre échec
/// est avalé — au pire l'utilisateur reçoit le SMS, comme avant.
@pragma('vm:entry-point')
@visibleForTesting
Future<void> ackCriticalFromBackground(
  Map<String, dynamic> data, {
  @visibleForTesting Dio? dioOverride,
  @visibleForTesting Future<String?> Function()? idTokenOverride,
}) async {
  final type = data['type'] as String?;
  final notificationId = data['notificationId'] as String?;
  if (type == null || notificationId == null) return;
  if (!_criticalTypes.contains(type)) return;

  try {
    if (idTokenOverride == null && Firebase.apps.isEmpty) {
      // L'isolate démarre vierge : Firebase doit y être initialisé avant de
      // pouvoir lire la session persistée.
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }

    final token = idTokenOverride != null
        ? await idTokenOverride()
        : await FirebaseAuth.instance.currentUser?.getIdToken();
    // Session absente (déconnexion, réinstallation) : rien à accuser, le SMS
    // reste le bon filet.
    if (token == null || token.isEmpty) return;

    final dio = dioOverride ?? Dio(BaseOptions(baseUrl: kApiBaseUrl));
    await dio.post<void>(
      '/notifications/$notificationId/ack',
      options: Options(
        headers: {'Authorization': 'Bearer $token'}, // i18n-ignore
      ),
    );
    if (kDebugMode) {
      debugPrint('[FCM] ACK arrière-plan envoyé pour $type / $notificationId');
    }
  } catch (e) {
    // Aucun report d'erreur ici : Sentry n'est pas initialisé dans cet isolate,
    // et un ACK manqué dégrade proprement vers le SMS de secours.
    if (kDebugMode) debugPrint('[FCM] ACK arrière-plan échoué : $e');
  }
}

class NotificationService {
  /// Attente maximale du jeton APNs sur iOS : 10 tentatives d'une seconde.
  /// L'inscription APNs aboutit en général en moins de deux secondes ; la marge
  /// couvre un réseau lent sans retarder l'enregistrement dans le cas normal.
  @visibleForTesting
  static const apnsMaxAttempts = 10;
  @visibleForTesting
  static const apnsRetryDelay = Duration(seconds: 1);
  @visibleForTesting
  static const uploadMaxAttempts = 3;
  @visibleForTesting
  static const uploadRetryDelay = Duration(seconds: 1);

  /// Borne de l'oubli du jeton à la déconnexion : jamais plus long que ça,
  /// la déconnexion n'attend pas le réseau.
  static const forgetDeviceTimeout = Duration(seconds: 3);

  final ApiClient _apiClient;
  final NotificationRepository _repository;
  final DeviceIdService _deviceIdService;
  final ErrorReportingService? _errorReporter;

  /// Distingue un utilisateur réel d'un visiteur en session anonyme. Injecté
  /// pour que les tests n'aient pas à initialiser Firebase ; la valeur par
  /// défaut ne touche le SDK qu'à la première lecture.
  final FirebaseSessionProbe _sessionProbe;

  /// Injecté en test uniquement. En production, laisser `null` : `_fcm` retombe
  /// alors sur `FirebaseMessaging.instance`, résolu paresseusement au premier
  /// usage. Ne jamais initialiser ce champ directement dans le constructeur :
  /// `FirebaseMessaging.instance` lève tant qu'aucune app Firebase n'existe,
  /// et le service est construit par GetIt avant cette initialisation.
  final FirebaseMessaging? _fcmOverride;

  /// Sonde de connectivité (`ConnectivityRepository.hasConnection` en
  /// production, câblée dans injection.dart). `null` = considéré en ligne.
  final Future<bool> Function()? _hasConnection;

  Future<void>? _inFlightUpload;
  Future<void>? _inFlightTokenUpload;

  /// Dernier jeton enregistré côté serveur (clé `uid|jeton`) et l'heure de
  /// l'envoi. Le jeton partait à chaque retour au premier plan alors qu'il
  /// change rarement : il n'est renvoyé que s'il change, si le compte change,
  /// après une déconnexion ou au bout de [tokenReuploadInterval].
  String? _uploadedTokenKey;
  DateTime? _uploadedTokenAt;

  /// Filet de sécurité : même inchangé, le jeton est réenregistré une fois
  /// par jour au plus, au cas où le serveur l'aurait perdu.
  static const Duration tokenReuploadInterval = Duration(hours: 24);
  bool _permissionDeniedReported = false;
  bool _tokenResolutionFailureReported = false;

  /// Réessais du jeton FCM sur échec passager de Google Play Services
  /// (FLUTTER-N1), partagés avec l'enregistrement des appels Stream Video.
  late final FcmTokenRetry _tokenRetry =
      _tokenRetryOverride ?? FcmTokenRetry(reporter: _errorReporter);
  final FcmTokenRetry? _tokenRetryOverride;

  /// Jeton resté indisponible après les essais : l'upload repart à la
  /// prochaine occasion (premier plan, réseau retrouvé).
  bool _tokenRetryPending = false;
  StreamSubscription<void>? _tokenRetrySub;

  NotificationService(
    this._apiClient,
    this._repository,
    this._deviceIdService, [
    this._errorReporter,
    this._sessionProbe = const FirebaseSessionProbe(),
    this._fcmOverride,
    this._hasConnection,
    this._tokenRetryOverride,
    this._localNotificationsOverride,
  ]);

  /// `true` dans le doute : la sonde ne doit jamais faire perdre une remontée.
  Future<bool> _isOnline() async {
    try {
      return await _hasConnection?.call() ?? true;
    } catch (_) {
      return true;
    }
  }

  // late: deferred until initialize() so tests can instantiate this class without Firebase
  late final FirebaseMessaging _fcm =
      _fcmOverride ?? FirebaseMessaging.instance;

  /// Injecté en test uniquement ; `null` en production.
  final FlutterLocalNotificationsPlugin? _localNotificationsOverride;
  late final FlutterLocalNotificationsPlugin _localNotifications =
      _localNotificationsOverride ?? FlutterLocalNotificationsPlugin();

  // Broadcasts the GoRouter path to navigate to when a notification is tapped
  final _navigationController = StreamController<String>.broadcast();
  Stream<String> get navigationStream => _navigationController.stream;

  /// Route d'une notification touchée alors que personne n'écoutait encore
  /// [navigationStream] (lancement à froid) : un flux broadcast la perdrait.
  /// L'app la relève avec [takePendingRoute] une fois prête.
  String? _pendingRoute;

  /// Émet la route d'une notification touchée, ou la garde en attente si
  /// l'app n'écoute pas encore (FLUTTER-4B).
  @visibleForTesting
  void emitRoute(String route) {
    if (_navigationController.hasListener) {
      _navigationController.add(route);
    } else {
      _pendingRoute = route;
    }
  }

  /// Route en attente (voir [emitRoute]), consommée : elle ne sert qu'une fois.
  String? takePendingRoute() {
    final route = _pendingRoute;
    _pendingRoute = null;
    return route;
  }

  // Émet chaque push reçue application ouverte (badges, écrans ouverts).
  final _newNotificationController =
      StreamController<Map<String, dynamic>>.broadcast();

  /// Une push reçue application ouverte, portant son `type` (`null` s'il
  /// manque) pour que l'abonné ne recharge que ce qu'elle concerne.
  Stream<String?> get newNotificationStream =>
      _newNotificationController.stream.map((data) => data['type'] as String?);

  /// Une push reçue application ouverte, avec tout son `data` (`type`,
  /// `bidId`…) : un écran ouvert sur une ressource se recharge quand la push
  /// la concerne (FLUTTER-CH).
  Stream<Map<String, dynamic>> get foregroundPushStream =>
      _newNotificationController.stream;

  final _newMessageController = StreamController<void>.broadcast();

  /// Un message de chat vient d'arriver application ouverte, ou sa
  /// notification vient d'être touchée : la liste des conversations en mémoire
  /// est périmée.
  Stream<void> get newMessageStream => _newMessageController.stream;

  @visibleForTesting
  void emitForegroundPush(Map<String, dynamic> data) =>
      _newNotificationController.add(data);

  /// Résolus sans `BuildContext` (pas encore disponible à [initialize]) à
  /// partir de [AppL10n.current]. [refreshChannelNames] les recrée ensuite
  /// avec la langue effective, ce qui renomme les canaux déjà créés : Android
  /// met à jour le nom d'un canal existant quand on le recrée avec le même
  /// identifiant.
  static AndroidNotificationChannel _androidChannel(AppLocalizations l) =>
      AndroidNotificationChannel(
        'dony_transactional',
        l.notificationChannelTransactionalName,
        description: l.notificationChannelTransactionalDescription,
        importance: Importance.high,
      );

  static AndroidNotificationChannel _androidGeneralChannel(
    AppLocalizations l,
  ) => AndroidNotificationChannel(
    'dony_general',
    l.notificationChannelGeneralName,
    description: l.notificationChannelGeneralDescription,
  );

  /// Prépare les canaux Android, le plugin de notifications locales et le
  /// gestionnaire d'arrière-plan.
  ///
  /// Ne demande PAS la permission : l'appeler ici ferait surgir la boîte
  /// système au tout premier lancement, avant que l'utilisateur ait vu le
  /// moindre écran, et y compris pour un visiteur qui ne créera peut-être
  /// jamais de compte. La demande passe par [requestPermission], déclenchée
  /// une fois la session ouverte.
  Future<void> initialize() async {
    // Create Android notification channel
    final l = AppL10n.current;
    final androidNotifications = _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidNotifications?.createNotificationChannel(_androidChannel(l));
    await androidNotifications?.createNotificationChannel(
      _androidGeneralChannel(l),
    );

    // Init flutter_local_notifications
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings();
    await _localNotifications.initialize(
      const InitializationSettings(android: androidInit, iOS: iosInit),
      onDidReceiveNotificationResponse: _onLocalNotificationTap,
    );

    // App lancée par le tap d'une notification locale (bandeau affiché au
    // premier plan, touché après la fermeture de l'app) : ce tap-là n'arrive
    // pas par onDidReceiveNotificationResponse.
    final launch = await _localNotifications.getNotificationAppLaunchDetails();
    final launchRoute = (launch?.didNotificationLaunchApp ?? false)
        ? launch?.notificationResponse?.payload
        : null;
    if (launchRoute != null && launchRoute.isNotEmpty) {
      emitRoute(launchRoute);
    }

    // Register background handler
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    // Foreground messages → show local notification
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // App opened from background notification tap
    FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationTap);

    // FLUTTER-R7 : sur iOS, le seul délégué `UNUserNotificationCenter` est
    // celui de firebase_messaging. Sans ces options, il répond « aucune
    // présentation » au premier plan, y compris pour une notification
    // locale : ni bannière ni son. Avec elles, le système affiche lui-même la
    // push, d'où l'absence de notification locale sur iOS dans
    // [_handleForegroundMessage]. Sans effet sur Android.
    try {
      await _fcm.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );
    } catch (e, stackTrace) {
      unawaited(
        _errorReporter?.report(
          e,
          operation: 'notifications.foreground_presentation_options',
          stackTrace: stackTrace,
          context: {'feature': 'notifications', 'channel': 'fcm'},
        ),
      );
    }

    // App launched from terminated state via notification
    final initialMessage = await _fcm.getInitialMessage();
    if (initialMessage != null) {
      // Delay slightly so the router is ready
      Future.delayed(const Duration(milliseconds: 500), () {
        _handleNotificationTap(initialMessage);
      });
    }

    // Token upload is deferred to after authentication (called by app.dart).
    // onTokenRefresh re-uploads automatically once the user is signed in.
    _fcm.onTokenRefresh.listen((_) => _scheduleTokenUpload());
    listenTokenRetryOpportunities();
  }

  /// Relance l'upload à chaque occasion de [FcmTokenRetry] tant que le jeton
  /// n'a pas pu être obtenu (FLUTTER-N1).
  @visibleForTesting
  void listenTokenRetryOpportunities() {
    _tokenRetrySub ??= _tokenRetry.retryOpportunities.listen((_) {
      // uploadCurrentToken rend l'upload déjà en vol : la reprise de l'app
      // (onAppResumed) et ce signal ne lancent pas deux lectures du jeton.
      if (_tokenRetryPending && _sessionProbe.hasRealSession) {
        unawaited(uploadCurrentToken());
      }
    });
  }

  /// Recrée les deux canaux Android avec leurs noms traduits dans la langue
  /// de [l]. Android renomme un canal existant quand on le recrée avec le
  /// même identifiant (`dony_transactional`, `dony_general`) : contrairement
  /// à [initialize], appelée une seule fois avant que la langue effective ne
  /// soit connue, cette méthode est prévue pour être rappelée à chaque
  /// changement de langue.
  Future<void> refreshChannelNames(AppLocalizations l) async {
    final androidNotifications = _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidNotifications?.createNotificationChannel(_androidChannel(l));
    await androidNotifications?.createNotificationChannel(
      _androidGeneralChannel(l),
    );
  }

  /// Demande la permission de notification.
  ///
  /// À appeler au premier moment où une notification a du sens pour
  /// l'utilisateur, c'est-à-dire une fois le compte créé ou la session
  /// ouverte. Sans effet si la permission a déjà été accordée ou refusée :
  /// le système ne réaffiche pas la boîte. Rend faux si elle est refusée.
  Future<bool> requestPermission() async {
    final settings = await _fcm.requestPermission();
    if (kDebugMode) {
      debugPrint('[FCM] Auth status: ${settings.authorizationStatus}');
    }

    // `authStateChanges` (app.dart) déclenche `uploadCurrentToken` au même
    // moment que cet appel, sans l'attendre — à chaque transition vers un
    // utilisateur réel (connexion, reconnexion, ou session restaurée au
    // démarrage), pas seulement la toute première. Cette tentative parallèle
    // échoue le plus souvent faute de jeton APNs, tant que l'utilisateur n'a
    // pas encore répondu à la boîte système ci-dessus. Accepter ne fait pas
    // passer l'application en arrière-plan — `onAppResumed` n'est donc jamais
    // appelé, et rien ne rattraperait cette tentative perdue. On relance ici,
    // une fois l'autorisation connue.
    final allowed = settings.authorizationStatus != AuthorizationStatus.denied;
    if (allowed && _sessionProbe.hasRealSession) _scheduleTokenUpload();
    return allowed;
  }

  /// Relance un upload en respectant celui déjà en vol : la garde de
  /// réentrance de [uploadCurrentToken] ferait sinon ignorer l'appel, et la
  /// tentative déclenchée par un événement plus récent serait perdue.
  void _scheduleTokenUpload() {
    // Entonnoir commun à `onTokenRefresh` et à la relance de `initialize` :
    // la garde est ici pour couvrir les deux. Un visiteur n'a pas de compte
    // serveur — `PUT /users/me/fcm-token` échouerait, et aucune notification
    // ne lui est destinée tant qu'il ne s'est pas inscrit.
    if (!_sessionProbe.hasRealSession) return;
    final activeUpload = _inFlightUpload;
    if (activeUpload == null) {
      unawaited(uploadCurrentToken());
    } else {
      unawaited(activeUpload.whenComplete(uploadCurrentToken));
    }
  }

  /// Call this after the user is authenticated (Firebase sign-in complete).
  Future<void> uploadCurrentToken() {
    final activeUpload = _inFlightUpload;
    if (activeUpload != null) return activeUpload;

    late final Future<void> upload;
    upload = _uploadCurrentTokenOnce().whenComplete(() {
      if (identical(_inFlightUpload, upload)) {
        _inFlightUpload = null;
      }
    });
    _inFlightUpload = upload;
    return upload;
  }

  Future<void> _uploadCurrentTokenOnce() async {
    try {
      final token = await _resolveFcmToken();
      _tokenRetryPending = false;
      if (token != null) {
        await _uploadToken(token);
        return;
      }
      // Un jeton absent signifie que l'appareil ne sera jamais une cible de push.
      // L'ignorer en silence est ce qui a rendu les iPhone muets sans laisser de
      // trace : on le remonte désormais comme une vraie anomalie.
      if (kDebugMode) {
        debugPrint('[FCM] Aucun jeton FCM — appareil non enregistré');
      }
      final diagnosticContext = <String, Object>{
        'feature': 'notifications',
        'channel': 'fcm',
        'platform': Platform.operatingSystem,
      };
      if (Platform.isIOS) {
        try {
          diagnosticContext['apns_token_available'] =
              await _fcm.getAPNSToken() != null;
        } catch (_) {
          diagnosticContext['apns_token_available'] = false;
        }
      }
      unawaited(
        _errorReporter?.report(
              StateError(_fcmTokenUnavailableMessage),
              operation: 'notifications.fcm_token_unavailable',
              context: diagnosticContext,
            ) ??
            Future<void>.value(),
      );
    } catch (e, stackTrace) {
      if (kDebugMode) debugPrint('[FCM] uploadCurrentToken failed: $e');
      // FLUTTER-N1 : Google Play Services n'a pas fabriqué le jeton malgré
      // les réessais. Rien de cassé : l'upload repart à la prochaine
      // occasion, et Sentry n'en reçoit qu'un avertissement par session.
      if (isTransientFcmTokenError(e)) {
        _tokenRetryPending = true;
        if (await _isOnline()) _tokenRetry.reportExhausted(e, channel: 'fcm');
        return;
      }
      // Une seule remontée par session : l'upload est retenté à chaque reprise
      // de l'app, et un appareil sans réseau produisait une salve d'événements
      // identiques (jusqu'à 28 pour un seul utilisateur). Le premier suffit à
      // signaler l'appareil non enregistré.
      if (_tokenResolutionFailureReported) return;
      // Hors ligne, Firebase Installations ne peut pas fabriquer de jeton et
      // `getToken()` lève une FirebaseException(code: unknown) : ce n'est pas
      // un bug (Sentry FLUTTER-Q / FLUTTER-P, tous les événements restants
      // après #322 avaient `device.online: false`). Le réenregistrement
      // repart à la reprise réseau via onAppResumed.
      if (!await _isOnline()) return;
      _tokenResolutionFailureReported = true;
      unawaited(
        _errorReporter?.report(
          e,
          operation: 'notifications.resolve_fcm_token',
          stackTrace: stackTrace,
          context: {
            'feature': 'notifications',
            'channel': 'fcm',
            'platform': Platform.operatingSystem,
          },
        ),
      );
    }
  }

  /// Réévalue l'autorisation et réenregistre le jeton après un retour depuis
  /// Réglages iOS ou après une reprise réseau.
  Future<void> onAppResumed() async {
    // Un visiteur n'a rien à réenregistrer : sans compte serveur, aucune
    // notification ne lui est adressée.
    if (!_sessionProbe.hasRealSession) return;
    await resumeNotifications(
      getAuthorizationStatus: () async =>
          (await _fcm.getNotificationSettings()).authorizationStatus,
      uploadToken: uploadCurrentToken,
      // Un refus est un choix de l'utilisateur, pas une erreur : remonté en
      // erreur, il ouvrait une issue Sentry à chaque session (FLUTTER-J, 55
      // événements). Un fil d'Ariane le garde visible dans le contexte d'une
      // vraie erreur de cet appareil, sans créer d'issue.
      reportDenied: () async {
        if (_permissionDeniedReported) return;
        _permissionDeniedReported = true;
        await Sentry.addBreadcrumb(
          Breadcrumb(
            message: _permissionDeniedMessage,
            category: 'notifications.permission_denied',
            data: {'channel': 'fcm', 'platform': Platform.operatingSystem},
          ),
        );
      },
    );
  }

  @visibleForTesting
  static Future<void> resumeNotifications({
    required Future<AuthorizationStatus> Function() getAuthorizationStatus,
    required Future<void> Function() uploadToken,
    required Future<void> Function() reportDenied,
  }) async {
    final status = await getAuthorizationStatus();
    if (status == AuthorizationStatus.denied) {
      await reportDenied();
      return;
    }
    await uploadToken();
  }

  /// Récupère le jeton FCM, en attendant le jeton APNs sur iOS.
  ///
  /// `getToken()` renvoie `null` sur iOS tant qu'APNs n'a pas répondu. Or
  /// `uploadCurrentToken` part de `authStateChanges`, qui se déclenche dès la
  /// restauration de session au démarrage — bien avant l'inscription APNs.
  /// Sans cette attente, le jeton était null, l'appareil n'était jamais
  /// enregistré, et l'iPhone ne recevait plus aucune notification. Aucune
  /// reprise ne rattrapait le coup : `onTokenRefresh` ne se déclenche que si le
  /// jeton change, ce qui n'arrive pas dans ce cas.
  Future<String?> _resolveFcmToken() => resolveFcmToken(
    isIOS: Platform.isIOS,
    getApnsToken: _fcm.getAPNSToken,
    getFcmToken: () => _tokenRetry.fetch(_fcm.getToken),
  );

  /// Cœur testable de [_resolveFcmToken], sans dépendance à Firebase.
  ///
  /// Sur iOS, si APNs n'a toujours pas répondu après [maxAttempts], on renvoie
  /// `null` sans appeler `getToken()` : le SDK Firebase refuse de fabriquer un
  /// jeton FCM sans jeton APNs et lève une `FirebaseException`. L'appelant
  /// remonte déjà le jeton absent comme une anomalie, avec l'état APNs en
  /// contexte ; laisser l'exception partir ne faisait que doubler le signal
  /// à chaque reprise de l'app.
  @visibleForTesting
  static Future<String?> resolveFcmToken({
    required bool isIOS,
    required Future<String?> Function() getApnsToken,
    required Future<String?> Function() getFcmToken,
    int maxAttempts = apnsMaxAttempts,
    Duration retryDelay = apnsRetryDelay,
  }) async {
    if (isIOS) {
      var apnsReady = false;
      for (var attempt = 0; attempt < maxAttempts; attempt++) {
        if (await getApnsToken() != null) {
          apnsReady = true;
          break;
        }
        await Future<void>.delayed(retryDelay);
      }
      if (!apnsReady) return null;
    }
    return getFcmToken();
  }

  /// Réessaie une opération réseau bornée. Le délai croît linéairement afin
  /// d'absorber les pertes de réseau transitoires au démarrage de l'iPhone.
  @visibleForTesting
  static Future<void> retryOperation(
    Future<void> Function() operation, {
    int maxAttempts = uploadMaxAttempts,
    Duration retryDelay = uploadRetryDelay,
    void Function(int attempt)? onAttempt,
  }) async {
    assert(maxAttempts >= 1, 'maxAttempts must be at least 1'); // i18n-ignore
    Object? lastError;
    StackTrace? lastStackTrace;
    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      onAttempt?.call(attempt);
      try {
        await operation();
        return;
      } catch (error, stackTrace) {
        if (!_isTransientUploadFailure(error)) {
          Error.throwWithStackTrace(error, stackTrace);
        }
        lastError = error;
        lastStackTrace = stackTrace;
        if (attempt < maxAttempts) {
          await Future<void>.delayed(retryDelay * attempt);
        }
      }
    }
    Error.throwWithStackTrace(lastError!, lastStackTrace!);
  }

  /// Le 429 est délibérément absent : il signale que l'appelant est déjà
  /// au-dessus du quota, et réessayer aggrave exactement ce qu'on subit. C'est
  /// ce qui s'est produit en staging, où l'endpoint héritait de la limite à
  /// 5 req/min de la zone `/auth` : chaque reprise déclenchait trois tentatives
  /// qui entretenaient la saturation, et l'appareil n'était jamais enregistré.
  static bool _isTransientUploadFailure(Object error) {
    if (error is! DioException) return false;
    return switch (error.type) {
      DioExceptionType.connectionError ||
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout => true,
      DioExceptionType.badResponse => (error.response?.statusCode ?? 0) >= 500,
      _ => false,
    };
  }

  /// Le 429 doit remonter : c'est une panne de configuration côté passerelle,
  /// pas un aléa réseau. Le filtrer a masqué neuf jours de notifications
  /// muettes, l'appareil n'étant jamais enregistré sans qu'aucune alerte ne
  /// parte.
  static bool _shouldReportFailure(Object error) {
    if (error is! DioException) return true;
    if (error.type != DioExceptionType.badResponse) return false;
    final status = error.response?.statusCode ?? 0;
    return status == 429 || status >= 500;
  }

  Future<void> _uploadToken(String token) {
    final key = '${_currentUid() ?? ''}|$token';
    final uploadedAt = _uploadedTokenAt;
    if (key == _uploadedTokenKey &&
        uploadedAt != null &&
        DateTime.now().difference(uploadedAt) < tokenReuploadInterval) {
      return Future<void>.value();
    }

    final activeUpload = _inFlightTokenUpload;
    if (activeUpload != null) return activeUpload;

    late final Future<void> upload;
    upload = _performTokenUpload(token, key).whenComplete(() {
      if (identical(_inFlightTokenUpload, upload)) {
        _inFlightTokenUpload = null;
      }
    });
    _inFlightTokenUpload = upload;
    return upload;
  }

  /// UID de la session, `null` si Firebase n'est pas initialisé (tests).
  String? _currentUid() {
    try {
      return FirebaseAuth.instance.currentUser?.uid;
    } catch (_) {
      return null;
    }
  }

  Future<void> _performTokenUpload(String token, String key) async {
    var attempts = 0;
    try {
      await retryOperation(() async {
        final deviceId = await _deviceIdService.getDeviceId();
        final (deviceName, platform) = await _getDeviceInfo();
        await _apiClient.dio.put(
          '/auth/me/fcm-token',
          data: {
            'fcmToken': token,
            'deviceId': deviceId,
            'deviceName': deviceName,
            'platform': platform,
          },
        );
      }, onAttempt: (attempt) => attempts = attempt);
      _uploadedTokenKey = key;
      _uploadedTokenAt = DateTime.now();
      if (kDebugMode) debugPrint('[FCM] Token uploaded to backend');
    } on DeviceIdUnavailableException {
      // Téléphone verrouillé, app réveillée en arrière-plan (FLUTTER-AC) :
      // l'identifiant d'appareil est illisible. On réessaie au retour au
      // premier plan au lieu de remonter une erreur.
      _uploadWhenResumed();
    } catch (e, stackTrace) {
      if (kDebugMode) debugPrint('[FCM] Token upload failed: $e');
      if (!_shouldReportFailure(e)) return;
      unawaited(
        _errorReporter?.report(
          e,
          operation: 'notifications.upload_fcm_token',
          stackTrace: stackTrace,
          context: {
            'feature': 'notifications',
            'channel': 'fcm',
            'attempts': attempts,
            'platform': Platform.operatingSystem,
          },
        ),
      );
    }
  }

  AppLifecycleListener? _resumeRetry;

  void _uploadWhenResumed() {
    if (_resumeRetry != null) return;
    try {
      _resumeRetry = AppLifecycleListener(
        onResume: () {
          _resumeRetry?.dispose();
          _resumeRetry = null;
          unawaited(uploadCurrentToken());
        },
      );
    } catch (_) {
      // Sans binding Flutter (isolate d'arrière-plan) : le prochain
      // démarrage enverra le jeton.
    }
  }

  /// Déconnexion : ce téléphone ne doit plus recevoir les pushs du compte qui
  /// s'en va. Appelé AVANT `signOut`, tant que la session est encore
  /// authentifiée. Meilleur effort et borné dans le temps : un échec (hors
  /// ligne, 401) est ignoré, la déconnexion suit son cours. Le backend fait le
  /// reste : `DELETE /auth/me/fcm-token` supprime la ligne `user_devices` de
  /// cet appareil et vide la colonne héritée `users.fcm_token`.
  Future<void> forgetDeviceToken() async {
    // Le prochain compte connecté sur ce téléphone doit réenregistrer le jeton.
    _uploadedTokenKey = null;
    _uploadedTokenAt = null;
    try {
      final deviceId = await _deviceIdService.getDeviceId();
      await _apiClient.dio
          .delete<void>(
            '/auth/me/fcm-token',
            queryParameters: {'deviceId': deviceId},
          )
          .timeout(forgetDeviceTimeout);
      if (kDebugMode) debugPrint('[FCM] Device token forgotten on backend');
    } catch (e) {
      if (kDebugMode) debugPrint('[FCM] forgetDeviceToken ignored: $e');
    }
  }

  /// Returns (deviceName, platform) with graceful fallback on failure.
  /// Platform must be lowercase 'ios' or 'android' to match backend validation.
  Future<(String, String)> _getDeviceInfo() async {
    try {
      final info = DeviceInfoPlugin();
      if (Platform.isIOS) {
        final ios = await info.iosInfo;
        return (ios.name, 'ios');
      } else {
        final android = await info.androidInfo;
        final name = formatAndroidName(android.manufacturer, android.model);
        return (name, 'android');
      }
    } catch (_) {
      return ('Appareil', Platform.isIOS ? 'ios' : 'android'); // i18n-ignore
    }
  }

  /// Combines [manufacturer] and [model] into a friendly display name.
  /// Avoids duplication when [model] already starts with the manufacturer name.
  /// Exposed for unit testing via @visibleForTesting.
  @visibleForTesting
  static String formatAndroidName(String manufacturer, String model) {
    final mfr = manufacturer.trim();
    final mdl = model.trim();
    if (mfr.isEmpty || mdl.toLowerCase().startsWith(mfr.toLowerCase())) {
      return mdl;
    }
    return '${_capitalize(mfr)} $mdl'; // i18n-ignore — nom d'appareil envoyé au serveur
  }

  static String _capitalize(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  @visibleForTesting
  Future<(String, String)> testGetDeviceInfo() => _getDeviceInfo();

  @visibleForTesting
  Future<void> testUploadToken(String token) => _uploadToken(token);

  Future<void> _ackIfCritical(Map<String, dynamic> data) async {
    final type = data['type'] as String?;
    final notificationId = data['notificationId'] as String?;
    if (type == null || notificationId == null) return;
    if (!_criticalTypes.contains(type)) return;
    try {
      await _repository.ack(notificationId);
      if (kDebugMode) debugPrint('[FCM] ACK sent for $type / $notificationId');
    } catch (e, stackTrace) {
      if (kDebugMode) debugPrint('[FCM] ACK failed: $e');
      if (_shouldReportFailure(e)) {
        unawaited(
          _errorReporter?.report(
            e,
            operation: 'notifications.ack_critical',
            stackTrace: stackTrace,
            context: {'feature': 'notifications', 'channel': 'fcm'},
          ),
        );
      }
    }
  }

  @visibleForTesting
  Future<void> testAckIfCritical(Map<String, dynamic> data) =>
      _ackIfCritical(data);

  @visibleForTesting
  String? testRouteForMessage(Map<String, dynamic> data) =>
      _routeForMessage(data);

  /// Route affichée à l'écran, fournie par l'app (GoRouter). Sert à taire le
  /// bandeau d'un message support quand sa conversation est déjà ouverte.
  String? Function()? currentLocationProvider;

  /// `true` quand [data] est un message support dont la conversation est
  /// celle affichée à [location].
  @visibleForTesting
  static bool isViewingSupportTicket(
    Map<String, dynamic> data,
    String? location,
  ) {
    if (data['type'] != 'SUPPORT_MESSAGE' || location == null) return false;
    final ticketId = data['ticketId'];
    if (ticketId is! String || ticketId.isEmpty) return false;
    return location == '/support/tickets/$ticketId';
  }

  /// Message support reçu au premier plan : prévient le fil ouvert
  /// ([SupportLiveEvents]) et rafraîchit compteur et aperçu de la ligne
  /// épinglée sans attendre un tap. Rend `true` quand le bandeau doit être
  /// tu, parce que l'utilisateur lit déjà cette conversation : l'écran
  /// recharge alors le fil, le marque lu puis resynchronise le compteur.
  bool _handleSupportForeground(Map<String, dynamic> data) {
    if (data['type'] != 'SUPPORT_MESSAGE') return false;
    final ticketId = data['ticketId'];
    if (ticketId is String && getIt.isRegistered<SupportLiveEvents>()) {
      getIt<SupportLiveEvents>().messageReceived(ticketId);
    }
    String? location;
    try {
      location = currentLocationProvider?.call();
    } catch (_) {
      location = null;
    }
    if (isViewingSupportTicket(data, location)) return true;
    unawaited(getIt<SupportUnreadCubit>().refresh());
    return false;
  }

  @visibleForTesting
  bool testHandleSupportForeground(Map<String, dynamic> data) =>
      _handleSupportForeground(data);

  void _handleForegroundMessage(RemoteMessage message) {
    if (dispatchStreamVideoPush(
      message.data,
      foregroundStreamVideoPushHandler,
    )) {
      return;
    }
    _ackIfCritical(message.data);
    _newNotificationController.add(
      Map<String, dynamic>.unmodifiable(message.data),
    );
    _signalNewMessage(message.data);
    if (_handleSupportForeground(message.data)) return;
    // iOS : la bannière est présentée par le système grâce aux options posées
    // dans [initialize] (FLUTTER-R7). Une notification locale en plus la
    // doublerait. Conséquence acceptée : la bannière d'un message support
    // n'est plus tue sur iOS pendant la lecture du ticket.
    if (defaultTargetPlatform == TargetPlatform.iOS) return;
    final notification = message.notification;
    if (notification == null) return;

    final channel = _androidChannel(AppL10n.current);
    // Flux qui se répète (conversation, fil, trajet, alerte) : le back pose
    // `collapseKey`. Même tag et identifiant 0 que la notification affichée par
    // Firebase en arrière-plan, pour que la suivante remplace la précédente au
    // lieu de s'empiler, que l'app soit ouverte ou non.
    final collapseKey = message.data['collapseKey'];
    final tag = collapseKey is String && collapseKey.isNotEmpty
        ? collapseKey
        : null;
    _localNotifications.show(
      tag == null ? notification.hashCode : 0,
      notification.title,
      notification.body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          channel.id,
          channel.name,
          channelDescription: channel.description,
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
          tag: tag,
          // Le message de bienvenue du filleul porte son code promo : sans
          // texte déplié, Android le tronque sur une seule ligne.
          styleInformation:
              message.data['type'] == 'REFERRAL_WELCOME' &&
                  notification.body != null
              ? BigTextStyleInformation(notification.body!)
              : null,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: _routeForMessage(message.data),
    );
  }

  @visibleForTesting
  void testHandleForegroundMessage(RemoteMessage message) =>
      _handleForegroundMessage(message);

  void _signalNewMessage(Map<String, dynamic> data) {
    if (data['type'] == 'NEW_MESSAGE') _newMessageController.add(null);
  }

  void _handleNotificationTap(RemoteMessage message) {
    _ackIfCritical(message.data);
    _signalNewMessage(message.data);
    // Effet de bord non bloquant : ouvrir la push d'un voyageur suivi consomme
    // sa pastille « nouveau » dans « Mes abonnements ».
    unawaited(
      consumeSubscriptionBadge(message.data['type'] as String?, message.data),
    );
    // Message support : rafraîchir le compteur de non-lus dès le tap.
    if (message.data['type'] == 'SUPPORT_MESSAGE') {
      unawaited(getIt<SupportUnreadCubit>().refresh());
    }
    final route = _routeForMessage(message.data);
    if (route != null) {
      emitRoute(route);
    }
  }

  @visibleForTesting
  void testHandleNotificationTap(RemoteMessage message) =>
      _handleNotificationTap(message);

  void _onLocalNotificationTap(NotificationResponse response) {
    final route = response.payload;
    if (route != null && route.isNotEmpty) {
      emitRoute(route);
    }
  }

  /// Maps the FCM data `type` field to a GoRouter path via the shared resolver
  /// (also used by the in-app notification inbox, so both surfaces agree).
  ///
  /// Annonce de l'équipe (ADMIN_BROADCAST) : la push ne porte que
  /// `broadcastId`, le résolveur n'a pas de route, et toucher la notification
  /// ouvrait l'app sans rien montrer (Sentry FLUTTER-D4). Elle ouvre la boîte
  /// des annonces. Ce repli reste ici et non dans le résolveur partagé : la
  /// boîte de réception, qui l'appelle aussi, ouvre le détail d'une annonce.
  String? _routeForMessage(Map<String, dynamic> data) {
    final type = data['type'] as String?;
    return resolveNotificationRoute(type, data) ??
        (type == adminBroadcastType ? announcementsInboxRoute : null);
  }

  /// Type FCM d'une annonce envoyée par l'équipe.
  @visibleForTesting
  static const adminBroadcastType = 'ADMIN_BROADCAST';

  /// Route de la boîte des annonces (`AnnouncementsInboxScreen.route`).
  @visibleForTesting
  static const announcementsInboxRoute = '/notifications/annonces';

  void dispose() {
    unawaited(_tokenRetrySub?.cancel());
    _navigationController.close();
    _newNotificationController.close();
    _newMessageController.close();
  }
}
