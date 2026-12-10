import 'dart:io';

import 'package:dony/core/design/theme/app_theme.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/storage/hive_service.dart';
import 'package:dony/features/tracking/data/offline_sync_service.dart';
import 'package:dony/features/tracking/presentation/screens/offline_scan_queue_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hive/hive.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/l10n_test_helpers.dart';

class _MockOfflineSyncService extends Mock implements OfflineSyncService {}

late Directory _tempDir;
late HiveService _hiveService;

Future<void> _setUpHive() async {
  _tempDir = await Directory.systemTemp.createTemp('offline_queue_test_');
  Hive.init(_tempDir.path);
  await Hive.openBox<Map>(HiveService.offlineQueueBox);
  _hiveService = HiveService();

  if (getIt.isRegistered<HiveService>()) {
    getIt.unregister<HiveService>();
  }
  getIt.registerSingleton<HiveService>(_hiveService);
}

Future<void> _tearDownHive() async {
  await Hive.close();
  await _tempDir.delete(recursive: true);
  if (getIt.isRegistered<HiveService>()) {
    getIt.unregister<HiveService>();
  }
}

Widget _buildApp() => MaterialApp.router(
  theme: AppTheme.light(),
  routerConfig: GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => const OfflineScanQueueScreen()),
    ],
  ),
);

void main() {
  setUpAll(() async => _setUpHive());
  tearDownAll(() async => _tearDownHive());

  setUp(() async {
    // Clear queue between tests
    await Hive.box<Map>(HiveService.offlineQueueBox).clear();
  });

  group('OfflineScanQueueScreen — empty queue', () {
    testWidgets('shows Vos scans sont en sécurité alert', (tester) async {
      await tester.pumpWidget(_buildApp());
      await tester.pump();
      expect(find.text('Vos lectures sont en sécurité'), findsOneWidget);
    });

    testWidgets('shows FILE D\'ATTENTE — 0 when empty', (tester) async {
      await tester.pumpWidget(_buildApp());
      await tester.pump();
      expect(find.text("File d'attente (0)"), findsOneWidget);
    });

    testWidgets('shows empty state message when queue is empty', (
      tester,
    ) async {
      await tester.pumpWidget(_buildApp());
      await tester.pump();
      expect(find.text('Aucune lecture en attente.'), findsOneWidget);
    });
  });

  group('OfflineScanQueueScreen — en-tête (FLUTTER-KN)', () {
    testWidgets('la pastille Hors-ligne est dans le contenu, pas dans '
        'l AppBar : le titre garde sa place à 360 dp', (tester) async {
      tester.view.physicalSize = const Size(720, 1640);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_buildApp());
      await tester.pump();

      final badge = find.byKey(const Key('offline-queue-badge'));
      expect(badge, findsOneWidget);
      expect(
        find.descendant(of: find.byType(AppBar), matching: badge),
        findsNothing,
      );
      final title = find.descendant(
        of: find.byType(AppBar),
        matching: find.text('Lectures hors-ligne'),
      );
      expect(title, findsOneWidget);
      // Retour (56) et scarabée (48) seuls à côté : le titre dispose de
      // plus de 200 dp. Avec la pastille, il en restait ≈ 120 et « Lectures
      // hors-ligne » (≈ 190 dp en Plus Jakarta) se coupait en « Lectures ho… ».
      expect(tester.getSize(title).width, greaterThan(200));
    });
  });

  group('OfflineScanQueueScreen — with queue items', () {
    setUp(() async {
      final now = DateTime.now().toUtc();
      await Hive.box<Map>(HiveService.offlineQueueBox).addAll([
        {
          'bidId': 'A47C000000',
          'eventType': 'DEPART',
          'offlineTimestamp': now
              .subtract(const Duration(minutes: 2))
              .toIso8601String(),
        },
        {
          'bidId': 'B891X00000',
          'eventType': 'TRANSIT',
          'offlineTimestamp': now
              .subtract(const Duration(minutes: 4))
              .toIso8601String(),
        },
      ]);
    });

    testWidgets('shows correct count in section header', (tester) async {
      await tester.pumpWidget(_buildApp());
      await tester.pump();
      expect(find.text("File d'attente (2)"), findsOneWidget);
    });

    testWidgets('shows short bid codes for each item', (tester) async {
      await tester.pumpWidget(_buildApp());
      await tester.pump();
      expect(find.textContaining('colis #A47C'), findsOneWidget);
      expect(find.textContaining('colis #B891'), findsOneWidget);
    });

    testWidgets('nomme les étapes réelles de la file (DEPART, TRANSIT)', (
      tester,
    ) async {
      await tester.pumpWidget(_buildApp());
      await tester.pump();
      // Même vocabulaire que le reste du suivi (trackingStepLabel).
      expect(find.text('Récupération'), findsOneWidget);
      expect(find.text('Transit'), findsOneWidget);
      expect(find.textContaining('Récupération enregistrée'), findsOneWidget);
      expect(find.textContaining('En transit sauvegardé'), findsOneWidget);
      // Jamais le libellé de repli pour une étape connue.
      expect(find.text('file'), findsNothing);
    });

    testWidgets('shows correct count in alert banner subtitle', (tester) async {
      await tester.pumpWidget(_buildApp());
      await tester.pump();
      expect(find.textContaining('2 lectures en attente'), findsOneWidget);
    });

    testWidgets('shows Hors-ligne chip', (tester) async {
      await tester.pumpWidget(_buildApp());
      await tester.pump();
      expect(find.text('Hors-ligne'), findsOneWidget);
    });

    testWidgets('shows footer message', (tester) async {
      await tester.pumpWidget(_buildApp());
      await tester.pump();
      expect(
        find.text('Continuez les lectures même sans réseau.'),
        findsOneWidget,
      );
    });

    testWidgets('anglais — titre, badge et pied de page traduits', (
      tester,
    ) async {
      useEnglish();
      await tester.pumpWidget(_buildApp());
      await tester.pump();
      expect(find.text('Offline scans'), findsOneWidget);
      expect(find.text('Offline'), findsOneWidget);
      expect(find.text('Queue (2)'), findsOneWidget);
      expect(
        find.text('Keep scanning even without a network connection.'),
        findsOneWidget,
      );
    });
  });

  group('OfflineScanQueueScreen — correction d\'accord à 1', () {
    setUp(() async {
      final now = DateTime.now().toUtc();
      await Hive.box<Map>(HiveService.offlineQueueBox).addAll([
        {
          'bidId': 'A47C000000',
          'eventType': 'DEPART',
          'offlineTimestamp': now
              .subtract(const Duration(minutes: 2))
              .toIso8601String(),
        },
      ]);
    });

    testWidgets('affiche "1 lecture en attente" (pas "1 lectures") — fr', (
      tester,
    ) async {
      await tester.pumpWidget(_buildApp());
      await tester.pump();
      expect(
        find.textContaining(
          '1 lecture en attente. On l\'enverra dès que vous récupérez du réseau.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('anglais — "1 scan pending"', (tester) async {
      useEnglish();
      await tester.pumpWidget(_buildApp());
      await tester.pump();
      expect(
        find.textContaining(
          '1 scan pending. We\'ll send it as soon as you\'re back online.',
        ),
        findsOneWidget,
      );
    });
  });

  // FLUTTER-KZ : l'étape restait « en attente du réseau » sans aucun moyen de
  // la renvoyer quand le téléphone ne changeait pas de réseau.
  group('OfflineScanQueueScreen — réessayer maintenant', () {
    late _MockOfflineSyncService sync;

    setUp(() {
      sync = _MockOfflineSyncService();
      when(() => sync.syncAll()).thenAnswer((_) async {});
      if (getIt.isRegistered<OfflineSyncService>()) {
        getIt.unregister<OfflineSyncService>();
      }
      getIt.registerSingleton<OfflineSyncService>(sync);
    });

    tearDown(() => getIt.unregister<OfflineSyncService>());

    testWidgets('file vide : pas de bouton', (tester) async {
      await tester.pumpWidget(_buildApp());
      await tester.pump();
      expect(find.byKey(const Key('offline-queue-retry')), findsNothing);
    });

    testWidgets('étape en attente : le bouton relance l\'envoi', (
      tester,
    ) async {
      await tester.runAsync(
        () => Hive.box<Map>(HiveService.offlineQueueBox).add({
          'bidId': 'bid-123',
          'eventType': 'DEPART',
          'offlineTimestamp': DateTime.now().toUtc().toIso8601String(),
        }),
      );
      await tester.pumpWidget(_buildApp());
      await tester.pump();

      final button = find.byKey(const Key('offline-queue-retry'));
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pump();

      verify(() => sync.syncAll()).called(1);
    });

    testWidgets('étape envoyée : retirée de la liste sans rouvrir l\'écran', (
      tester,
    ) async {
      final box = Hive.box<Map>(HiveService.offlineQueueBox);
      final key = await tester.runAsync(
        () => box.add({
          'bidId': 'bid-123',
          'eventType': 'DEPART',
          'offlineTimestamp': DateTime.now().toUtc().toIso8601String(),
        }),
      );
      await tester.pumpWidget(_buildApp());
      await tester.pump();
      expect(find.byKey(const Key('offline-queue-retry')), findsOneWidget);

      await tester.runAsync(() => box.delete(key));
      await tester.pump();

      expect(find.byKey(const Key('offline-queue-retry')), findsNothing);
    });
  });

  // T6 : étape du magasin, lots du trajet, gestes refusés au rejeu.
  group('OfflineScanQueueScreen — magasins (T6)', () {
    setUp(() async {
      if (!Hive.isBoxOpen(HiveService.userPrefsBox)) {
        await Hive.openBox(HiveService.userPrefsBox);
      }
      await Hive.box(HiveService.userPrefsBox).clear();
      final now = DateTime.now().toUtc().toIso8601String();
      await Hive.box<Map>(HiveService.offlineQueueBox).addAll([
        {
          'bidId': 'C123000000',
          'eventType': 'STORE_ARRIVAL',
          'offlineTimestamp': now,
        },
        {
          'kind': 'handover_batch',
          'announcementId': 'ab12cd34',
          'offlineTimestamp': now,
        },
        {
          'kind': 'arrived_batch',
          'announcementId': 'ef56gh78',
          'offlineTimestamp': now,
        },
      ]);
    });

    testWidgets('nomme l\'arrivée au magasin et les lots', (tester) async {
      await tester.pumpWidget(_buildApp());
      await tester.pump();
      expect(find.text("File d'attente (3)"), findsOneWidget);
      expect(find.text('Arrivé au magasin'), findsOneWidget);
      expect(find.textContaining('Colis reçu au magasin'), findsOneWidget);
      expect(find.textContaining('colis #C123'), findsOneWidget);
      expect(find.textContaining('trajet #AB12'), findsOneWidget);
      expect(find.text('Remise'), findsOneWidget);
      expect(find.textContaining('Colis remis au voyageur'), findsOneWidget);
      expect(find.textContaining('trajet #EF56'), findsOneWidget);
      expect(find.text('Arrivée'), findsOneWidget);
      expect(find.textContaining('Colis arrivés'), findsOneWidget);
      expect(find.textContaining('Colis arrivés au magasin'), findsNothing);
      expect(find.text('file'), findsNothing);
    });

    testWidgets('geste refusé au rejeu : « Ce colis n\'est plus pour vous », '
        'fermé par « Compris »', (tester) async {
      await tester.runAsync(
        () => Hive.box(HiveService.userPrefsBox).put(
          OfflineSyncService.blockedEntriesKey,
          [
            {
              'kind': 'scan',
              'code': 'wrong-store',
              'bidId': 'C123000000',
              'eventType': 'STORE_ARRIVAL',
              'at': DateTime.now().toUtc().toIso8601String(),
            },
          ],
        ),
      );
      await tester.pumpWidget(_buildApp());
      await tester.pump();

      expect(find.text('Non envoyés'), findsOneWidget);
      expect(find.text("Ce colis n'est plus pour vous"), findsOneWidget);
      final dismiss = find.byKey(const Key('offline-queue-blocked-dismiss-0'));
      await tester.ensureVisible(dismiss);
      await tester.runAsync(() async {
        await tester.tap(dismiss);
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pump();

      expect(find.text("Ce colis n'est plus pour vous"), findsNothing);
      expect(find.text('Non envoyés'), findsNothing);
    });

    testWidgets('identité à vérifier : texte qui dit quoi faire, bouton vers '
        'la vérification', (tester) async {
      await tester.runAsync(
        () => Hive.box(HiveService.userPrefsBox).put(
          OfflineSyncService.blockedEntriesKey,
          [
            {
              'kind': 'scan',
              'code': 'storekeeper-kyc-required',
              'bidId': 'C123000000',
              'eventType': 'STORE_ARRIVAL',
              'at': '2026-12-01T10:00:00Z',
            },
          ],
        ),
      );
      final visited = <String>[];
      await tester.pumpWidget(
        MaterialApp.router(
          theme: AppTheme.light(),
          routerConfig: GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (_, _) => const OfflineScanQueueScreen(),
              ),
              GoRoute(
                path: '/kyc/verify',
                builder: (_, state) {
                  visited.add(state.uri.toString());
                  return const SizedBox();
                },
              ),
            ],
          ),
        ),
      );
      await tester.pump();

      expect(
        find.text('Vérifiez votre identité dans Moi, puis réessayez.'),
        findsOneWidget,
      );
      final verify = find.byKey(const Key('offline-queue-blocked-kyc-0'));
      await tester.ensureVisible(verify);
      await tester.tap(verify);
      await tester.pumpAndSettle();
      expect(visited, ['/kyc/verify?back=1']);
    });

    testWidgets('anglais à 360 dp : libellés traduits, rien ne déborde', (
      tester,
    ) async {
      useEnglish();
      tester.view.physicalSize = const Size(720, 1640);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.runAsync(
        () => Hive.box(HiveService.userPrefsBox).put(
          OfflineSyncService.blockedEntriesKey,
          [
            {
              'kind': 'arrived_batch',
              'code': 'storekeeper-kyc-required',
              'announcementId': 'ef56gh78',
              'at': '2026-12-01T10:00:00Z',
            },
            {
              'kind': 'handover_batch',
              'code': 'store-not-found',
              'announcementId': 'ab12cd34',
              'at': '2026-12-01T10:00:00Z',
            },
          ],
        ),
      );
      await tester.pumpWidget(_buildApp());
      await tester.pump();

      expect(find.text('Arrived at the store'), findsOneWidget);
      expect(find.text('Handover'), findsOneWidget);
      expect(find.textContaining('trip #AB12'), findsWidgets);
      expect(find.text('Not sent'), findsOneWidget);
      expect(
        find.text('Verify your identity in Profile, then try again.'),
        findsOneWidget,
      );
      expect(find.text('This step is no longer possible'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
