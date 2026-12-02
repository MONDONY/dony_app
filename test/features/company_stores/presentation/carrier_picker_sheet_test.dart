import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/error/error_catalog.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/company_stores/bloc/carrier_picker_cubit.dart';
import 'package:dony/features/company_stores/data/models/carrier_candidate_model.dart';
import 'package:dony/features/company_stores/data/repositories/company_stores_repository.dart';
import 'package:dony/features/company_stores/presentation/widgets/carrier_picker_sheet.dart';
import 'package:dony/features/company_stores/presentation/widgets/trip_carrier_field.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../matching/presentation/widgets/trip_owner/trip_card_harness.dart'
    show loadAppFonts;

class _MockRepository extends Mock implements CompanyStoresRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

const _moussa = CarrierCandidateModel(
  id: 'u1',
  name: 'Moussa',
  username: 'moussa.d',
);
const _fanta = CarrierCandidateModel(
  id: 'u2',
  name: 'Fanta',
  username: 'fanta.t',
);

void main() {
  setUpAll(loadAppFonts);
  late _MockRepository repo;
  late _MockAnalytics analytics;
  final fr = lookupAppLocalizations(AppL10n.fr);
  final en = lookupAppLocalizations(AppL10n.en);

  setUp(() {
    repo = _MockRepository();
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    when(
      () => repo.listCarrierCandidates(),
    ).thenAnswer((_) async => [_moussa, _fanta]);
  });

  Future<(CarrierPickerCubit, List<bool?>)> pump(
    WidgetTester tester, {
    Locale locale = AppL10n.fr,
    double width = 390,
    String? announcementId,
  }) async {
    tester.view.physicalSize = Size(width, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final cubit = CarrierPickerCubit(
      repo,
      analytics,
      announcementId: announcementId,
    );
    addTearDown(cubit.close);
    await cubit.load(isCompany: true);
    final results = <bool?>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async =>
                  results.add(await CarrierPickerSheet.show(context, cubit)),
              child: const Text('ouvrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('ouvrir'));
    await tester.pumpAndSettle();
    return (cubit, results);
  }

  for (final (locale, l) in [(AppL10n.fr, fr), (AppL10n.en, en)]) {
    testWidgets('carrier_picker_lists_candidates_and_none_option '
        '(${locale.languageCode}, 360 dp)', (tester) async {
      await pump(tester, locale: locale, width: 360);

      expect(tester.takeException(), isNull);
      expect(find.text(l.tripCarrierTitle), findsOneWidget);
      expect(find.text('Moussa'), findsOneWidget);
      expect(find.text('@moussa.d'), findsOneWidget);
      expect(find.text('Fanta'), findsOneWidget);
      expect(find.text(l.tripCarrierNone), findsOneWidget);
      expect(find.text(l.tripCarrierNoneSubtitle), findsOneWidget);
      expect(find.text(l.tripCarrierChangeNote), findsOneWidget);
      expect(find.text(l.tripCarrierWeeklyLimit(3)), findsOneWidget);

      // Une action, collée en bas, libellé sur une ligne à sa taille.
      final save = find.widgetWithText(DonyButton, l.commonSave);
      expect(save, findsOneWidget);
      expect(
        find.ancestor(of: save, matching: find.byType(SingleChildScrollView)),
        findsNothing,
      );
      final fitted = find.descendant(
        of: save,
        matching: find.byWidgetPredicate(
          (w) => w is FittedBox && w.fit == BoxFit.scaleDown,
        ),
      );
      final text = find.descendant(of: save, matching: find.text(l.commonSave));
      expect(
        tester.getSize(fitted).width / tester.getSize(text).width,
        closeTo(1, 0.001),
      );
    });
  }

  testWidgets('création : choisir puis Enregistrer referme et retient', (
    tester,
  ) async {
    final (cubit, results) = await pump(tester);
    await tester.tap(find.text('Fanta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(fr.commonSave));
    await tester.pumpAndSettle();

    expect(results, [true]);
    expect(cubit.state.selectedId, 'u2');
    verifyNever(() => repo.assignCarrier(any(), any()));
  });

  testWidgets('équipe illisible (réseau) : message et « Réessayer » collé '
      'en bas, puis la liste', (tester) async {
    var calls = 0;
    when(() => repo.listCarrierCandidates()).thenAnswer((_) async {
      if (calls++ == 0) throw const NetworkException('x');
      return const [_moussa];
    });
    await pump(tester, announcementId: 'ann-1');

    expect(find.text(fr.tripCarrierLoadFailed), findsOneWidget);
    expect(find.text(fr.tripCarrierEmptyTeam), findsNothing);
    final retry = find.widgetWithText(DonyButton, fr.commonRetry);
    expect(retry, findsOneWidget);
    expect(find.widgetWithText(DonyButton, fr.commonSave), findsNothing);
    expect(
      find.ancestor(of: retry, matching: find.byType(SingleChildScrollView)),
      findsNothing,
    );

    await tester.tap(retry);
    await tester.pumpAndSettle();

    expect(find.text('Moussa'), findsOneWidget);
    expect(find.text(fr.tripCarrierLoadFailed), findsNothing);
    expect(find.widgetWithText(DonyButton, fr.commonSave), findsOneWidget);
  });

  testWidgets('assign_after_depart_error_is_shown', (tester) async {
    when(
      () => repo.assignCarrier('ann-1', 'u1'),
    ).thenThrow(const ConflictException('x', code: 'trip-already-started'));
    final (_, results) = await pump(tester, announcementId: 'ann-1');

    await tester.tap(find.text('Moussa'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(fr.commonSave));
    await tester.pumpAndSettle();

    // La feuille reste ouverte et dit pourquoi, en mots simples.
    expect(results, isEmpty);
    final message = ErrorCatalog.lookup(
      const ConflictException('x', code: 'trip-already-started'),
      l10n: fr,
    ).message;
    expect(message, fr.errorTripAlreadyStartedMessage);
    expect(find.text(message), findsOneWidget);
    expect(find.text(fr.tripCarrierTitle), findsOneWidget);
  });

  group('TripCarrierField (étape « Lieux et capacité »)', () {
    Future<CarrierPickerCubit> pumpField(
      WidgetTester tester, {
      List<CarrierCandidateModel> candidates = const [_moussa, _fanta],
    }) async {
      when(
        () => repo.listCarrierCandidates(),
      ).thenAnswer((_) async => candidates);
      final cubit = CarrierPickerCubit(repo, analytics);
      addTearDown(cubit.close);
      await cubit.load(isCompany: true);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          locale: AppL10n.fr,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: BlocProvider<CarrierPickerCubit>.value(
              value: cubit,
              child: const TripCarrierField(),
            ),
          ),
        ),
      );
      await tester.pump();
      return cubit;
    }

    testWidgets('aucun voyageur accepté : champ absent', (tester) async {
      await pumpField(tester, candidates: const []);
      expect(find.textContaining(fr.tripCarrierTitle), findsNothing);
      expect(find.byKey(const Key('trip-carrier-field')), findsNothing);
    });

    testWidgets('facultatif, puis le voyageur choisi s’affiche', (
      tester,
    ) async {
      final cubit = await pumpField(tester);
      // Titre et « (facultatif) » sur la même ligne.
      expect(
        find.text('${fr.tripCarrierTitle} ${fr.tripPublishOptionalSuffix}'),
        findsOneWidget,
      );
      expect(find.text(fr.tripCarrierHelp), findsOneWidget);
      expect(find.text(fr.tripCarrierChoose), findsOneWidget);

      await tester.tap(find.text(fr.tripCarrierChoose));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Moussa'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(fr.commonSave));
      await tester.pumpAndSettle();

      expect(cubit.state.selectedId, 'u1');
      expect(find.text('Moussa'), findsOneWidget);
      expect(find.text('M'), findsOneWidget);
      expect(find.text(fr.tripCarrierChoose), findsNothing);
    });
  });
}
