import 'package:bloc_test/bloc_test.dart';
import 'package:dio/dio.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/company_stores/bloc/invite_accept_cubit.dart';
import 'package:dony/features/company_stores/data/models/invite_preview_model.dart';
import 'package:dony/features/company_stores/data/pending_invite_token_store.dart';
import 'package:dony/features/company_stores/data/repositories/company_stores_repository.dart';
import 'package:dony/features/company_stores/data/stores_unavailable_exception.dart';
import 'package:dony/features/company_stores/presentation/invite_routes.dart';
import 'package:dony/features/kyc/presentation/kyc_return_route.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockRepository extends Mock implements CompanyStoresRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

const _token = 'Zr7yJ3kQ0aB9cD8eF7gH6iJ5kL4mN3oP2qR1sT0uV9w';
const _preview = InvitePreviewModel(
  companyName: 'ETS KONE',
  role: 'STOREKEEPER',
  storeName: 'Abidjan, Cocody',
);

DioException _http(int status, AppException error) => DioException(
  requestOptions: RequestOptions(
    path: '/company/invite-links/by-token/$_token',
  ),
  response: Response(
    requestOptions: RequestOptions(
      path: '/company/invite-links/by-token/$_token',
    ),
    statusCode: status,
  ),
  error: error,
  message: 'GET /company/invite-links/by-token/$_token',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockRepository repo;
  late _MockAnalytics analytics;
  late PendingInviteTokenStore store;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    repo = _MockRepository();
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    store = PendingInviteTokenStore();
    await store.save(_token);
  });

  InviteAcceptCubit build() => InviteAcceptCubit(repo, store, analytics);

  blocTest<InviteAcceptCubit, InviteAcceptState>(
    'aperçu lu avec le jeton gardé',
    setUp: () => when(
      () => repo.previewInvite(_token),
    ).thenAnswer((_) async => _preview),
    build: build,
    act: (c) => c.load(),
    expect: () => [
      const InviteAcceptState(),
      const InviteAcceptState(
        status: InviteAcceptStatus.preview,
        preview: _preview,
      ),
    ],
    verify: (_) => verify(
      () => analytics.logEvent(
        AnalyticsEvents.companyInvitePreviewViewed,
        properties: {'role': 'storekeeper'},
      ),
    ).called(1),
  );

  group('invalid_link_shows_generic_screen_for_all_410', () {
    for (final (name, error) in [
      (
        '410 invite-link-invalid',
        _http(410, const NetworkException('x', code: 'invite-link-invalid')),
      ),
      ('410 sans code', _http(410, const NetworkException('x', code: '410'))),
      ('fonction absente', const StoresUnavailableException(status: 404)),
    ]) {
      blocTest<InviteAcceptCubit, InviteAcceptState>(
        name,
        setUp: () => when(() => repo.previewInvite(_token)).thenThrow(error),
        build: build,
        act: (c) => c.load(),
        expect: () => [
          const InviteAcceptState(),
          const InviteAcceptState(status: InviteAcceptStatus.invalid),
        ],
        verify: (_) => expect(store.current, isNull),
      );
    }

    blocTest<InviteAcceptCubit, InviteAcceptState>(
      'sans jeton gardé : même écran, aucun appel',
      setUp: () async => store.clear(),
      build: build,
      act: (c) => c.load(),
      expect: () => [
        const InviteAcceptState(),
        const InviteAcceptState(status: InviteAcceptStatus.invalid),
      ],
      verify: (_) => verifyNever(() => repo.previewInvite(any())),
    );

    blocTest<InviteAcceptCubit, InviteAcceptState>(
      '410 à l’acceptation : même écran',
      setUp: () {
        when(
          () => repo.previewInvite(_token),
        ).thenAnswer((_) async => _preview);
        when(() => repo.acceptInvite(_token)).thenThrow(
          _http(410, const NetworkException('x', code: 'invite-link-invalid')),
        );
      },
      build: build,
      act: (c) async {
        await c.load();
        await c.accept();
      },
      skip: 2,
      expect: () => [
        const InviteAcceptState(
          status: InviteAcceptStatus.preview,
          preview: _preview,
          accepting: true,
        ),
        const InviteAcceptState(
          status: InviteAcceptStatus.invalid,
          preview: _preview,
        ),
      ],
    );
  });

  blocTest<InviteAcceptCubit, InviteAcceptState>(
    'panne réseau à l’aperçu : erreur avec « Réessayer », jeton gardé',
    setUp: () => when(
      () => repo.previewInvite(_token),
    ).thenThrow(_http(503, const ServiceUnavailableException('down'))),
    build: build,
    act: (c) => c.load(),
    skip: 1,
    expect: () => [
      isA<InviteAcceptState>()
          .having((s) => s.status, 'status', InviteAcceptStatus.failure)
          .having((s) => s.error, 'error', isA<ServiceUnavailableException>()),
    ],
    verify: (_) => expect(store.current, _token),
  );

  blocTest<InviteAcceptCubit, InviteAcceptState>(
    'accept_shows_waiting_screen : accepté, jeton effacé',
    setUp: () {
      when(() => repo.previewInvite(_token)).thenAnswer((_) async => _preview);
      when(() => repo.acceptInvite(_token)).thenAnswer((_) async {});
    },
    build: build,
    act: (c) async {
      await c.load();
      await c.accept();
    },
    skip: 3,
    expect: () => [
      const InviteAcceptState(
        status: InviteAcceptStatus.accepted,
        preview: _preview,
      ),
    ],
    verify: (_) {
      expect(store.current, isNull);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.companyInviteAccepted,
          properties: {'role': 'storekeeper'},
        ),
      ).called(1);
    },
  );

  blocTest<InviteAcceptCubit, InviteAcceptState>(
    'kyc_required_routes_to_kyc_and_returns_to_invite',
    setUp: () {
      when(() => repo.previewInvite(_token)).thenAnswer((_) async => _preview);
      when(() => repo.acceptInvite(_token)).thenThrow(
        _http(422, const ValidationException('x', code: 'kyc-required')),
      );
    },
    build: build,
    act: (c) async {
      await c.load();
      await c.accept();
    },
    skip: 3,
    expect: () => [
      const InviteAcceptState(
        status: InviteAcceptStatus.preview,
        preview: _preview,
        kycRequestId: 1,
      ),
    ],
    verify: (_) {
      // Jeton gardé pour la reprise après la vérification.
      expect(store.current, _token);
      // La vérification revient sur l'aperçu, sans jeton dans l'URL.
      final location = kycVerifyLocation(returnTo: kInviteRoute);
      expect(location, '/kyc/verify?next=%2Finvite');
      expect(
        kycReturnRouteOrNull(Uri.parse(location).queryParameters['next']),
        kInviteRoute,
      );
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.companyInviteKycRequired,
          properties: {'role': 'storekeeper'},
        ),
      ).called(1);
    },
  );

  blocTest<InviteAcceptCubit, InviteAcceptState>(
    'déjà dans l’équipe (409) : message, jeton effacé',
    setUp: () {
      when(() => repo.previewInvite(_token)).thenAnswer((_) async => _preview);
      when(() => repo.acceptInvite(_token)).thenThrow(
        _http(409, const ConflictException('x', code: 'company-member-exists')),
      );
    },
    build: build,
    act: (c) async {
      await c.load();
      await c.accept();
    },
    skip: 3,
    expect: () => [
      isA<InviteAcceptState>()
          .having((s) => s.status, 'status', InviteAcceptStatus.closed)
          .having((s) => s.error?.code, 'code', 'company-member-exists'),
    ],
    verify: (_) => expect(store.current, isNull),
  );

  blocTest<InviteAcceptCubit, InviteAcceptState>(
    'refus : jeton effacé, écran fermé',
    setUp: () => when(
      () => repo.previewInvite(_token),
    ).thenAnswer((_) async => _preview),
    build: build,
    act: (c) async {
      await c.load();
      await c.refuse();
    },
    skip: 2,
    expect: () => [
      const InviteAcceptState(
        status: InviteAcceptStatus.refused,
        preview: _preview,
      ),
    ],
    verify: (_) {
      expect(store.current, isNull);
      verifyNever(() => repo.acceptInvite(any()));
    },
  );

  test('token_never_appears_in_analytics_events', () async {
    final captured = <Object?>[];
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((inv) async {
      captured
        ..add(inv.positionalArguments.first)
        ..add(inv.namedArguments[#properties]);
    });
    when(() => repo.previewInvite(_token)).thenAnswer((_) async => _preview);
    var acceptCalls = 0;
    when(() => repo.acceptInvite(_token)).thenAnswer((_) async {
      acceptCalls++;
      if (acceptCalls == 1) {
        throw _http(422, const ValidationException('x', code: 'kyc-required'));
      }
      if (acceptCalls == 2) {
        throw _http(503, const ServiceUnavailableException('down'));
      }
    });
    final cubit = build();
    await cubit.load();
    await cubit.accept();
    await cubit.accept();
    await cubit.accept();
    expect(captured, isNotEmpty);
    expect(captured.toString(), isNot(contains(_token)));
    expect(cubit.state.toString(), isNot(contains(_token)));
    await cubit.close();

    // Aperçu invalide puis lien absent : toujours sans jeton.
    await store.save(_token);
    when(() => repo.previewInvite(_token)).thenThrow(
      _http(410, const NetworkException('x', code: 'invite-link-invalid')),
    );
    final again = build();
    await again.load();
    await again.load();
    expect(captured.toString(), isNot(contains(_token)));
    await again.close();
  });
}
