// Bandeau « Annuler » des validations rapides : la durée affichée est celle
// du geste (5 s pour un scan du voyageur, 10 s au guichet et pour un lot).
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/tracking/bloc/suivi_validation_cubit.dart';
import 'package:dony/features/tracking/data/models/offline_queue_entry.dart';
import 'package:dony/features/tracking/data/models/scan_method.dart';
import 'package:dony/features/tracking/data/offline_sync_service.dart';
import 'package:dony/features/tracking/data/scan_locator.dart';
import 'package:dony/features/tracking/data/scan_send_guard.dart';
import 'package:dony/features/tracking/presentation/widgets/suivi_validation_toast.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockQueue extends Mock implements OfflineSyncService {}

class _MockLocator extends Mock implements ScanLocator {}

class _MockAnalytics extends Mock implements AnalyticsService {}

void main() {
  late _MockQueue queue;
  late _MockLocator locator;
  late _MockAnalytics analytics;
  final fr = lookupAppLocalizations(AppL10n.fr);

  setUpAll(() => registerFallbackValue(QueueEntryKind.handoverBatch));

  setUp(() {
    queue = _MockQueue();
    locator = _MockLocator();
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    when(() => locator.capture()).thenAnswer((_) async => null);
    when(() => queue.hasQueuedBatch(any(), any())).thenReturn(false);
    when(
      () => queue.queueBatch(
        announcementId: any(named: 'announcementId'),
        kind: any(named: 'kind'),
        notBefore: any(named: 'notBefore'),
      ),
    ).thenAnswer((_) async => 1);
    when(
      () => queue.queueScan(
        bidId: any(named: 'bidId'),
        eventType: any(named: 'eventType'),
        gpsLat: any(named: 'gpsLat'),
        gpsLon: any(named: 'gpsLon'),
        gpsLabel: any(named: 'gpsLabel'),
        photoPath: any(named: 'photoPath'),
        scanMethod: any(named: 'scanMethod'),
        trackingNumber: any(named: 'trackingNumber'),
        notBefore: any(named: 'notBefore'),
      ),
    ).thenAnswer((_) async => 2);
    when(
      () => queue.sendScheduledBatch(
        any(),
        canShowRefusal: any(named: 'canShowRefusal'),
      ),
    ).thenAnswer((_) async => null);
    when(
      () => queue.sendScheduled(
        any(),
        position: any(named: 'position'),
        canShowRefusal: any(named: 'canShowRefusal'),
      ),
    ).thenAnswer((_) async => null);
  });

  Future<SuiviValidationCubit> pump(WidgetTester tester) async {
    final cubit = SuiviValidationCubit(
      queue,
      locator,
      analytics,
      guard: ScanSendGuard(),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: AppL10n.fr,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: BlocProvider.value(
            value: cubit,
            child: const SuiviPendingValidations(),
          ),
        ),
      ),
    );
    return cubit;
  }

  Future<void> finish(WidgetTester tester, SuiviValidationCubit cubit) async {
    await tester.pump(const Duration(seconds: 11));
    await cubit.close();
    await tester.pumpWidget(const SizedBox());
  }

  testWidgets('lot du trajet : 10 s affichées, encore 5 s à mi-chemin', (
    tester,
  ) async {
    final cubit = await pump(tester);
    cubit.scheduleBatch(
      announcementId: 't1',
      kind: QueueEntryKind.handoverBatch,
      label: '3 colis',
    );
    await tester.pump();
    expect(find.text(fr.suiviToastSendingIn('no', 10)), findsOneWidget);
    expect(
      cubit.state.pending.single.undoDelay,
      SuiviValidationCubit.storeUndoDelay,
    );

    await tester.pump(const Duration(seconds: 5));
    expect(find.text(fr.suiviToastSendingIn('no', 5)), findsOneWidget);
    expect(find.text(fr.suiviToastSendingIn('no', 0)), findsNothing);
    await finish(tester, cubit);
  });

  testWidgets('geste au guichet (atStore) : 10 s aussi', (tester) async {
    final cubit = await pump(tester);
    cubit.schedule(
      bidId: 'b1',
      step: 'TRANSIT',
      parcelLabel: 'DON-1',
      method: ScanMethod.qr,
      atStore: true,
    );
    await tester.pump();
    expect(find.text(fr.suiviToastSendingIn('no', 10)), findsOneWidget);
    await finish(tester, cubit);
  });

  testWidgets('scan ordinaire du voyageur : 5 s, inchangé', (tester) async {
    final cubit = await pump(tester);
    cubit.schedule(
      bidId: 'b1',
      step: 'TRANSIT',
      parcelLabel: 'DON-1',
      method: ScanMethod.qr,
    );
    await tester.pump();
    expect(find.text(fr.suiviToastSendingIn('no', 5)), findsOneWidget);
    expect(cubit.state.pending.single.undoDelay, cubit.delay);
    await tester.pump(const Duration(seconds: 3));
    expect(find.text(fr.suiviToastSendingIn('no', 2)), findsOneWidget);
    await finish(tester, cubit);
  });
}
