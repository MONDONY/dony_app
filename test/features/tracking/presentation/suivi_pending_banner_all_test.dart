// T9 (critère c) : la bannière de toute la file (onglet d'un magasinier)
// distingue les remises qui attendent la décision de l'équipe de celles qui
// attendent le réseau.
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/features/tracking/data/offline_sync_service.dart';
import 'package:dony/features/tracking/presentation/widgets/suivi_validate_content.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockSync extends Mock implements OfflineSyncService {}

void main() {
  late _MockSync sync;

  setUp(() {
    sync = _MockSync();
    final changes = ValueNotifier<int>(0);
    addTearDown(changes.dispose);
    when(() => sync.queueChanges).thenReturn(changes);
    when(() => sync.blockedEntryChanges).thenReturn(changes);
    when(() => sync.blockedEntries).thenReturn(const []);
    if (getIt.isRegistered<OfflineSyncService>()) {
      getIt.unregister<OfflineSyncService>();
    }
    getIt.registerSingleton<OfflineSyncService>(sync);
  });

  tearDown(() => getIt.unregister<OfflineSyncService>());

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: AppL10n.fr,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(body: SuiviPendingScansBanner.all()),
      ),
    );
    await tester.pump();
  }

  testWidgets('remises en attente de décision : jamais « retour du réseau »', (
    tester,
  ) async {
    when(() => sync.pendingCount).thenReturn(2);
    when(() => sync.awaitingDecisionCount).thenReturn(2);
    await pump(tester);

    expect(find.textContaining('retour du réseau'), findsNothing);
    expect(
      find.text("2 remises attendent la décision de l'équipe Yadony."),
      findsOneWidget,
    );
  });

  testWidgets('mélange : une en attente de réseau, une de décision', (
    tester,
  ) async {
    when(() => sync.pendingCount).thenReturn(2);
    when(() => sync.awaitingDecisionCount).thenReturn(1);
    await pump(tester);

    expect(
      find.text(
        '1 scan en attente. Il part tout seul dès le retour du réseau.',
      ),
      findsOneWidget,
    );
    expect(
      find.text("1 remise attend la décision de l'équipe Yadony."),
      findsOneWidget,
    );
  });
}
