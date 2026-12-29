import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/firebase_session_probe.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_event.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/auth/data/models/user_model.dart';
import 'package:dony/features/city/bloc/city_search_bloc.dart';
import 'package:dony/features/city/bloc/city_search_event.dart';
import 'package:dony/features/city/bloc/city_search_state.dart';
import 'package:dony/features/content_categories/data/content_category_model.dart';
import 'package:dony/features/content_categories/data/content_category_repository.dart';
import 'package:dony/features/corridor_alerts/bloc/corridor_alert_form_cubit.dart';
import 'package:dony/features/corridor_alerts/data/corridor_alert_repository.dart';
import 'package:dony/features/corridor_alerts/data/models/alert_direction.dart';
import 'package:dony/features/corridor_alerts/data/models/corridor_alert_model.dart';
import 'package:dony/features/home/domain/home_route.dart';
import 'package:dony/features/home/domain/search_mode.dart';
import 'package:dony/features/home/presentation/home_route_actions.dart';
import 'package:dony/features/video_modal/bloc/video_modal_bloc.dart';
import 'package:dony/features/video_modal/data/models/video_modal_campaign.dart';
import 'package:dony/features/video_modal/data/repositories/video_modal_repository.dart';
import 'package:dony/features/video_modal/presentation/video_modal_gate.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/mock_analytics_backend.dart';
import '../../../helpers/mock_recent_city_store.dart';
import '../../video_modal/presentation/video_modal_widget_harness.dart';
import '../../video_modal/video_modal_test_data.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

class _MockCitySearchBloc extends MockBloc<CitySearchEvent, CitySearchState>
    implements CitySearchBloc {}

class _MockAlertRepo extends Mock implements CorridorAlertRepository {}

class _MockModalRepo extends Mock implements VideoModalRepository {}

class _FakeCategories implements IContentCategoryRepository {
  @override
  Future<List<ContentCategory>> getCategories() async => fallbackCatalog;
}

class _Probe extends Fake implements FirebaseSessionProbe {
  _Probe(this.hasRealSession);

  @override
  final bool hasRealSession;
}

const _route = HomeRoute(
  departureCity: 'Paris',
  arrivalCity: 'Abidjan',
  source: HomeRouteSource.trip,
);

void main() {
  late _MockAuthBloc auth;
  late _MockAlertRepo alerts;
  late List<CorridorAlertDraft?> drafts;
  late List<bool> results;
  late List<String> visited;
  late _MockModalRepo modalRepo;
  late VideoModalBloc modalBloc;

  setUpAll(() {
    initializeDateFormatting('fr');
    registerCityFallbackValues();
    registerFallbackValue(
      const CorridorAlertDraft(departureCity: 'a', arrivalCity: 'b'),
    );
    registerFallbackValue(campaign());
    registerFallbackValue(VideoModalEventType.shown);
  });

  void signIn(bool realSession) {
    getIt.registerSingleton<FirebaseSessionProbe>(_Probe(realSession));
    when(() => auth.state).thenReturn(
      realSession
          ? const AuthAuthenticated(
              UserModel(
                id: 'u1',
                phoneNumber: '+33600000000',
                firstName: 'A',
                lastName: 'B',
                roles: ['ROLE_SENDER', 'ROLE_TRAVELER'],
                kycStatus: 'VERIFIED',
                status: 'ACTIVE',
              ),
            )
          : const AuthGuestSessionReady(),
    );
  }

  setUp(() {
    VideoModalPresenter.resetForTest();
    auth = _MockAuthBloc();
    alerts = _MockAlertRepo();
    drafts = [];
    results = [];
    visited = [];
    when(() => alerts.create(any())).thenAnswer(
      (_) async => CorridorAlertModel(
        id: 'a1',
        departureCity: 'Paris',
        arrivalCity: 'Abidjan',
        active: true,
        createdAt: DateTime(2026, 12, 29),
        direction: AlertDirection.senderWantsTrips,
      ),
    );
    final cityBloc = _MockCitySearchBloc();
    when(() => cityBloc.state).thenReturn(const CitySearchInitial());
    getIt.registerFactory<CitySearchBloc>(() => cityBloc);
    getIt.registerFactory<IContentCategoryRepository>(_FakeCategories.new);
    final analytics = makeEnabledAnalytics(MockAnalyticsBackend());
    getIt.registerFactoryParam<
      CorridorAlertFormCubit,
      ({
        CorridorAlertModel? editing,
        AlertDirection direction,
        CorridorAlertDraft? prefill,
      }),
      void
    >((params, _) {
      drafts.add(params.prefill);
      return CorridorAlertFormCubit(
        alerts,
        analytics,
        initialDirection: params.direction,
        prefill: params.prefill,
      );
    });
    registerFakeRecentCityStore();
  });

  // Le BLoC des modals vit hors de la zone simulée de `testWidgets`, sinon
  // son chargement sous `runAsync` n'aboutit jamais.
  setUp(() {
    modalRepo = _MockModalRepo();
    when(() => modalRepo.syncGuestEvents()).thenAnswer((_) async => 0);
    when(
      () => modalRepo.record(
        any(),
        any(),
        realSession: any(named: 'realSession'),
      ),
    ).thenAnswer((_) async {});
    modalBloc = VideoModalBloc(
      modalRepo,
      makeEnabledAnalytics(MockAnalyticsBackend()),
      hasRealSession: () => true,
    );
    getIt.registerSingleton<VideoModalBloc>(modalBloc);
  });

  tearDown(() async {
    await getIt.reset();
    await modalBloc.close();
  });

  Future<void> pump(WidgetTester tester, SearchMode mode) async {
    Widget page(String name) {
      visited.add(name);
      return Scaffold(body: Text(name));
    }

    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            body: Column(
              children: [
                TextButton(
                  onPressed: () async => results.add(
                    await createRouteAlert(context, _route, mode),
                  ),
                  child: const Text('alerte'),
                ),
                TextButton(
                  onPressed: () => publishFromRoute(context, mode),
                  child: const Text('publier'),
                ),
              ],
            ),
          ),
        ),
        for (final path in [
          '/parcels/send-intro',
          '/trips/publish-intro',
          '/auth/method',
        ])
          GoRoute(path: path, builder: (_, _) => page(path)),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      BlocProvider<AuthBloc>.value(
        value: auth,
        child: MaterialApp.router(
          theme: testTheme,
          locale: AppL10n.fr,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
  }

  for (final mode in SearchMode.values) {
    testWidgets('visiteur, ${mode.name} : alerte, connexion demandée', (
      tester,
    ) async {
      signIn(false);
      await pump(tester, mode);
      await tester.tap(find.text('alerte'));
      await tester.pumpAndSettle();
      expect(find.text(AppL10n.current.authRequiredTitle), findsOneWidget);
      expect(results, [false]);
      expect(drafts, isEmpty);
      expect(visited, isEmpty);
    });

    testWidgets('visiteur, ${mode.name} : publier, connexion demandée', (
      tester,
    ) async {
      signIn(false);
      await pump(tester, mode);
      await tester.tap(find.text('publier'));
      await tester.pumpAndSettle();
      expect(find.text(AppL10n.current.authRequiredTitle), findsOneWidget);
      expect(visited, isEmpty);
    });

    final direction = mode.isTrips
        ? AlertDirection.senderWantsTrips
        : AlertDirection.travelerWantsPackages;

    testWidgets('${mode.name} : brouillon prérempli, sans dates, enregistré', (
      tester,
    ) async {
      signIn(true);
      await pump(tester, mode);
      await tester.tap(find.text('alerte'));
      await tester.pumpAndSettle();
      final draft = drafts.single!;
      expect(draft.departureCity, 'Paris');
      expect(draft.arrivalCity, 'Abidjan');
      expect(draft.direction, direction);
      expect(draft.dateFrom, isNull);
      expect(draft.dateTo, isNull);
      expect(results, isEmpty);

      await tester.tap(find.byKey(const Key('corridor-alert-submit')));
      await tester.pumpAndSettle();
      expect(results, [true]);
      final sent =
          verify(() => alerts.create(captureAny())).captured.single
              as CorridorAlertDraft;
      expect(sent.direction, direction);
    });

    testWidgets('${mode.name} : feuille fermée sans enregistrer → false', (
      tester,
    ) async {
      signIn(true);
      await pump(tester, mode);
      await tester.tap(find.text('alerte'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(AppL10n.current.commonClose));
      await tester.pumpAndSettle();
      expect(results, [false]);
      verifyNever(() => alerts.create(any()));
    });

    final path = mode.isTrips ? '/parcels/send-intro' : '/trips/publish-intro';

    testWidgets('${mode.name} : publier ouvre $path après le modal vidéo', (
      tester,
    ) async {
      signIn(true);
      when(
        () => modalRepo.loadEligible(
          lang: any(named: 'lang'),
          realSession: any(named: 'realSession'),
        ),
      ).thenAnswer(
        (_) async => [
          campaign(
            triggers: {
              mode.isTrips
                  ? VideoModalTrigger.sendParcel
                  : VideoModalTrigger.publishTrip,
            },
          ),
        ],
      );
      usePhone360(tester);
      await pump(tester, mode);
      await tester.runAsync(() async {
        modalBloc.add(
          const VideoModalLoadRequested(lang: 'fr', realSession: true),
        );
        await modalBloc.stream.firstWhere(
          (s) => s.status == VideoModalStatus.ready,
        );
      });
      await tester.tap(find.text('publier'));
      await settleTransitions(tester);
      expect(find.byKey(const Key('video-modal-primary')), findsOneWidget);
      expect(visited, isEmpty);
      await tester.tap(find.byKey(const Key('video-modal-secondary')));
      await settleTransitions(tester);
      expect(find.text(path), findsOneWidget);
    });
  }
}
