import 'package:bloc_test/bloc_test.dart';
import 'package:dio/dio.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/features/matching/bloc/trip_capacity_cubit.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/repositories/announcement_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/mock_analytics_backend.dart';

class _MockAnnouncementRepository extends Mock
    implements AnnouncementRepository {}

AnnouncementModel _trip({
  double available = 0,
  double total = 10,
  String? capacityUnit = 'KG_EXACT',
}) => AnnouncementModel(
  id: 'ann-1',
  travelerId: 'trav-1',
  departureCity: 'Paris',
  arrivalCity: 'Dakar',
  departureDate: DateTime(2026, 12, 20),
  availableKg: available,
  totalKg: total,
  capacityUnit: capacityUnit,
  status: available > 0 ? 'ACTIVE' : 'FULL',
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

void main() {
  late _MockAnnouncementRepository repository;
  late MockAnalyticsBackend backend;

  setUp(() {
    repository = _MockAnnouncementRepository();
    backend = MockAnalyticsBackend();
  });

  TripCapacityCubit build() => TripCapacityCubit(
    repository,
    makeEnabledAnalytics(backend)..onConfigured(),
  );

  group('check', () {
    blocTest<TripCapacityCubit, TripCapacityState>(
      'demande de 5 kg avec 0 kg restant sur 10 → insufficient, total minimal 15',
      build: () {
        when(
          () => repository.getAnnouncementDetail('ann-1'),
        ).thenAnswer((_) async => _trip());
        return build();
      },
      act: (c) => c.check(announcementId: 'ann-1', requestedKg: 5),
      expect: () => [
        const TripCapacityState(status: TripCapacityStatus.checking),
        const TripCapacityState(
          status: TripCapacityStatus.insufficient,
          totalKg: 10,
          requestedKg: 5,
        ),
      ],
      verify: (c) {
        expect(c.state.shortfallKg, 5);
        expect(c.state.minimumTotalKg, 15);
        verify(
          () =>
              backend.capture(AnalyticsEvents.tripCapacityIncreaseShown, any()),
        ).called(1);
      },
    );

    blocTest<TripCapacityCubit, TripCapacityState>(
      'les kilos restants suffisent → enough, rien affiché',
      build: () {
        when(
          () => repository.getAnnouncementDetail('ann-1'),
        ).thenAnswer((_) async => _trip(available: 5));
        return build();
      },
      act: (c) => c.check(announcementId: 'ann-1', requestedKg: 5),
      expect: () => [
        const TripCapacityState(status: TripCapacityStatus.checking),
        const TripCapacityState(status: TripCapacityStatus.enough),
      ],
    );

    blocTest<TripCapacityCubit, TripCapacityState>(
      'kilo libre → enough (aucune capacité fixe)',
      build: () {
        when(
          () => repository.getAnnouncementDetail('ann-1'),
        ).thenAnswer((_) async => _trip(total: 1, capacityUnit: 'KG_FREE'));
        return build();
      },
      act: (c) => c.check(announcementId: 'ann-1', requestedKg: 30),
      expect: () => [
        const TripCapacityState(status: TripCapacityStatus.checking),
        const TripCapacityState(status: TripCapacityStatus.enough),
      ],
    );

    blocTest<TripCapacityCubit, TripCapacityState>(
      'trajet sans capacité totale (au volume) → enough',
      build: () {
        when(
          () => repository.getAnnouncementDetail('ann-1'),
        ).thenAnswer((_) async => _trip(total: 0));
        return build();
      },
      act: (c) => c.check(announcementId: 'ann-1', requestedKg: 5),
      expect: () => [
        const TripCapacityState(status: TripCapacityStatus.checking),
        const TripCapacityState(status: TripCapacityStatus.enough),
      ],
    );

    blocTest<TripCapacityCubit, TripCapacityState>(
      'lecture du trajet en échec → enough : le serveur reste juge',
      build: () {
        when(
          () => repository.getAnnouncementDetail('ann-1'),
        ).thenThrow(const OfflineException());
        return build();
      },
      act: (c) => c.check(announcementId: 'ann-1', requestedKg: 5),
      expect: () => [
        const TripCapacityState(status: TripCapacityStatus.checking),
        const TripCapacityState(status: TripCapacityStatus.enough),
      ],
    );
  });

  group('increase', () {
    blocTest<TripCapacityCubit, TripCapacityState>(
      'succès → saving puis increased, événement émis',
      build: () {
        when(
          () => repository.increaseCapacity('ann-1', 15),
        ).thenAnswer((_) async => _trip(available: 5, total: 15));
        return build();
      },
      seed: () => const TripCapacityState(
        status: TripCapacityStatus.insufficient,
        totalKg: 10,
        requestedKg: 5,
      ),
      act: (c) => c.increase(announcementId: 'ann-1', newTotalKg: 15),
      expect: () => [
        isA<TripCapacityState>().having(
          (s) => s.status,
          'status',
          TripCapacityStatus.saving,
        ),
        isA<TripCapacityState>().having(
          (s) => s.status,
          'status',
          TripCapacityStatus.increased,
        ),
      ],
      verify: (_) {
        verify(
          () => backend.capture(AnalyticsEvents.tripCapacityIncreased, any()),
        ).called(1);
      },
    );

    blocTest<TripCapacityCubit, TripCapacityState>(
      'refus du serveur → failed avec le code, événement d\'échec',
      build: () {
        when(() => repository.increaseCapacity('ann-1', 5)).thenThrow(
          const ValidationException('trop bas', code: 'capacity-not-increased'),
        );
        return build();
      },
      seed: () => const TripCapacityState(
        status: TripCapacityStatus.insufficient,
        totalKg: 10,
        requestedKg: 5,
      ),
      act: (c) => c.increase(announcementId: 'ann-1', newTotalKg: 5),
      expect: () => [
        isA<TripCapacityState>().having(
          (s) => s.status,
          'status',
          TripCapacityStatus.saving,
        ),
        isA<TripCapacityState>()
            .having((s) => s.status, 'status', TripCapacityStatus.failed)
            .having((s) => s.error?.code, 'code', 'capacity-not-increased'),
      ],
      verify: (_) {
        verify(
          () => backend.capture(AnalyticsEvents.tripCapacityIncreaseFailed, {
            'error_code': 'capacity-not-increased',
          }),
        ).called(1);
      },
    );

    blocTest<TripCapacityCubit, TripCapacityState>(
      'erreur réseau Dio → failed (déballée)',
      build: () {
        when(() => repository.increaseCapacity('ann-1', 15)).thenThrow(
          DioException(
            requestOptions: RequestOptions(path: '/x'),
            error: const OfflineException(),
          ),
        );
        return build();
      },
      act: (c) => c.increase(announcementId: 'ann-1', newTotalKg: 15),
      verify: (c) {
        expect(c.state.status, TripCapacityStatus.failed);
        expect(c.state.error?.code, 'OFFLINE');
      },
    );

    blocTest<TripCapacityCubit, TripCapacityState>(
      'un second appel pendant l\'enregistrement est ignoré',
      build: () {
        when(() => repository.increaseCapacity('ann-1', 15)).thenAnswer((
          _,
        ) async {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          return _trip(available: 5, total: 15);
        });
        return build();
      },
      act: (c) async {
        final first = c.increase(announcementId: 'ann-1', newTotalKg: 15);
        await c.increase(announcementId: 'ann-1', newTotalKg: 15);
        await first;
      },
      verify: (_) {
        verify(() => repository.increaseCapacity('ann-1', 15)).called(1);
      },
    );
  });
}
