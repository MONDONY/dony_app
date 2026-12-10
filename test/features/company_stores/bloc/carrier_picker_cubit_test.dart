import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/company_stores/bloc/carrier_picker_cubit.dart';
import 'package:dony/features/company_stores/data/models/carrier_candidate_model.dart';
import 'package:dony/features/company_stores/data/repositories/company_stores_repository.dart';
import 'package:dony/features/company_stores/data/stores_unavailable_exception.dart';
import 'package:dony/features/matching/data/models/trip_carrier.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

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
  late _MockRepository repo;
  late _MockAnalytics analytics;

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

  CarrierPickerCubit creation() => CarrierPickerCubit(repo, analytics);

  CarrierPickerCubit manage({TripCarrierModel? carrier}) => CarrierPickerCubit(
    repo,
    analytics,
    announcementId: 'ann-1',
    initialCarrier: carrier,
  );

  group('chargement', () {
    blocTest<CarrierPickerCubit, CarrierPickerState>(
      'pas une société : masqué, aucun appel',
      build: creation,
      act: (c) => c.load(isCompany: false),
      verify: (c) {
        expect(c.state.status, CarrierPickerStatus.hidden);
        verifyNever(() => repo.listCarrierCandidates());
      },
    );

    blocTest<CarrierPickerCubit, CarrierPickerState>(
      'société avec voyageurs acceptés : prêt',
      build: creation,
      act: (c) => c.load(isCompany: true),
      expect: () => [
        const CarrierPickerState(),
        const CarrierPickerState(
          status: CarrierPickerStatus.ready,
          candidates: [_moussa, _fanta],
        ),
      ],
    );

    for (final (name, error) in [
      ('fonction absente', const StoresUnavailableException(status: 404)),
      ('refus 403', const ForbiddenException('x', 'not-a-company')),
    ]) {
      blocTest<CarrierPickerCubit, CarrierPickerState>(
        '$name : masqué, sans erreur affichée',
        setUp: () => when(() => repo.listCarrierCandidates()).thenThrow(error),
        build: creation,
        act: (c) => c.load(isCompany: true),
        verify: (c) {
          expect(c.state.status, CarrierPickerStatus.hidden);
          expect(c.state.error, isNull);
        },
      );
    }

    blocTest<CarrierPickerCubit, CarrierPickerState>(
      'lecture ratée (réseau) : en échec, champ de création masqué',
      setUp: () => when(
        () => repo.listCarrierCandidates(),
      ).thenThrow(const NetworkException('x')),
      build: creation,
      act: (c) => c.load(isCompany: true),
      verify: (c) {
        expect(c.state.status, CarrierPickerStatus.failed);
        expect(c.state.visible, isFalse);
      },
    );

    blocTest<CarrierPickerCubit, CarrierPickerState>(
      '« Réessayer » relit l’équipe',
      setUp: () {
        var calls = 0;
        when(() => repo.listCarrierCandidates()).thenAnswer((_) async {
          if (calls++ == 0) throw const NetworkException('x');
          return const [_moussa];
        });
      },
      build: manage,
      act: (c) async {
        await c.load(isCompany: true);
        await c.retry();
      },
      verify: (c) {
        expect(c.state.status, CarrierPickerStatus.ready);
        expect(c.state.candidates, const [_moussa]);
      },
    );

    blocTest<CarrierPickerCubit, CarrierPickerState>(
      'aucun voyageur accepté : masqué',
      setUp: () =>
          when(() => repo.listCarrierCandidates()).thenAnswer((_) async => []),
      build: creation,
      act: (c) => c.load(isCompany: true),
      verify: (c) => expect(c.state.status, CarrierPickerStatus.hidden),
    );

    blocTest<CarrierPickerCubit, CarrierPickerState>(
      'voyageur actuel hors de la liste : gardé en tête et choisi',
      setUp: () =>
          when(() => repo.listCarrierCandidates()).thenAnswer((_) async => []),
      build: () => manage(
        carrier: const TripCarrierModel(id: 'u9', displayName: 'Awa S.'),
      ),
      act: (c) => c.load(isCompany: true),
      verify: (c) {
        expect(c.state.status, CarrierPickerStatus.ready);
        expect(c.state.candidates.single.name, 'Awa S.');
        expect(c.state.selectedId, 'u9');
      },
    );
  });

  group('création : le choix reste dans le formulaire', () {
    blocTest<CarrierPickerCubit, CarrierPickerState>(
      'Enregistrer retient le choix, sans appel au serveur',
      build: creation,
      act: (c) async {
        await c.load(isCompany: true);
        c
          ..openSheet()
          ..choose('u2');
        expect(c.state.selectedId, isNull, reason: 'pas encore enregistré');
        expect(await c.confirm(), isTrue);
      },
      verify: (c) {
        expect(c.state.selectedId, 'u2');
        expect(c.state.selected, _fanta);
        verifyNever(() => repo.assignCarrier(any(), any()));
      },
    );

    blocTest<CarrierPickerCubit, CarrierPickerState>(
      'feuille fermée sans enregistrer : le choix d’avant reste',
      build: creation,
      act: (c) async {
        await c.load(isCompany: true);
        c
          ..openSheet()
          ..choose('u1');
        expect(await c.confirm(), isTrue);
        c
          ..openSheet()
          ..choose(null);
      },
      verify: (c) => expect(c.state.selectedId, 'u1'),
    );
  });

  group('gérer mon trajet : enregistré sur le serveur', () {
    blocTest<CarrierPickerCubit, CarrierPickerState>(
      'nouveau voyageur : PUT puis tracé',
      setUp: () => when(
        () => repo.assignCarrier('ann-1', 'u2'),
      ).thenAnswer((_) async {}),
      build: manage,
      act: (c) async {
        await c.load(isCompany: true);
        c
          ..openSheet()
          ..choose('u2');
        expect(await c.confirm(), isTrue);
      },
      verify: (c) {
        expect(c.state.selectedId, 'u2');
        expect(c.state.saving, isFalse);
        verify(() => repo.assignCarrier('ann-1', 'u2')).called(1);
        verify(
          () => analytics.logEvent(
            AnalyticsEvents.tripCarrierSaved,
            properties: {'has_carrier': true},
          ),
        ).called(1);
      },
    );

    blocTest<CarrierPickerCubit, CarrierPickerState>(
      '« Aucun voyageur » retire le voyageur (carrierId nul)',
      setUp: () => when(
        () => repo.assignCarrier('ann-1', null),
      ).thenAnswer((_) async {}),
      build: () => manage(
        carrier: const TripCarrierModel(id: 'u1', displayName: 'Moussa D.'),
      ),
      act: (c) async {
        await c.load(isCompany: true);
        c
          ..openSheet()
          ..choose(null);
        expect(await c.confirm(), isTrue);
      },
      verify: (c) {
        expect(c.state.selectedId, isNull);
        verify(() => repo.assignCarrier('ann-1', null)).called(1);
      },
    );

    blocTest<CarrierPickerCubit, CarrierPickerState>(
      'même choix : rien n’est envoyé',
      build: () => manage(
        carrier: const TripCarrierModel(id: 'u1', displayName: 'Moussa D.'),
      ),
      act: (c) async {
        await c.load(isCompany: true);
        c.openSheet();
        expect(await c.confirm(), isTrue);
      },
      verify: (_) => verifyNever(() => repo.assignCarrier(any(), any())),
    );

    blocTest<CarrierPickerCubit, CarrierPickerState>(
      'trajet parti : refus gardé dans la feuille et tracé',
      setUp: () => when(
        () => repo.assignCarrier('ann-1', 'u2'),
      ).thenThrow(const ConflictException('x', code: 'trip-already-started')),
      build: manage,
      act: (c) async {
        await c.load(isCompany: true);
        c
          ..openSheet()
          ..choose('u2');
        expect(await c.confirm(), isFalse);
      },
      verify: (c) {
        expect(c.state.error?.code, 'trip-already-started');
        expect(c.state.selectedId, isNull);
        expect(c.state.pendingId, 'u2');
        expect(c.state.saving, isFalse);
        verify(
          () => analytics.logEvent(
            AnalyticsEvents.tripCarrierSaveFailed,
            properties: {'error_code': 'trip-already-started'},
          ),
        ).called(1);
      },
    );
  });
}
