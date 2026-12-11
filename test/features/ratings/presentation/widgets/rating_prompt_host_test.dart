import 'package:dony/core/design/theme/app_theme.dart';
import 'package:dony/features/ratings/bloc/rating_prompt_cubit.dart';
import 'package:dony/features/ratings/data/models/rating_request.dart';
import 'package:dony/features/ratings/data/rating_queue_repository.dart';
import 'package:dony/features/ratings/data/rating_sheet_throttle.dart';
import 'package:dony/features/ratings/presentation/widgets/rating_prompt_host.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepo extends Mock implements RatingQueueRepository {}

class _MockBox extends Mock implements Box<dynamic> {}

RatingRequest _request(String id, String name) => RatingRequest(
  id: id,
  raterRole: RaterRole.traveler,
  otherPartyId: 'u-$id',
  otherPartyName: name,
  identityVerified: true,
  departureCity: 'Paris',
  arrivalCity: 'Dakar',
  departureDate: DateTime.utc(2026, 12, 12),
  parcelCount: 1,
  totalWeightKg: 4,
  lastDeliveredAt: DateTime.utc(2026, 12, 14),
  expiresAt: DateTime.utc(2026, 12, 28),
  bidIds: ['b-$id'],
);

/// Le shell, réduit à son invite d'avis : `MainShell` monte trop de
/// dépendances pour être testé isolément (voir main_shell_l10n_test.dart).
void main() {
  late _MockRepo repo;
  late RatingSheetThrottle throttle;
  late DateTime now;
  final stored = <String, dynamic>{};

  setUp(() {
    stored.clear();
    final box = _MockBox();
    when(
      () => box.get(any()),
    ).thenAnswer((inv) => stored[inv.positionalArguments.first as String]);
    when(() => box.put(any(), any())).thenAnswer((inv) async {
      stored[inv.positionalArguments[0] as String] = inv.positionalArguments[1];
    });
    repo = _MockRepo();
    throttle = RatingSheetThrottle(box);
    now = DateTime.utc(2026, 12, 15, 9);
  });

  Future<({RatingPromptCubit cubit, List<int> legacy})> pump(
    WidgetTester tester, {
    bool Function()? canPresent,
  }) async {
    final cubit = RatingPromptCubit(repo, throttle, now: () => now);
    addTearDown(cubit.close);
    final legacy = <int>[];
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(
          path: '/home',
          builder: (_, _) => RatingPromptHost(
            cubit: cubit,
            enabled: () => true,
            canPresent: (_) => canPresent?.call() ?? true,
            onLegacy: () => legacy.add(1),
            child: const Scaffold(body: Text('accueil-test')),
          ),
        ),
        GoRoute(
          path: '/ratings/pending',
          builder: (_, _) => const Scaffold(body: Text('file-test')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: AppTheme.light(),
        locale: AppL10n.fr,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
    await tester.pumpAndSettle();
    return (cubit: cubit, legacy: legacy);
  }

  Future<void> backToForeground(WidgetTester tester) async {
    final binding = tester.binding;
    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pumpAndSettle();
  }

  testWidgets('file de 2 : la feuille s\'ouvre une fois, pas au retour dans '
      'l\'heure', (tester) async {
    when(() => repo.fetchQueue()).thenAnswer(
      (_) async => RatingQueueLoaded([
        _request('1', 'Fatou Diop'),
        _request('2', 'Moussa Sow'),
      ]),
    );
    await pump(tester);
    expect(find.text('2 avis à donner'), findsOneWidget);

    await tester.tap(find.text('plus tard'));
    await tester.pumpAndSettle();
    expect(find.text('2 avis à donner'), findsNothing);

    now = now.add(const Duration(hours: 1));
    await backToForeground(tester);
    expect(find.text('2 avis à donner'), findsNothing);
    verify(() => repo.fetchQueue()).called(1);
  });

  testWidgets('le lendemain, la feuille revient au retour', (tester) async {
    when(
      () => repo.fetchQueue(),
    ).thenAnswer((_) async => RatingQueueLoaded([_request('1', 'Fatou')]));
    await pump(tester);
    await tester.tap(find.text('plus tard'));
    await tester.pumpAndSettle();

    now = now.add(const Duration(hours: 24));
    await backToForeground(tester);
    expect(find.text('1 avis à donner'), findsOneWidget);
  });

  testWidgets('ancien back : l\'ancien chemin est demandé', (tester) async {
    when(
      () => repo.fetchQueue(),
    ).thenAnswer((_) async => const RatingQueueNotSupported());
    final r = await pump(tester);
    expect(r.legacy, [1]);
    expect(find.text('1 avis à donner'), findsNothing);
  });

  testWidgets('feuille empêchée (fenêtre des confirmations, appel) : rien, '
      'et redemandée au retour suivant', (tester) async {
    when(
      () => repo.fetchQueue(),
    ).thenAnswer((_) async => RatingQueueLoaded([_request('1', 'Fatou')]));
    var allowed = false;
    await pump(tester, canPresent: () => allowed);
    expect(find.text('1 avis à donner'), findsNothing);
    expect(stored, isEmpty, reason: 'pas d\'horodatage sans feuille');

    allowed = true;
    await backToForeground(tester);
    expect(find.text('1 avis à donner'), findsOneWidget);
  });
}
