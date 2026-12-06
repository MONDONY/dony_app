import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/di/envois_refresh_notifier.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/features/external_parcels/bloc/external_parcel_claim_cubit.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel.dart';
import 'package:dony/features/external_parcels/data/models/my_external_parcel.dart';
import 'package:dony/features/external_parcels/data/repositories/external_parcel_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/mock_analytics_backend.dart';

class _MockRepository extends Mock implements ExternalParcelRepository {}

MyExternalParcel _parcel([String id = 'm1']) => MyExternalParcel(
  id: id,
  trackingNumber: 'DON-77B1MN3P',
  role: ExternalParcelRole.recipient,
  status: ExternalParcelStatus.withTraveler,
  departureCity: 'Paris',
  arrivalCity: 'Dakar',
  departureAt: DateTime.utc(2026, 12, 20),
  weightKg: 12,
  contentCategory: 'VETEMENTS',
  photoUrl: null,
  counterpartFirstName: 'Khady',
  travelerFirstName: 'Ibrahima',
  trackingUrl: 'https://yadony.com/t/$id',
  steps: const [],
);

void main() {
  late _MockRepository repository;
  late MockAnalyticsBackend backend;
  late EnvoisRefreshNotifier refresh;
  late int refreshes;

  setUp(() {
    repository = _MockRepository();
    backend = MockAnalyticsBackend();
    refresh = EnvoisRefreshNotifier();
    refreshes = 0;
    refresh.addListener(() => refreshes++);
  });

  tearDown(() => refresh.dispose());

  ExternalParcelClaimCubit build() {
    final analytics = makeEnabledAnalytics(backend)..onConfigured();
    return ExternalParcelClaimCubit(repository, analytics, refresh);
  }

  const forbidden = ForbiddenException('refus', 'external-parcel-not-yours');

  test('état de départ : idle, rien à proposer', () {
    final c = build();
    expect(c.state.status, ExternalParcelClaimStatus.idle);
    expect(c.state.number, isNull);
    expect(c.state.parcel, isNull);
    c.close();
  });

  group('clear / reset', () {
    for (final status in [
      ExternalParcelClaimStatus.notYours,
      ExternalParcelClaimStatus.tooMany,
      ExternalParcelClaimStatus.unavailable,
      ExternalParcelClaimStatus.failure,
    ]) {
      blocTest<ExternalParcelClaimCubit, ExternalParcelClaimState>(
        'clear efface ${status.name} (saisie modifiée)',
        build: build,
        seed: () => ExternalParcelClaimState(status: status, number: 'DON-1'),
        act: (c) => c.clear(),
        expect: () => [const ExternalParcelClaimState()],
      );
    }

    blocTest<ExternalParcelClaimCubit, ExternalParcelClaimState>(
      'clear sur un état déjà vide n\'émet rien',
      build: build,
      act: (c) => c.clear(),
      expect: () => <ExternalParcelClaimState>[],
    );

    blocTest<ExternalParcelClaimCubit, ExternalParcelClaimState>(
      'clear ne touche pas un rattachement réussi (le colis reste affiché)',
      build: build,
      seed: () => ExternalParcelClaimState(
        status: ExternalParcelClaimStatus.claimed,
        parcel: _parcel(),
      ),
      act: (c) => c.clear(),
      expect: () => <ExternalParcelClaimState>[],
    );

    blocTest<ExternalParcelClaimCubit, ExternalParcelClaimState>(
      'reset efface aussi un colis rattaché (nouvelle recherche, autre mode)',
      build: build,
      seed: () => ExternalParcelClaimState(
        status: ExternalParcelClaimStatus.claimed,
        parcel: _parcel(),
      ),
      act: (c) => c.reset(),
      expect: () => [const ExternalParcelClaimState()],
    );

    blocTest<ExternalParcelClaimCubit, ExternalParcelClaimState>(
      'reset efface un refus',
      build: build,
      seed: () => const ExternalParcelClaimState(
        status: ExternalParcelClaimStatus.notYours,
        number: 'DON-1',
      ),
      act: (c) => c.reset(),
      expect: () => [const ExternalParcelClaimState()],
    );

    blocTest<ExternalParcelClaimCubit, ExternalParcelClaimState>(
      'reset n\'interrompt pas un rattachement en cours et ignore un état vide',
      build: build,
      seed: () => const ExternalParcelClaimState(
        status: ExternalParcelClaimStatus.claiming,
        number: 'DON-1',
      ),
      act: (c) => c.reset(),
      expect: () => <ExternalParcelClaimState>[],
    );

    blocTest<ExternalParcelClaimCubit, ExternalParcelClaimState>(
      'reset sur un état vide n\'émet rien',
      build: build,
      act: (c) => c.reset(),
      expect: () => <ExternalParcelClaimState>[],
    );
  });

  group('claimNumber', () {
    blocTest<ExternalParcelClaimCubit, ExternalParcelClaimState>(
      'succès : claimed, Mes colis relu, mesure via=number sans numéro',
      build: () {
        when(
          () => repository.claimByNumber('DON-77B1MN3P'),
        ).thenAnswer((_) async => _parcel());
        return build();
      },
      act: (c) => c.claimNumber('DON-77B1MN3P'),
      expect: () => [
        const ExternalParcelClaimState(
          status: ExternalParcelClaimStatus.claiming,
          number: 'DON-77B1MN3P',
        ),
        ExternalParcelClaimState(
          status: ExternalParcelClaimStatus.claimed,
          number: 'DON-77B1MN3P',
          parcel: _parcel(),
        ),
      ],
      verify: (_) {
        expect(refreshes, 1);
        verify(
          () => backend.capture(AnalyticsEvents.externalParcelClaimed, {
            'via': 'number',
          }),
        ).called(1);
        verifyNever(
          () =>
              backend.capture(AnalyticsEvents.externalParcelClaimFailed, any()),
        );
      },
    );

    blocTest<ExternalParcelClaimCubit, ExternalParcelClaimState>(
      '403 external-parcel-not-yours : notYours, aucune relecture',
      build: () {
        when(() => repository.claimByNumber(any())).thenThrow(forbidden);
        return build();
      },
      act: (c) => c.claimNumber('DON-77B1MN3P'),
      expect: () => [
        const ExternalParcelClaimState(
          status: ExternalParcelClaimStatus.claiming,
          number: 'DON-77B1MN3P',
        ),
        const ExternalParcelClaimState(
          status: ExternalParcelClaimStatus.notYours,
          number: 'DON-77B1MN3P',
        ),
      ],
      verify: (_) {
        expect(refreshes, 0);
        verify(
          () => backend.capture(AnalyticsEvents.externalParcelClaimFailed, {
            'error_code': 'external-parcel-not-yours',
            'via': 'number',
          }),
        ).called(1);
        verifyNever(
          () => backend.capture(AnalyticsEvents.externalParcelClaimed, any()),
        );
      },
    );

    blocTest<ExternalParcelClaimCubit, ExternalParcelClaimState>(
      '429 : tooMany',
      build: () {
        when(
          () => repository.claimByNumber(any()),
        ).thenThrow(const RateLimitException());
        return build();
      },
      act: (c) => c.claimNumber('DON-77B1MN3P'),
      expect: () => [
        const ExternalParcelClaimState(
          status: ExternalParcelClaimStatus.claiming,
          number: 'DON-77B1MN3P',
        ),
        const ExternalParcelClaimState(
          status: ExternalParcelClaimStatus.tooMany,
          number: 'DON-77B1MN3P',
        ),
      ],
      verify: (_) => verify(
        () => backend.capture(AnalyticsEvents.externalParcelClaimFailed, {
          'error_code': 'RATE_LIMITED',
          'via': 'number',
        }),
      ).called(1),
    );

    blocTest<ExternalParcelClaimCubit, ExternalParcelClaimState>(
      '404 feature-disabled : unavailable',
      build: () {
        when(
          () => repository.claimByNumber(any()),
        ).thenThrow(const NotFoundException(apiCode: 'feature-disabled'));
        return build();
      },
      act: (c) => c.claimNumber('DON-77B1MN3P'),
      expect: () => [
        const ExternalParcelClaimState(
          status: ExternalParcelClaimStatus.claiming,
          number: 'DON-77B1MN3P',
        ),
        const ExternalParcelClaimState(
          status: ExternalParcelClaimStatus.unavailable,
          number: 'DON-77B1MN3P',
        ),
      ],
      verify: (_) => verify(
        () => backend.capture(AnalyticsEvents.externalParcelClaimFailed, {
          'error_code': 'feature-disabled',
          'via': 'number',
        }),
      ).called(1),
    );

    blocTest<ExternalParcelClaimCubit, ExternalParcelClaimState>(
      '405 (back sans la route) : unavailable, comme un 404',
      build: () {
        when(
          () => repository.claimByNumber(any()),
        ).thenThrow(const NetworkException('Method Not Allowed', code: '405'));
        return build();
      },
      act: (c) => c.claimNumber('DON-77B1MN3P'),
      expect: () => [
        const ExternalParcelClaimState(
          status: ExternalParcelClaimStatus.claiming,
          number: 'DON-77B1MN3P',
        ),
        const ExternalParcelClaimState(
          status: ExternalParcelClaimStatus.unavailable,
          number: 'DON-77B1MN3P',
        ),
      ],
    );

    blocTest<ExternalParcelClaimCubit, ExternalParcelClaimState>(
      'autre erreur (hors ligne, 5xx, autre 403) : failure avec l\'erreur',
      build: () {
        when(
          () => repository.claimByNumber(any()),
        ).thenThrow(const OfflineException());
        return build();
      },
      act: (c) => c.claimNumber('DON-77B1MN3P'),
      expect: () => [
        const ExternalParcelClaimState(
          status: ExternalParcelClaimStatus.claiming,
          number: 'DON-77B1MN3P',
        ),
        const ExternalParcelClaimState(
          status: ExternalParcelClaimStatus.failure,
          number: 'DON-77B1MN3P',
          error: OfflineException(),
        ),
      ],
      verify: (_) => verify(
        () => backend.capture(AnalyticsEvents.externalParcelClaimFailed, {
          'error_code': 'OFFLINE',
          'via': 'number',
        }),
      ).called(1),
    );

    blocTest<ExternalParcelClaimCubit, ExternalParcelClaimState>(
      'un autre 403 que le refus de rattachement reste une panne, pas notYours',
      build: () {
        when(() => repository.claimByNumber(any())).thenThrow(
          const ForbiddenException('interdit', 'contact-kyc-required'),
        );
        return build();
      },
      act: (c) => c.claimNumber('DON-77B1MN3P'),
      verify: (c) => expect(c.state.status, ExternalParcelClaimStatus.failure),
    );

    test(
      'une demande pendant un rattachement n\'en lance pas un second',
      () async {
        final c = build();
        when(() => repository.claimByNumber(any())).thenAnswer((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          return _parcel();
        });
        final first = c.claimNumber('DON-77B1MN3P');
        await c.claimNumber('DON-77B1MN3P');
        await first;
        verify(() => repository.claimByNumber(any())).called(1);
        await c.close();
      },
    );

    test('numéro vide : rien n\'est envoyé', () async {
      final c = build();
      await c.claimNumber('   ');
      verifyNever(() => repository.claimByNumber(any()));
      expect(c.state.status, ExternalParcelClaimStatus.idle);
      await c.close();
    });

    test('cubit fermé pendant l\'appel : aucune émission après coup', () async {
      final c = build();
      when(() => repository.claimByNumber(any())).thenAnswer((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        return _parcel();
      });
      final pending = c.claimNumber('DON-77B1MN3P');
      await c.close();
      await pending;
      // Le colis est bien rattaché côté serveur : Mes colis est relu quand même.
      expect(refreshes, 1);
    });
  });

  group('claimToken', () {
    blocTest<ExternalParcelClaimCubit, ExternalParcelClaimState>(
      'succès : claimed, mesure via=link',
      build: () {
        when(
          () => repository.claimByToken('tok-1'),
        ).thenAnswer((_) async => _parcel());
        return build();
      },
      act: (c) => c.claimToken('tok-1'),
      expect: () => [
        const ExternalParcelClaimState(
          status: ExternalParcelClaimStatus.claiming,
          via: ExternalParcelClaimVia.link,
        ),
        ExternalParcelClaimState(
          status: ExternalParcelClaimStatus.claimed,
          via: ExternalParcelClaimVia.link,
          parcel: _parcel(),
        ),
      ],
      verify: (_) {
        expect(refreshes, 1);
        verify(
          () => backend.capture(AnalyticsEvents.externalParcelClaimed, {
            'via': 'link',
          }),
        ).called(1);
      },
    );

    blocTest<ExternalParcelClaimCubit, ExternalParcelClaimState>(
      '403 : notYours, mesure d\'échec via=link',
      build: () {
        when(() => repository.claimByToken(any())).thenThrow(forbidden);
        return build();
      },
      act: (c) => c.claimToken('tok-1'),
      verify: (c) {
        expect(c.state.status, ExternalParcelClaimStatus.notYours);
        verify(
          () => backend.capture(AnalyticsEvents.externalParcelClaimFailed, {
            'error_code': 'external-parcel-not-yours',
            'via': 'link',
          }),
        ).called(1);
      },
    );

    test('jeton vide : rien n\'est envoyé', () async {
      final c = build();
      await c.claimToken('');
      verifyNever(() => repository.claimByToken(any()));
      await c.close();
    });
  });

  test(
    'retry : un second essai après tooMany repart et peut réussir',
    () async {
      final c = build();
      var calls = 0;
      when(() => repository.claimByNumber(any())).thenAnswer((_) async {
        calls++;
        if (calls == 1) throw const RateLimitException();
        return _parcel();
      });
      await c.claimNumber('DON-77B1MN3P');
      expect(c.state.status, ExternalParcelClaimStatus.tooMany);
      await c.claimNumber('DON-77B1MN3P');
      expect(c.state.status, ExternalParcelClaimStatus.claimed);
      await c.close();
    },
  );
}
