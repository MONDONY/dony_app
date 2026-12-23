import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dony/core/network/api_client.dart';
import 'package:dony/core/services/device_id_service.dart';
import 'package:dony/core/services/error_reporting_service.dart';
import 'package:dony/core/services/firebase_session_probe.dart';
import 'package:dony/features/notifications/data/fcm_token_retry.dart';
import 'package:dony/features/notifications/data/notification_repository.dart';
import 'package:dony/features/notifications/data/notification_service.dart';
import 'package:dony/features/notifications/presentation/announcements_inbox_screen.dart';
import 'package:firebase_core/firebase_core.dart' show FirebaseException;
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockApiClient extends Mock implements ApiClient {}

class MockNotificationRepository extends Mock
    implements NotificationRepository {}

class MockDeviceIdService extends Mock implements DeviceIdService {}

class MockDio extends Mock implements Dio {}

class MockFirebaseMessaging extends Mock implements FirebaseMessaging {}

class MockFirebaseSessionProbe extends Mock implements FirebaseSessionProbe {}

/// Construit un [NotificationSettings] minimal : seul [authorizationStatus]
/// varie dans ces tests, le reste de la charge Apple n'a pas de sens hors iOS.
NotificationSettings _authSettings(AuthorizationStatus status) =>
    NotificationSettings(
      authorizationStatus: status,
      alert: AppleNotificationSetting.notSupported,
      announcement: AppleNotificationSetting.notSupported,
      badge: AppleNotificationSetting.notSupported,
      carPlay: AppleNotificationSetting.notSupported,
      lockScreen: AppleNotificationSetting.notSupported,
      notificationCenter: AppleNotificationSetting.notSupported,
      showPreviews: AppleShowPreviewSetting.notSupported,
      timeSensitive: AppleNotificationSetting.notSupported,
      criticalAlert: AppleNotificationSetting.notSupported,
      sound: AppleNotificationSetting.notSupported,
      providesAppNotificationSettings: AppleNotificationSetting.notSupported,
    );

class _RecordingErrorSink implements ErrorReportingSink {
  final contexts = <Map<String, Object>>[];

  @override
  Future<void> capture(
    Object error, {
    StackTrace? stackTrace,
    required Map<String, Object> context,
  }) async {
    contexts.add(context);
  }
}

void main() {
  late MockApiClient apiClient;
  late MockNotificationRepository repository;
  late MockDeviceIdService deviceIdService;
  late NotificationService service;

  setUp(() {
    apiClient = MockApiClient();
    repository = MockNotificationRepository();
    deviceIdService = MockDeviceIdService();
    service = NotificationService(apiClient, repository, deviceIdService);
  });

  group('forgetDeviceToken', () {
    late MockDio mockDio;

    setUp(() {
      mockDio = MockDio();
      when(() => apiClient.dio).thenReturn(mockDio);
      when(
        () => deviceIdService.getDeviceId(),
      ).thenAnswer((_) async => 'dev-1');
    });

    test(
      'DELETE /auth/me/fcm-token avec l\'identifiant de cet appareil',
      () async {
        when(
          () => mockDio.delete<void>(
            '/auth/me/fcm-token',
            queryParameters: any(named: 'queryParameters'),
          ),
        ).thenAnswer(
          (_) async => Response<void>(
            requestOptions: RequestOptions(path: '/auth/me/fcm-token'),
            statusCode: 204,
          ),
        );

        await service.forgetDeviceToken();

        verify(
          () => mockDio.delete<void>(
            '/auth/me/fcm-token',
            queryParameters: {'deviceId': 'dev-1'},
          ),
        ).called(1);
      },
    );

    test(
      'un échec réseau est avalé : la déconnexion ne dépend pas du serveur',
      () async {
        when(
          () => mockDio.delete<void>(
            '/auth/me/fcm-token',
            queryParameters: any(named: 'queryParameters'),
          ),
        ).thenThrow(
          DioException(
            requestOptions: RequestOptions(path: '/auth/me/fcm-token'),
            type: DioExceptionType.connectionError,
          ),
        );

        await expectLater(service.forgetDeviceToken(), completes);
      },
    );
  });

  group('NotificationService._uploadToken', () {
    late MockDio mockDio;

    setUp(() {
      mockDio = MockDio();
      when(() => apiClient.dio).thenReturn(mockDio);
      when(
        () => deviceIdService.getDeviceId(),
      ).thenAnswer((_) async => 'test-device-id-uuid');
    });

    test(
      'sends fcmToken, deviceId, deviceName and platform to the endpoint',
      () async {
        when(
          () => mockDio.put('/auth/me/fcm-token', data: any(named: 'data')),
        ).thenAnswer(
          (_) async => Response(
            requestOptions: RequestOptions(path: '/auth/me/fcm-token'),
            statusCode: 200,
          ),
        );

        await service.testUploadToken('test-fcm-token');

        final captured = verify(
          () => mockDio.put(
            '/auth/me/fcm-token',
            data: captureAny(named: 'data'),
          ),
        ).captured;

        final body = captured.first as Map<String, dynamic>;
        expect(body['fcmToken'], 'test-fcm-token');
        expect(body['deviceId'], 'test-device-id-uuid');
        expect(body.containsKey('deviceName'), isTrue);
        expect(body['platform'], anyOf('ios', 'android'));
      },
    );

    test('swallows errors silently when upload fails', () async {
      when(
        () => mockDio.put('/auth/me/fcm-token', data: any(named: 'data')),
      ).thenThrow(Exception('network error'));

      await expectLater(service.testUploadToken('test-fcm-token'), completes);
    });

    test('coalesces concurrent uploads for the same device', () async {
      final response = Completer<Response<dynamic>>();
      when(
        () => mockDio.put('/auth/me/fcm-token', data: any(named: 'data')),
      ).thenAnswer((_) => response.future);

      final first = service.testUploadToken('same-token');
      final second = service.testUploadToken('same-token');
      await Future<void>.delayed(Duration.zero);

      verify(
        () => mockDio.put('/auth/me/fcm-token', data: any(named: 'data')),
      ).called(1);
      response.complete(
        Response(
          requestOptions: RequestOptions(path: '/auth/me/fcm-token'),
          statusCode: 204,
        ),
      );
      await Future.wait([first, second]);
    });

    test('does not report exhausted connection failures to Sentry', () async {
      final sink = _RecordingErrorSink();
      service = NotificationService(
        apiClient,
        repository,
        deviceIdService,
        ErrorReportingService(sink),
      );
      when(
        () => mockDio.put('/auth/me/fcm-token', data: any(named: 'data')),
      ).thenThrow(
        DioException(
          type: DioExceptionType.connectionError,
          requestOptions: RequestOptions(path: '/auth/me/fcm-token'),
          error: const SocketException('offline'),
        ),
      );

      await service.testUploadToken('test-fcm-token');
      await Future<void>.delayed(Duration.zero);

      expect(sink.contexts, isEmpty);
    });
  });

  // Régression : le découplage initialize()/requestPermission() (voir
  // requestPermission ci-dessus dans le service) n'était verrouillé par aucun
  // test. C'est justement le genre de condition qui régresse en silence : la
  // relance de l'upload de jeton ne doit avoir lieu QUE si l'utilisateur n'a
  // pas refusé la permission ET a une session réelle — jamais l'un sans
  // l'autre.
  group('NotificationService._uploadToken — jeton déjà enregistré', () {
    // Le jeton partait à chaque retour au premier plan (≈ 22 PUT par
    // utilisateur et par jour sur staging), alors qu'il change rarement.
    late MockDio mockDio;

    Response<dynamic> ok() => Response(
      requestOptions: RequestOptions(path: '/auth/me/fcm-token'),
      statusCode: 204,
    );

    setUp(() {
      mockDio = MockDio();
      when(() => apiClient.dio).thenReturn(mockDio);
      when(
        () => deviceIdService.getDeviceId(),
      ).thenAnswer((_) async => 'dev-1');
      when(
        () => mockDio.put('/auth/me/fcm-token', data: any(named: 'data')),
      ).thenAnswer((_) async => ok());
    });

    test('le même jeton n\'est pas renvoyé', () async {
      await service.testUploadToken('jeton-a');
      await service.testUploadToken('jeton-a');

      verify(
        () => mockDio.put('/auth/me/fcm-token', data: any(named: 'data')),
      ).called(1);
    });

    test('un nouveau jeton est envoyé', () async {
      await service.testUploadToken('jeton-a');
      await service.testUploadToken('jeton-b');

      verify(
        () => mockDio.put('/auth/me/fcm-token', data: any(named: 'data')),
      ).called(2);
    });

    test('après la déconnexion, le même jeton repart', () async {
      when(
        () => mockDio.delete<void>(
          '/auth/me/fcm-token',
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer(
        (_) async => Response<void>(
          requestOptions: RequestOptions(path: '/auth/me/fcm-token'),
          statusCode: 204,
        ),
      );

      await service.testUploadToken('jeton-a');
      await service.forgetDeviceToken();
      await service.testUploadToken('jeton-a');

      verify(
        () => mockDio.put('/auth/me/fcm-token', data: any(named: 'data')),
      ).called(2);
    });

    test('après un échec, le même jeton est retenté', () async {
      var calls = 0;
      when(
        () => mockDio.put('/auth/me/fcm-token', data: any(named: 'data')),
      ).thenAnswer((_) async {
        calls++;
        if (calls == 1) throw Exception('serveur indisponible');
        return ok();
      });

      await service.testUploadToken('jeton-a');
      await service.testUploadToken('jeton-a');

      expect(calls, 2);
    });
  });

  group('NotificationService.requestPermission', () {
    late MockFirebaseMessaging fcm;
    late MockFirebaseSessionProbe sessionProbe;
    late MockDio mockDio;
    late NotificationService service;

    setUp(() {
      fcm = MockFirebaseMessaging();
      sessionProbe = MockFirebaseSessionProbe();
      mockDio = MockDio();
      service = NotificationService(
        apiClient,
        repository,
        deviceIdService,
        null,
        sessionProbe,
        fcm,
      );
      when(() => apiClient.dio).thenReturn(mockDio);
      when(
        () => deviceIdService.getDeviceId(),
      ).thenAnswer((_) async => 'test-device-id-uuid');
      when(
        () => mockDio.put('/auth/me/fcm-token', data: any(named: 'data')),
      ).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(path: '/auth/me/fcm-token'),
          statusCode: 200,
        ),
      );
    });

    test(
      'statut accordé et session réelle : relance l\'upload du jeton',
      () async {
        when(() => fcm.requestPermission()).thenAnswer(
          (_) async => _authSettings(AuthorizationStatus.authorized),
        );
        when(() => sessionProbe.hasRealSession).thenReturn(true);
        when(() => fcm.getToken()).thenAnswer((_) async => 'fcm-token-xyz');

        expect(await service.requestPermission(), isTrue);
        await Future<void>.delayed(Duration.zero);

        verify(
          () => mockDio.put('/auth/me/fcm-token', data: any(named: 'data')),
        ).called(1);
      },
    );

    test(
      'statut refusé : ne relance pas l\'upload même avec une session réelle',
      () async {
        when(
          () => fcm.requestPermission(),
        ).thenAnswer((_) async => _authSettings(AuthorizationStatus.denied));
        when(() => sessionProbe.hasRealSession).thenReturn(true);
        // Stubbé même si aucun appel n'est attendu : si la garde cède, la
        // chaîne doit produire un vrai appel Dio observable plutôt que
        // mourir sur un mock non stubbé (qui renvoie null chez mocktail et
        // se fait avaler par le catch de _uploadCurrentTokenOnce). Sinon
        // verifyNever serait vrai que la garde fonctionne ou pas.
        when(() => fcm.getToken()).thenAnswer((_) async => 'fcm-token-xyz');

        expect(await service.requestPermission(), isFalse);
        await Future<void>.delayed(Duration.zero);

        verifyNever(() => mockDio.put(any(), data: any(named: 'data')));
      },
    );

    test(
      'pas de session réelle : ne relance pas l\'upload même si le statut est accordé',
      () async {
        when(() => fcm.requestPermission()).thenAnswer(
          (_) async => _authSettings(AuthorizationStatus.authorized),
        );
        when(() => sessionProbe.hasRealSession).thenReturn(false);
        // Même raison que ci-dessus : rendre une éventuelle fuite détectable.
        when(() => fcm.getToken()).thenAnswer((_) async => 'fcm-token-xyz');

        await service.requestPermission();
        await Future<void>.delayed(Duration.zero);

        verifyNever(() => mockDio.put(any(), data: any(named: 'data')));
      },
    );
  });

  // FLUTTER-J : un refus des notifications est un choix de l'utilisateur, pas
  // une erreur. Il créait une issue Sentry à chaque session (55 événements).
  test('notifications refusées : rien n\'est remonté comme erreur', () async {
    final sink = _RecordingErrorSink();
    final fcm = MockFirebaseMessaging();
    final sessionProbe = MockFirebaseSessionProbe();
    final deniedService = NotificationService(
      apiClient,
      repository,
      deviceIdService,
      ErrorReportingService(sink),
      sessionProbe,
      fcm,
    );
    when(() => sessionProbe.hasRealSession).thenReturn(true);
    when(
      () => fcm.getNotificationSettings(),
    ).thenAnswer((_) async => _authSettings(AuthorizationStatus.denied));

    await deniedService.onAppResumed();
    await Future<void>.delayed(Duration.zero);

    expect(sink.contexts, isEmpty);
  });

  group('NotificationService.retryOperation', () {
    test('retries transient failures until the operation succeeds', () async {
      var attempts = 0;

      await NotificationService.retryOperation(() async {
        attempts++;
        if (attempts < 3) {
          throw DioException(
            type: DioExceptionType.connectionError,
            requestOptions: RequestOptions(),
          );
        }
      }, retryDelay: Duration.zero);

      expect(attempts, 3);
    });

    test('does not retry a permanent client response', () async {
      var attempts = 0;
      final error = DioException(
        type: DioExceptionType.badResponse,
        requestOptions: RequestOptions(path: '/auth/me/fcm-token'),
        response: Response(
          requestOptions: RequestOptions(path: '/auth/me/fcm-token'),
          statusCode: 422,
        ),
      );

      await expectLater(
        NotificationService.retryOperation(() async {
          attempts++;
          throw error;
        }, retryDelay: Duration.zero),
        throwsA(same(error)),
      );
      expect(attempts, 1);
    });

    // Régression : le 429 était traité comme transitoire, donc rejoué. Or il
    // signale que l'appelant dépasse déjà le quota — chaque reprise lançait
    // trois requêtes qui entretenaient la saturation, et l'appareil n'était
    // jamais enregistré. Observé en staging, où l'endpoint héritait de la
    // limite à 5 req/min de la zone `/auth`.
    test('does not retry a rate-limited response', () async {
      var attempts = 0;
      final error = DioException(
        type: DioExceptionType.badResponse,
        requestOptions: RequestOptions(path: '/auth/me/fcm-token'),
        response: Response(
          requestOptions: RequestOptions(path: '/auth/me/fcm-token'),
          statusCode: 429,
        ),
      );

      await expectLater(
        NotificationService.retryOperation(() async {
          attempts++;
          throw error;
        }, retryDelay: Duration.zero),
        throwsA(same(error)),
      );
      expect(attempts, 1);
    });

    test('rejects a non-positive attempt limit', () async {
      expect(
        () => NotificationService.retryOperation(
          () async {},
          maxAttempts: 0,
          retryDelay: Duration.zero,
        ),
        throwsAssertionError,
      );
    });
  });

  group('NotificationService.resumeNotifications', () {
    test('reports denial and skips token resolution and upload', () async {
      var reported = false;
      var uploaded = false;

      await NotificationService.resumeNotifications(
        getAuthorizationStatus: () async => AuthorizationStatus.denied,
        uploadToken: () async => uploaded = true,
        reportDenied: () async => reported = true,
      );

      expect(reported, isTrue);
      expect(uploaded, isFalse);
    });

    test('does not report when permission is authorized', () async {
      var reported = false;

      await NotificationService.resumeNotifications(
        getAuthorizationStatus: () async => AuthorizationStatus.authorized,
        uploadToken: () async {},
        reportDenied: () async => reported = true,
      );

      expect(reported, isFalse);
    });
  });

  group('NotificationService._ackIfCritical', () {
    test('sends ACK for PAYMENT_RELEASED', () async {
      when(() => repository.ack('notif-42')).thenAnswer((_) async {});

      await service.testAckIfCritical({
        'type': 'PAYMENT_RELEASED',
        'notificationId': 'notif-42',
      });

      verify(() => repository.ack('notif-42')).called(1);
    });

    test('sends ACK for DELIVERY_CONFIRMED', () async {
      when(() => repository.ack('notif-43')).thenAnswer((_) async {});

      await service.testAckIfCritical({
        'type': 'DELIVERY_CONFIRMED',
        'notificationId': 'notif-43',
      });

      verify(() => repository.ack('notif-43')).called(1);
    });

    test('sends ACK for DISPUTE_OPENED', () async {
      when(() => repository.ack('notif-44')).thenAnswer((_) async {});

      await service.testAckIfCritical({
        'type': 'DISPUTE_OPENED',
        'notificationId': 'notif-44',
      });

      verify(() => repository.ack('notif-44')).called(1);
    });

    test('sends ACK for HANDOVER_REMINDER_H2', () async {
      when(() => repository.ack('notif-h2')).thenAnswer((_) async {});

      await service.testAckIfCritical({
        'type': 'HANDOVER_REMINDER_H2',
        'notificationId': 'notif-h2',
      });

      verify(() => repository.ack('notif-h2')).called(1);
    });

    // Report du trajet d'un colis accepté : critique côté back (SMS de repli),
    // l'ACK évite le SMS quand le push est bien arrivé.
    test('sends ACK for TRIP_RESCHEDULED', () async {
      when(() => repository.ack('notif-rs')).thenAnswer((_) async {});

      await service.testAckIfCritical({
        'type': 'TRIP_RESCHEDULED',
        'notificationId': 'notif-rs',
      });

      verify(() => repository.ack('notif-rs')).called(1);
    });

    // Aucune notification d'achat en ligne n'est critique (pas de SMS de
    // repli côté back) : rien à accuser.
    test('does NOT send ACK for the SHOPPING_* types', () async {
      for (final type in [
        'SHOPPING_FIRST_ORDER',
        'SHOPPING_RECEIVED',
        'SHOPPING_PROBLEM',
        'SHOPPING_DEFERRED',
        'SHOPPING_DEFERRED_TRAVELER',
        'SHOPPING_REMINDER',
        'SHOPPING_DEFERRAL_EXPIRED',
        'SHOPPING_DEFERRAL_EXPIRED_TRAVELER',
        'SHOPPING_STRAY_ARRIVAL',
      ]) {
        await service.testAckIfCritical({
          'type': type,
          'notificationId': 'notif-shop',
        });
      }

      verifyNever(() => repository.ack(any()));
    });

    test('does NOT send ACK for non-critical type (BID_ACCEPTED)', () async {
      await service.testAckIfCritical({
        'type': 'BID_ACCEPTED',
        'notificationId': 'notif-45',
      });

      verifyNever(() => repository.ack(any()));
    });

    test('does NOT send ACK when notificationId is missing', () async {
      await service.testAckIfCritical({'type': 'PAYMENT_RELEASED'});

      verifyNever(() => repository.ack(any()));
    });

    test('does NOT send ACK when type is missing', () async {
      await service.testAckIfCritical({'notificationId': 'notif-46'});

      verifyNever(() => repository.ack(any()));
    });

    test('swallows ACK errors silently', () async {
      when(() => repository.ack(any())).thenThrow(Exception('network error'));

      // Must not throw
      await expectLater(
        service.testAckIfCritical({
          'type': 'PAYMENT_RELEASED',
          'notificationId': 'notif-47',
        }),
        completes,
      );
    });
  });

  // Valid UUIDs for routing tests — the service validates IDs with _isUuid()
  // before embedding them in route paths.
  const annId = 'a1b2c3d4-e5f6-7890-abcd-ef1234567890';
  const bidId = 'b1b2c3d4-e5f6-7890-abcd-ef1234567890';
  const threadId = 'c1b2c3d4-e5f6-7890-abcd-ef1234567890';

  group('NotificationService.resolveFcmToken', () {
    // Régression : sur iOS, getToken() renvoie null tant qu'APNs n'a pas
    // répondu. uploadCurrentToken part de authStateChanges, déclenché dès la
    // restauration de session au démarrage — donc avant l'inscription APNs. Le
    // jeton null était ignoré en silence, l'appareil n'était jamais enregistré
    // et l'iPhone ne recevait plus aucune notification, sans trace nulle part.
    test('iOS : attend le jeton APNs avant de demander le jeton FCM', () async {
      var apnsCalls = 0;
      final token = await NotificationService.resolveFcmToken(
        isIOS: true,
        // APNs ne répond qu'à la 3ᵉ tentative, comme au démarrage réel.
        getApnsToken: () async {
          apnsCalls++;
          return apnsCalls < 3 ? null : 'apns-token';
        },
        getFcmToken: () async => 'fcm-token',
        retryDelay: Duration.zero,
      );

      expect(token, 'fcm-token');
      expect(apnsCalls, 3);
    });

    // Régression Sentry FLUTTER-Q/P/R : sans jeton APNs, `getToken()` ne
    // renvoie pas null, il lève une FirebaseException. L'appeler après
    // l'abandon transformait l'attente en erreur remontée à chaque reprise.
    test(
      'iOS : abandonne après maxAttempts sans demander le jeton FCM',
      () async {
        var apnsCalls = 0;
        var fcmCalls = 0;
        final token = await NotificationService.resolveFcmToken(
          isIOS: true,
          getApnsToken: () async {
            apnsCalls++;
            return null;
          },
          getFcmToken: () async {
            fcmCalls++;
            throw FirebaseException(
              plugin: 'firebase_messaging',
              code: 'apns-token-not-set',
            );
          },
          maxAttempts: 4,
          retryDelay: Duration.zero,
        );

        expect(token, isNull);
        expect(apnsCalls, 4);
        expect(fcmCalls, 0);
      },
    );

    test('Android : ne consulte jamais APNs', () async {
      var apnsCalls = 0;
      final token = await NotificationService.resolveFcmToken(
        isIOS: false,
        getApnsToken: () async {
          apnsCalls++;
          return null;
        },
        getFcmToken: () async => 'fcm-token',
        retryDelay: Duration.zero,
      );

      expect(token, 'fcm-token');
      expect(apnsCalls, 0);
    });
  });

  group('NotificationService.uploadCurrentToken', () {
    // Service dont getToken() lève une FirebaseException non passagère, avec
    // une sonde de connectivité au choix (null = considéré en ligne). Le code
    // `unknown` est désormais traité comme passager (FLUTTER-QB) et couvert
    // par le groupe « jeton FCM indisponible passagèrement » plus bas.
    NotificationService failingTokenService(
      _RecordingErrorSink sink, {
      Future<bool> Function()? hasConnection,
    }) {
      final fcm = MockFirebaseMessaging();
      when(() => fcm.getToken()).thenThrow(
        FirebaseException(plugin: 'firebase_messaging', code: 'internal-error'),
      );
      return NotificationService(
        apiClient,
        repository,
        deviceIdService,
        ErrorReportingService(sink),
        const FirebaseSessionProbe(),
        fcm,
        hasConnection,
      );
    }

    // Un appareil sans réseau échoue à chaque reprise de l'app : 28
    // événements Sentry identiques pour un seul utilisateur. Le premier
    // suffit à signaler l'appareil non enregistré.
    test('ne remonte l\'échec de résolution du jeton qu\'une fois', () async {
      final sink = _RecordingErrorSink();
      service = failingTokenService(sink);

      await service.uploadCurrentToken();
      await service.uploadCurrentToken();
      await Future<void>.delayed(Duration.zero);

      expect(sink.contexts, hasLength(1));
      expect(
        sink.contexts.single['operation'],
        'notifications.resolve_fcm_token',
      );
    });

    // Sentry FLUTTER-Q / FLUTTER-P : après #322, tous les événements restants
    // avaient `device.online: false`. Firebase Installations exige le réseau
    // pour fabriquer un jeton ; hors ligne, `getToken()` lève une
    // FirebaseException(code: unknown) qui n'est pas un bug. Le
    // réenregistrement repart à la reprise réseau (onAppResumed).
    test('hors ligne : aucune remontée', () async {
      final sink = _RecordingErrorSink();
      service = failingTokenService(sink, hasConnection: () async => false);

      await service.uploadCurrentToken();
      await Future<void>.delayed(Duration.zero);

      expect(sink.contexts, isEmpty);
    });

    test('en ligne : une remontée', () async {
      final sink = _RecordingErrorSink();
      service = failingTokenService(sink, hasConnection: () async => true);

      await service.uploadCurrentToken();
      await Future<void>.delayed(Duration.zero);

      expect(sink.contexts, hasLength(1));
    });

    // La sonde ne doit jamais faire perdre la remontée : si elle lève, on
    // considère l'appareil en ligne.
    test('sonde en erreur : une remontée', () async {
      final sink = _RecordingErrorSink();
      service = failingTokenService(
        sink,
        hasConnection: () async => throw StateError('pas de plugin'),
      );

      await service.uploadCurrentToken();
      await Future<void>.delayed(Duration.zero);

      expect(sink.contexts, hasLength(1));
    });
  });

  // FLUTTER-N1 : `[firebase_messaging/unknown] java.io.IOException: FCM
  // Registration failed!` est un aléa de Google Play Services. Réessayé avec
  // backoff, jamais remonté avant l'épuisement des essais, puis un seul
  // avertissement ; nouvel essai à la prochaine occasion.
  group('NotificationService : jeton FCM indisponible passagèrement', () {
    late MockFirebaseMessaging fcm;
    late _RecordingErrorSink sink;
    late FcmTokenRetry retry;
    late List<Duration> slept;

    FirebaseException registrationFailed() => FirebaseException(
      plugin: 'firebase_messaging',
      code: 'unknown',
      message: 'java.io.IOException: FCM Registration failed!',
    );

    NotificationService build({Future<bool> Function()? hasConnection}) {
      final probe = MockFirebaseSessionProbe();
      when(() => probe.hasRealSession).thenReturn(true);
      final errorReporter = ErrorReportingService(sink);
      retry = FcmTokenRetry(
        reporter: errorReporter,
        sleep: (d) async => slept.add(d),
      );
      return NotificationService(
        apiClient,
        repository,
        deviceIdService,
        errorReporter,
        probe,
        fcm,
        hasConnection,
        retry,
      );
    }

    setUp(() {
      fcm = MockFirebaseMessaging();
      sink = _RecordingErrorSink();
      slept = [];
      when(() => fcm.getToken()).thenThrow(registrationFailed());
    });

    tearDown(() => retry.dispose());

    test('réessaie avec backoff puis un seul avertissement', () async {
      service = build();
      addTearDown(service.dispose);

      await service.uploadCurrentToken();
      await service.uploadCurrentToken();
      await Future<void>.delayed(Duration.zero);

      verify(
        () => fcm.getToken(),
      ).called(2 * (FcmTokenRetry.defaultBackoff.length + 1));
      expect(slept, [
        ...FcmTokenRetry.defaultBackoff,
        ...FcmTokenRetry.defaultBackoff,
      ]);
      expect(sink.contexts, hasLength(1));
      expect(
        sink.contexts.single['operation'],
        'notifications.fcm_token_unavailable_transient',
      );
      expect(sink.contexts.single['_level'], 'warning');
    });

    // FLUTTER-QB : l'échec iOS `[firebase_messaging/unknown]`, sans message,
    // suit le même chemin que l'échec Android : réessayé, puis un seul
    // avertissement, jamais l'erreur `resolve_fcm_token`.
    test('iOS unknown sans message : réessayé puis avertissement', () async {
      when(() => fcm.getToken()).thenThrow(
        FirebaseException(plugin: 'firebase_messaging', code: 'unknown'),
      );
      service = build();
      addTearDown(service.dispose);

      await service.uploadCurrentToken();
      await Future<void>.delayed(Duration.zero);

      verify(
        () => fcm.getToken(),
      ).called(FcmTokenRetry.defaultBackoff.length + 1);
      expect(
        sink.contexts.single['operation'],
        'notifications.fcm_token_unavailable_transient',
      );
    });

    test('hors ligne : aucune remontée', () async {
      service = build(hasConnection: () async => false);
      addTearDown(service.dispose);

      await service.uploadCurrentToken();
      await Future<void>.delayed(Duration.zero);

      expect(sink.contexts, isEmpty);
    });

    test(
      'jeton obtenu au deuxième essai : aucun échec passager remonté',
      () async {
        var calls = 0;
        when(() => fcm.getToken()).thenAnswer((_) async {
          if (++calls == 1) throw registrationFailed();
          return null;
        });
        service = build();
        addTearDown(service.dispose);

        await service.uploadCurrentToken();
        await Future<void>.delayed(Duration.zero);

        expect(calls, 2);
        // Jeton null : remonté comme avant (appareil jamais enregistré), pas
        // comme un échec passager.
        expect(
          sink.contexts.single['operation'],
          'notifications.fcm_token_unavailable',
        );
      },
    );

    test('occasion de réessai (premier plan, réseau) : nouvel essai tant que '
        'le jeton manque', () async {
      service = build();
      addTearDown(service.dispose);
      service.listenTokenRetryOpportunities();

      // Rien d'attendu : aucun essai avant le premier échec.
      retry.notifyRetryOpportunity();
      await pumpEventQueue();
      verifyNever(() => fcm.getToken());

      await service.uploadCurrentToken();
      clearInteractions(fcm);

      retry.notifyRetryOpportunity();
      await pumpEventQueue();

      verify(
        () => fcm.getToken(),
      ).called(FcmTokenRetry.defaultBackoff.length + 1);
      expect(sink.contexts, hasLength(1));
    });
  });

  group('NotificationService.formatAndroidName', () {
    test('préfixe le fabricant quand le modèle ne commence pas par lui', () {
      expect(
        NotificationService.formatAndroidName('xiaomi', '25028RN03Y'),
        'Xiaomi 25028RN03Y',
      );
    });

    test(
      'ne duplique pas le fabricant quand le modèle commence déjà par lui',
      () {
        expect(
          NotificationService.formatAndroidName(
            'Samsung',
            'Samsung Galaxy S22',
          ),
          'Samsung Galaxy S22',
        );
      },
    );

    test('retourne le modèle seul quand le fabricant est vide', () {
      expect(NotificationService.formatAndroidName('', 'Pixel 7'), 'Pixel 7');
    });

    test('ignore la casse pour la détection de duplication', () {
      expect(
        NotificationService.formatAndroidName('SAMSUNG', 'samsung galaxy a54'),
        'samsung galaxy a54',
      );
    });

    test('capitalise la première lettre du fabricant', () {
      expect(
        NotificationService.formatAndroidName('google', 'Pixel 8 Pro'),
        'Google Pixel 8 Pro',
      );
    });

    test('gère les espaces superflus dans manufacturer et model', () {
      expect(
        NotificationService.formatAndroidName('  OnePlus  ', '  Nord 3  '),
        'OnePlus Nord 3',
      );
    });
  });

  group('NotificationService._routeForMessage', () {
    // Sentry FLUTTER-D4 : la push d'une annonce ne portait aucune route.
    test('ADMIN_BROADCAST ouvre la boîte des annonces', () {
      expect(
        service.testRouteForMessage({
          'type': 'ADMIN_BROADCAST',
          'broadcastId': 'b-1',
        }),
        '/notifications/annonces',
      );
      expect(
        NotificationService.announcementsInboxRoute,
        AnnouncementsInboxScreen.route,
      );
    });

    test('type inconnu : toujours aucune route', () {
      expect(service.testRouteForMessage({'type': 'NEW_TYPE'}), isNull);
    });

    test('BID_CREATED ouvre la demande dans « Demandes reçues »', () {
      expect(
        service.testRouteForMessage({
          'type': 'BID_CREATED',
          'bidId': bidId,
          'announcementId': annId,
        }),
        '/demandes?bid=$bidId',
      );
    });

    test('BID_CREATED sans bidId retombe sur la page de l\'annonce', () {
      expect(
        service.testRouteForMessage({
          'type': 'BID_CREATED',
          'announcementId': annId,
        }),
        '/announcements/$annId/bids',
      );
    });

    test('BID_CREATED avec un bidId non UUID ne l\'injecte pas', () {
      expect(
        service.testRouteForMessage({
          'type': 'BID_CREATED',
          'bidId': '../../admin',
          'announcementId': annId,
        }),
        '/announcements/$annId/bids',
      );
    });

    test('BID_ACCEPTED routes to bid detail', () {
      expect(
        service.testRouteForMessage({'type': 'BID_ACCEPTED', 'bidId': bidId}),
        '/bids/$bidId',
      );
    });

    test('BID_REJECTED routes to bid detail', () {
      expect(
        service.testRouteForMessage({'type': 'BID_REJECTED', 'bidId': bidId}),
        '/bids/$bidId',
      );
    });

    test('BID_REJECTED with valid cancellationId routes to rematch screen', () {
      const uuid = '123e4567-e89b-12d3-a456-426614174000';
      expect(
        service.testRouteForMessage({
          'type': 'BID_REJECTED',
          'bidId': bidId,
          'cancellationId': uuid,
        }),
        '/cancellations/$uuid/rematch',
      );
    });

    test(
      'BID_REJECTED with non-UUID cancellationId falls back to bid detail',
      () {
        expect(
          service.testRouteForMessage({
            'type': 'BID_REJECTED',
            'bidId': bidId,
            'cancellationId': '../../evil',
          }),
          '/bids/$bidId',
        );
      },
    );

    test(
      'BID_REJECTED with valid cancellationId and no bidId routes to rematch screen',
      () {
        const uuid = '123e4567-e89b-12d3-a456-426614174000';
        expect(
          service.testRouteForMessage({
            'type': 'BID_REJECTED',
            'cancellationId': uuid,
          }),
          '/cancellations/$uuid/rematch',
        );
      },
    );

    test('automation_capacity_free routes to owner trip detail', () {
      const uuid = '123e4567-e89b-12d3-a456-426614174000';
      expect(
        service.testRouteForMessage({
          'type': 'automation_capacity_free',
          'announcementId': uuid,
        }),
        '/announcements/$uuid/trip',
      );
    });

    test('automation_last_minute routes to bid detail', () {
      expect(
        service.testRouteForMessage({
          'type': 'automation_last_minute',
          'bidId': bidId,
        }),
        '/bids/$bidId',
      );
    });

    test('automation_loyal_sender routes to public trip detail', () {
      const uuid = '123e4567-e89b-12d3-a456-426614174000';
      expect(
        service.testRouteForMessage({
          'type': 'automation_loyal_sender',
          'announcementId': uuid,
        }),
        '/traveler/$uuid',
      );
    });

    test('DELIVERY_CONFIRMED routes to bid detail with action=rate', () {
      expect(
        service.testRouteForMessage({
          'type': 'DELIVERY_CONFIRMED',
          'bidId': bidId,
        }),
        '/bids/$bidId?action=rate',
      );
    });

    test('PAYMENT_RELEASED routes to bid detail', () {
      expect(
        service.testRouteForMessage({
          'type': 'PAYMENT_RELEASED',
          'bidId': bidId,
        }),
        '/bids/$bidId',
      );
    });

    test('DISPUTE_OPENED routes to bid detail', () {
      expect(
        service.testRouteForMessage({'type': 'DISPUTE_OPENED', 'bidId': bidId}),
        '/bids/$bidId',
      );
    });

    test('TRIP_CANCELLED without any id falls back to shipments history', () {
      expect(
        service.testRouteForMessage({'type': 'TRIP_CANCELLED'}),
        '/profile/shipments/history',
      );
    });

    test(
      'TRIP_CANCELLED with valid cancellationId routes to rematch screen',
      () {
        const uuid = '123e4567-e89b-12d3-a456-426614174000';
        expect(
          service.testRouteForMessage({
            'type': 'TRIP_CANCELLED',
            'cancellationId': uuid,
          }),
          '/cancellations/$uuid/rematch',
        );
      },
    );

    test(
      'TRIP_CANCELLED with non-UUID cancellationId falls back to shipments history',
      () {
        expect(
          service.testRouteForMessage({
            'type': 'TRIP_CANCELLED',
            'cancellationId': 'not-a-uuid',
          }),
          '/profile/shipments/history',
        );
      },
    );

    test('TRIP_CANCELLED with bidId only routes to bid detail', () {
      expect(
        service.testRouteForMessage({'type': 'TRIP_CANCELLED', 'bidId': bidId}),
        '/bids/$bidId',
      );
    });

    test('unknown type returns null', () {
      expect(service.testRouteForMessage({'type': 'UNKNOWN'}), isNull);
    });

    test('BID_CREATED without announcementId returns null', () {
      expect(service.testRouteForMessage({'type': 'BID_CREATED'}), isNull);
    });

    test('BID_ACCEPTED without bidId returns null', () {
      expect(service.testRouteForMessage({'type': 'BID_ACCEPTED'}), isNull);
    });

    test('NEW_MESSAGE routes to /messages', () {
      expect(service.testRouteForMessage({'type': 'NEW_MESSAGE'}), '/messages');
    });

    test('negotiation_started routes to thread page', () {
      expect(
        service.testRouteForMessage({
          'type': 'negotiation_started',
          'threadId': threadId,
        }),
        '/negotiations/$threadId',
      );
    });

    test('negotiation_counter routes to thread page', () {
      expect(
        service.testRouteForMessage({
          'type': 'negotiation_counter',
          'threadId': threadId,
        }),
        '/negotiations/$threadId',
      );
    });

    test('negotiation_awaiting_trip routes to thread page', () {
      expect(
        service.testRouteForMessage({
          'type': 'negotiation_awaiting_trip',
          'threadId': threadId,
        }),
        '/negotiations/$threadId',
      );
    });

    test('negotiation_awaiting_payment routes to thread page', () {
      expect(
        service.testRouteForMessage({
          'type': 'negotiation_awaiting_payment',
          'threadId': threadId,
        }),
        '/negotiations/$threadId',
      );
    });

    test('negotiation_started without threadId returns null', () {
      expect(
        service.testRouteForMessage({'type': 'negotiation_started'}),
        isNull,
      );
    });

    test('request_accepted routes to thread page', () {
      expect(
        service.testRouteForMessage({
          'type': 'request_accepted',
          'threadId': threadId,
        }),
        '/negotiations/$threadId',
      );
    });

    test(
      'TRAVELER_NEW_ANNOUNCEMENT routes to traveler announcement detail',
      () {
        const uuid = '123e4567-e89b-12d3-a456-426614174000';
        expect(
          service.testRouteForMessage({
            'type': 'TRAVELER_NEW_ANNOUNCEMENT',
            'announcementId': uuid,
          }),
          '/traveler/$uuid',
        );
      },
    );

    test(
      'TRAVELER_NEW_ANNOUNCEMENT without valid announcementId returns null',
      () {
        expect(
          service.testRouteForMessage({'type': 'TRAVELER_NEW_ANNOUNCEMENT'}),
          isNull,
        );
        expect(
          service.testRouteForMessage({
            'type': 'TRAVELER_NEW_ANNOUNCEMENT',
            'announcementId': 'not-a-uuid',
          }),
          isNull,
        );
      },
    );

    test('CORRIDOR_ALERT routes to the matching trip detail', () {
      const uuid = '123e4567-e89b-12d3-a456-426614174000';
      expect(
        service.testRouteForMessage({
          'type': 'CORRIDOR_ALERT',
          'announcementId': uuid,
        }),
        '/traveler/$uuid',
      );
    });

    test('CORRIDOR_ALERT without valid announcementId returns null', () {
      expect(service.testRouteForMessage({'type': 'CORRIDOR_ALERT'}), isNull);
      expect(
        service.testRouteForMessage({
          'type': 'CORRIDOR_ALERT',
          'announcementId': 'not-a-uuid',
        }),
        isNull,
      );
    });

    test('PACKAGE_MATCH routes to the matching package request detail', () {
      const uuid = '123e4567-e89b-12d3-a456-426614174000';
      expect(
        service.testRouteForMessage({
          'type': 'PACKAGE_MATCH',
          'requestId': uuid,
        }),
        '/package-requests/$uuid/public',
      );
    });

    test('PACKAGE_MATCH without valid requestId returns null', () {
      expect(service.testRouteForMessage({'type': 'PACKAGE_MATCH'}), isNull);
      expect(
        service.testRouteForMessage({
          'type': 'PACKAGE_MATCH',
          'requestId': 'not-a-uuid',
        }),
        isNull,
      );
    });
  });

  // Le handler d'arrière-plan tourne dans un isolate sans GetIt ni ApiClient :
  // il refait l'appel à la main. Sans cet ACK, le backend envoyait un SMS 60 s
  // après chaque notification critique non ouverte, alors que le push était
  // bien arrivé.
  group('ackCriticalFromBackground', () {
    late MockDio dio;

    setUp(() {
      dio = MockDio();
      when(
        () => dio.post<void>(any(), options: any(named: 'options')),
      ).thenAnswer(
        (invocation) async => Response<void>(
          requestOptions: RequestOptions(
            path: invocation.positionalArguments.first as String,
          ),
          statusCode: 204,
        ),
      );
    });

    Future<void> run(Map<String, dynamic> data, {String? idToken = 'jwt'}) =>
        ackCriticalFromBackground(
          data,
          dioOverride: dio,
          idTokenOverride: () async => idToken,
        );

    test('accuse réception d’une notification critique', () async {
      await run({'type': 'PAYMENT_RELEASED', 'notificationId': 'notif-90'});

      final captured = verify(
        () =>
            dio.post<void>(captureAny(), options: captureAny(named: 'options')),
      ).captured;

      expect(captured.first, '/notifications/notif-90/ack');
      expect((captured[1] as Options).headers?['Authorization'], 'Bearer jwt');
    });

    test('n’accuse pas une notification non critique', () async {
      await run({'type': 'BID_CREATED', 'notificationId': 'notif-91'});
      verifyNever(() => dio.post<void>(any(), options: any(named: 'options')));
    });

    test('ne fait rien sans notificationId', () async {
      await run({'type': 'DISPUTE_OPENED'});
      verifyNever(() => dio.post<void>(any(), options: any(named: 'options')));
    });

    test('ne fait rien sans session Firebase', () async {
      await run({
        'type': 'DELIVERY_CONFIRMED',
        'notificationId': 'notif-92',
      }, idToken: null);
      verifyNever(() => dio.post<void>(any(), options: any(named: 'options')));
    });

    test('avale les erreurs réseau — le SMS reste le filet', () async {
      when(
        () => dio.post<void>(any(), options: any(named: 'options')),
      ).thenThrow(Exception('hors ligne'));

      await expectLater(
        run({'type': 'DISPUTE_OPENED', 'notificationId': 'notif-93'}),
        completes,
      );
    });
  });

  // FLUTTER-4B : une notification touchée au lancement à froid, avant que
  // l'app n'écoute navigationStream, était perdue (flux broadcast).
  group('route d\'une notification touchée', () {
    test('sans écouteur : gardée, puis relevée une seule fois', () {
      service.emitRoute('/bids/abc');

      expect(service.takePendingRoute(), '/bids/abc');
      expect(service.takePendingRoute(), isNull);
    });

    test('avec écouteur : émise, rien en attente', () async {
      final routes = <String>[];
      final sub = service.navigationStream.listen(routes.add);
      addTearDown(sub.cancel);

      service.emitRoute('/tracking');
      await Future<void>.delayed(Duration.zero);

      expect(routes, ['/tracking']);
      expect(service.takePendingRoute(), isNull);
    });
  });
}
