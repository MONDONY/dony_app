import 'dart:async';

import 'package:dony/core/network/api_client.dart';
import 'package:dony/core/services/device_id_service.dart';
import 'package:dony/core/services/firebase_session_probe.dart';
import 'package:dony/features/notifications/data/fcm_token_retry.dart';
import 'package:dony/features/notifications/data/notification_repository.dart';
import 'package:dony/features/notifications/data/notification_service.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockApiClient extends Mock implements ApiClient {}

class _MockNotificationRepository extends Mock
    implements NotificationRepository {}

class _MockDeviceIdService extends Mock implements DeviceIdService {}

class _MockFirebaseMessaging extends Mock implements FirebaseMessaging {}

class _MockLocalNotifications extends Mock
    implements FlutterLocalNotificationsPlugin {}

/// FLUTTER-R7 : au premier plan, les push étaient muettes sur iPhone. Le seul
/// délégué `UNUserNotificationCenter` (firebase_messaging) répondait « aucune
/// présentation », y compris pour la notification locale affichée par l'app.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockFirebaseMessaging fcm;
  late _MockLocalNotifications local;
  late NotificationService service;

  setUpAll(() {
    registerFallbackValue(const InitializationSettings());
    registerFallbackValue(const NotificationDetails());
  });

  setUp(() {
    fcm = _MockFirebaseMessaging();
    local = _MockLocalNotifications();
    when(
      () => local.initialize(
        any(),
        onDidReceiveNotificationResponse: any(
          named: 'onDidReceiveNotificationResponse',
        ),
      ),
    ).thenAnswer((_) async => true);
    when(
      () => local.getNotificationAppLaunchDetails(),
    ).thenAnswer((_) async => null);
    when(
      () => local.show(
        any(),
        any(),
        any(),
        any(),
        payload: any(named: 'payload'),
      ),
    ).thenAnswer((_) async {});
    when(() => fcm.getInitialMessage()).thenAnswer((_) async => null);
    when(() => fcm.onTokenRefresh).thenAnswer((_) => const Stream.empty());
    when(
      () => fcm.setForegroundNotificationPresentationOptions(
        alert: any(named: 'alert'),
        badge: any(named: 'badge'),
        sound: any(named: 'sound'),
      ),
    ).thenAnswer((_) async {});

    service = NotificationService(
      _MockApiClient(),
      _MockNotificationRepository(),
      _MockDeviceIdService(),
      null,
      const FirebaseSessionProbe(),
      fcm,
      null,
      FcmTokenRetry(),
      local,
    );
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    service.dispose();
  });

  RemoteMessage message() => const RemoteMessage(
    data: {'type': 'NEW_MESSAGE', 'conversationId': 'c1'},
    notification: RemoteNotification(title: 'Awa', body: 'Bonjour'),
  );

  test(
    'initialize pose les options de présentation au premier plan (iOS)',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

      await service.initialize();

      verify(
        () => fcm.setForegroundNotificationPresentationOptions(
          alert: true,
          badge: true,
          sound: true,
        ),
      ).called(1);
    },
  );

  test('iOS : pas de notification locale, la bannière vient du système', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

    service.testHandleForegroundMessage(message());

    verifyNever(
      () => local.show(
        any(),
        any(),
        any(),
        any(),
        payload: any(named: 'payload'),
      ),
    );
  });

  test('iOS : la push est toujours relayée aux écrans ouverts', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final received = <Map<String, dynamic>>[];
    final sub = service.foregroundPushStream.listen(received.add);
    addTearDown(sub.cancel);

    service.testHandleForegroundMessage(message());
    await Future<void>.delayed(Duration.zero);

    expect(received.single['type'], 'NEW_MESSAGE');
  });

  group('newMessageStream (liste des conversations à relire)', () {
    late int signals;
    late StreamSubscription<void> sub;

    setUp(() {
      signals = 0;
      sub = service.newMessageStream.listen((_) => signals++);
    });

    tearDown(() => sub.cancel());

    for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
      test('message reçu application ouverte (${platform.name})', () async {
        debugDefaultTargetPlatformOverride = platform;

        service.testHandleForegroundMessage(message());
        await pumpEventQueue();

        expect(signals, 1);
      });
    }

    test('notification de message touchée', () async {
      service.testHandleNotificationTap(message());
      await pumpEventQueue();

      expect(signals, 1);
    });

    test('une autre notification ne relit pas la liste', () async {
      const other = RemoteMessage(data: {'type': 'WHEEL_READY'});

      service
        ..testHandleForegroundMessage(other)
        ..testHandleNotificationTap(other);
      await pumpEventQueue();

      expect(signals, 0);
    });
  });

  test('Android : notification locale toujours affichée', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;

    service.testHandleForegroundMessage(message());

    verify(
      () => local.show(
        any(),
        'Awa',
        'Bonjour',
        any(),
        payload: any(named: 'payload'),
      ),
    ).called(1);
  });

  test(
    'Android : un push regroupé reprend la clé du back comme tag, avec l’identifiant 0',
    () {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;

      service.testHandleForegroundMessage(
        const RemoteMessage(
          data: {
            'type': 'NEW_MESSAGE',
            'conversationId': 'conv_c1',
            'collapseKey': 'chat:conv_c1',
          },
          notification: RemoteNotification(title: 'Awa', body: 'Bonjour'),
        ),
      );

      final captured = verify(
        () => local.show(
          0,
          'Awa',
          'Bonjour',
          captureAny(),
          payload: any(named: 'payload'),
        ),
      ).captured;
      final details = captured.single as NotificationDetails;
      expect(details.android?.tag, 'chat:conv_c1');
    },
  );

  test('Android : sans clé, chaque push garde sa propre notification', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;

    service.testHandleForegroundMessage(message());

    final captured = verify(
      () => local.show(
        any(),
        'Awa',
        'Bonjour',
        captureAny(),
        payload: any(named: 'payload'),
      ),
    ).captured;
    expect((captured.single as NotificationDetails).android?.tag, isNull);
  });

  test('Android : le message de bienvenue du filleul s’affiche en entier '
      '(texte déplié, le code reste lisible)', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    const body = 'Vous avez été parrainé par Fatou. Voici votre code AMINA05.';

    service.testHandleForegroundMessage(
      const RemoteMessage(
        data: {'type': 'REFERRAL_WELCOME'},
        notification: RemoteNotification(title: 'Bienvenue', body: body),
      ),
    );

    final captured = verify(
      () => local.show(
        any(),
        'Bienvenue',
        body,
        captureAny(),
        payload: any(named: 'payload'),
      ),
    ).captured;
    final style =
        (captured.single as NotificationDetails).android?.styleInformation;
    expect(style, isA<BigTextStyleInformation>());
    expect((style! as BigTextStyleInformation).bigText, body);
  });

  test('Android : les autres push gardent le style par défaut', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;

    service.testHandleForegroundMessage(message());

    final captured = verify(
      () => local.show(
        any(),
        'Awa',
        'Bonjour',
        captureAny(),
        payload: any(named: 'payload'),
      ),
    ).captured;
    expect(
      (captured.single as NotificationDetails).android?.styleInformation,
      isNull,
    );
  });
}
