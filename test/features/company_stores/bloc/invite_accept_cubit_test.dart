import 'dart:async';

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
      // Fonction absente : même écran, texte neutre (relecture round 1, 4a).
      ('fonction absente', const StoresUnavailableException(status: 404)),
    ]) {
      blocTest<InviteAcceptCubit, InviteAcceptState>(
        name,
        setUp: () => when(() => repo.previewInvite(_token)).thenThrow(error),
        build: build,
        act: (c) => c.load(),
        expect: () => [
          const InviteAcceptState(),
          InviteAcceptState(
            status: InviteAcceptStatus.invalid,
            unavailable: error is StoresUnavailableException,
          ),
        ],
        // Fonction absente : jeton gardé (relecture round 2, 2c) ; lien
        // invalide : effacé.
        verify: (_) => expect(
          store.current,
          error is StoresUnavailableException ? _token : isNull,
        ),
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

  group('correctif round 1', () {
    const other = 'Bq9wX2yZ3aC4dE5fG6hI7jK8lM9nO0pQ1rS2tU3vW4x';

    test('two_links_in_a_row : « Accepter » accepte le lien affiché', () async {
      when(() => repo.previewInvite(_token)).thenAnswer((_) async => _preview);
      when(() => repo.acceptInvite(any())).thenAnswer((_) async {});
      final cubit = build();
      await cubit.load();
      // Un second lien arrive pendant que l'aperçu du premier est ouvert.
      await store.save(other);
      await cubit.accept();
      verify(() => repo.acceptInvite(_token)).called(1);
      verifyNever(() => repo.acceptInvite(other));
      // Le second lien reste à traiter.
      expect(store.current, other);
      await cubit.close();
    });

    test(
      'two_links_in_a_row : « Refuser » n’efface pas le second lien',
      () async {
        when(
          () => repo.previewInvite(_token),
        ).thenAnswer((_) async => _preview);
        final cubit = build();
        await cubit.load();
        await store.save(other);
        await cubit.refuse();
        expect(store.current, other);
        await cubit.close();
      },
    );

    blocTest<InviteAcceptCubit, InviteAcceptState>(
      '404 sans code (fonction absente) : écran neutre « indisponible »',
      setUp: () => when(
        () => repo.previewInvite(_token),
      ).thenThrow(const StoresUnavailableException(status: 404)),
      build: build,
      act: (c) => c.load(),
      skip: 1,
      expect: () => [
        const InviteAcceptState(
          status: InviteAcceptStatus.invalid,
          unavailable: true,
        ),
      ],
    );

    test('« Vérifier mon identité » : mesuré, sans jeton', () async {
      when(() => repo.previewInvite(_token)).thenAnswer((_) async => _preview);
      final cubit = build();
      await cubit.load();
      cubit.verifyIdentityTapped();
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.companyInviteVerifyTapped,
          properties: {'role': 'storekeeper'},
        ),
      ).called(1);
      expect(store.current, _token);
      await cubit.close();
    });
  });

  // Contrat back (correctif j) : `POST /company/invite-links/by-token/{jeton}
  // /refuse`, 204 idempotent. Ancien back (404 sans code), drapeau éteint
  // (404 `store-not-found`), lien déjà invalide (410) ou panne : le refus
  // reste local, comme avant.
  group('refus envoyé au back', () {
    setUp(
      () => when(
        () => repo.previewInvite(_token),
      ).thenAnswer((_) async => _preview),
    );

    test('refuse_posts_the_token_then_forgets_it', () async {
      when(() => repo.refuseInvite(_token)).thenAnswer((_) async {});
      final cubit = build();
      await cubit.load();
      await cubit.refuse();

      verify(() => repo.refuseInvite(_token)).called(1);
      expect(cubit.state.status, InviteAcceptStatus.refused);
      expect(store.current, isNull);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.companyInviteRefused,
          properties: {'role': 'storekeeper', 'outcome': 'sent'},
        ),
      ).called(1);
      await cubit.close();
    });

    for (final (name, error, outcome) in <(String, Object, String)>[
      (
        'ancien back (404 sans code)',
        const StoresUnavailableException(status: 404),
        'unavailable',
      ),
      (
        'lien déjà invalide (410)',
        _http(410, const NetworkException('x', code: 'invite-link-invalid')),
        'invalid',
      ),
      ('sans réseau', _http(0, const OfflineException()), 'error'),
      (
        'panne du back',
        _http(503, const ServiceUnavailableException('down')),
        'error',
      ),
    ]) {
      test('refuse_is_local_when_back_cannot : $name', () async {
        when(() => repo.refuseInvite(_token)).thenThrow(error);
        final cubit = build();
        await cubit.load();
        await cubit.refuse();

        expect(cubit.state.status, InviteAcceptStatus.refused);
        expect(cubit.state.error, isNull);
        expect(store.current, isNull);
        verify(
          () => analytics.logEvent(
            AnalyticsEvents.companyInviteRefused,
            properties: {'role': 'storekeeper', 'outcome': outcome},
          ),
        ).called(1);
        await cubit.close();
      });
    }

    test('sans aperçu lu : refus local, rien envoyé', () async {
      final cubit = build();
      await cubit.refuse();
      expect(cubit.state.status, InviteAcceptStatus.refused);
      verifyNever(() => repo.refuseInvite(any()));
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.companyInviteRefused,
          properties: {'role': 'traveler', 'outcome': 'local'},
        ),
      ).called(1);
      await cubit.close();
    });

    test('second toucher sur « Refuser » : un seul envoi', () async {
      final gate = Completer<void>();
      when(() => repo.refuseInvite(_token)).thenAnswer((_) => gate.future);
      final cubit = build();
      await cubit.load();
      final first = cubit.refuse();
      await cubit.refuse();
      gate.complete();
      await first;
      verify(() => repo.refuseInvite(_token)).called(1);
      await cubit.close();
    });

    test('refuse_sends_the_previewed_token_not_a_newer_one', () async {
      const other = 'Bq9wX2yZ3aC4dE5fG6hI7jK8lM9nO0pQ1rS2tU3vW4x';
      when(() => repo.refuseInvite(any())).thenAnswer((_) async {});
      final cubit = build();
      await cubit.load();
      await store.save(other);
      await cubit.refuse();
      verify(() => repo.refuseInvite(_token)).called(1);
      verifyNever(() => repo.refuseInvite(other));
      expect(store.current, other);
      await cubit.close();
    });

    test('token_never_appears_in_refuse_analytics_or_state', () async {
      final captured = <Object?>[];
      when(
        () => analytics.logEvent(any(), properties: any(named: 'properties')),
      ).thenAnswer((inv) async {
        captured
          ..add(inv.positionalArguments.first)
          ..add(inv.namedArguments[#properties]);
      });
      when(
        () => repo.refuseInvite(_token),
      ).thenThrow(_http(500, const ServerException('boom')));
      final cubit = build();
      await cubit.load();
      await cubit.refuse();
      expect(captured.toString(), isNot(contains(_token)));
      expect(cubit.state.toString(), isNot(contains(_token)));
      await cubit.close();
    });
  });
}
