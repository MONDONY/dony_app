import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/features/external_parcels/bloc/trip_external_parcels_cubit.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel.dart';
import 'package:dony/features/external_parcels/data/repositories/external_parcel_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/mock_analytics_backend.dart';

class _MockRepository extends Mock implements ExternalParcelRepository {}

ExternalParcel _parcel(
  String id, {
  ExternalParcelStatus status = ExternalParcelStatus.arrived,
}) => ExternalParcel(
  id: id,
  announcementId: 'trip-1',
  trackingNumber: 'DON-HY-$id',
  status: status,
  weightKg: 12,
  contentCategory: 'CLOTHES',
  photoUrl: null,
  senderName: 'Awa Diop',
  senderPhone: '+33612345678',
  recipientName: 'Moussa Ba',
  recipientPhone: '+221771234567',
  createdAt: DateTime.utc(2026, 12, 6),
);

void main() {
  late _MockRepository repository;
  late MockAnalyticsBackend backend;

  setUpAll(() => registerFallbackValue(ExternalParcelAction.deliver));

  setUp(() {
    repository = _MockRepository();
    backend = MockAnalyticsBackend();
  });

  TripExternalParcelsCubit build() {
    final analytics = makeEnabledAnalytics(backend)..onConfigured();
    return TripExternalParcelsCubit(repository, analytics);
  }

  group('load', () {
    blocTest<TripExternalParcelsCubit, TripExternalParcelsState>(
      'émet loading puis loaded avec les colis',
      build: () {
        when(
          () => repository.listForTrip('trip-1'),
        ).thenAnswer((_) async => [_parcel('a'), _parcel('b')]);
        return build();
      },
      act: (c) => c.load('trip-1'),
      expect: () => [
        const TripExternalParcelsState(
          status: TripExternalParcelsStatus.loading,
        ),
        TripExternalParcelsState(
          status: TripExternalParcelsStatus.loaded,
          parcels: [_parcel('a'), _parcel('b')],
        ),
      ],
    );

    blocTest<TripExternalParcelsCubit, TripExternalParcelsState>(
      '404 (fonction éteinte) : unavailable, liste vide, aucune erreur',
      build: () {
        when(
          () => repository.listForTrip('trip-1'),
        ).thenThrow(const NotFoundException(apiCode: 'feature-disabled'));
        return build();
      },
      act: (c) => c.load('trip-1'),
      expect: () => [
        const TripExternalParcelsState(
          status: TripExternalParcelsStatus.loading,
        ),
        const TripExternalParcelsState(
          status: TripExternalParcelsStatus.unavailable,
        ),
      ],
    );

    blocTest<TripExternalParcelsCubit, TripExternalParcelsState>(
      'autre erreur : failure avec l\'erreur',
      build: () {
        when(
          () => repository.listForTrip('trip-1'),
        ).thenThrow(const OfflineException());
        return build();
      },
      act: (c) => c.load('trip-1'),
      expect: () => [
        const TripExternalParcelsState(
          status: TripExternalParcelsStatus.loading,
        ),
        isA<TripExternalParcelsState>()
            .having(
              (s) => s.status,
              'status',
              TripExternalParcelsStatus.failure,
            )
            .having((s) => s.error, 'error', isA<OfflineException>())
            .having((s) => s.parcels, 'parcels', isEmpty),
      ],
    );

    blocTest<TripExternalParcelsCubit, TripExternalParcelsState>(
      'échec d\'une relecture : la dernière liste reste affichée',
      build: () {
        var calls = 0;
        when(() => repository.listForTrip('trip-1')).thenAnswer((_) async {
          if (++calls == 1) return [_parcel('a')];
          throw const OfflineException();
        });
        return build();
      },
      act: (c) async {
        await c.load('trip-1');
        await c.load('trip-1');
      },
      verify: (c) {
        expect(c.state.status, TripExternalParcelsStatus.failure);
        expect(c.state.parcels, [_parcel('a')]);
      },
    );
  });

  group('act', () {
    test('deliver : busyId posé pendant l\'appel, colis remplacé, busyId nul, '
        'événement sans donnée personnelle', () async {
      when(
        () => repository.listForTrip('trip-1'),
      ).thenAnswer((_) async => [_parcel('a'), _parcel('b')]);
      final gate = Completer<ExternalParcel>();
      when(
        () => repository.transition('a', ExternalParcelAction.deliver),
      ).thenAnswer((_) => gate.future);
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.load('trip-1');

      final pending = cubit.act('a', ExternalParcelAction.deliver);
      expect(cubit.state.busyId, 'a');

      gate.complete(_parcel('a', status: ExternalParcelStatus.delivered));
      await pending;

      expect(cubit.state.busyId, isNull);
      expect(cubit.state.error, isNull);
      expect(cubit.state.parcels.map((p) => p.status), [
        ExternalParcelStatus.delivered,
        ExternalParcelStatus.arrived,
      ]);
      verify(
        () => backend.capture(AnalyticsEvents.externalParcelAction, {
          'action': 'deliver',
        }),
      ).called(1);
    });

    test('409 transition invalide : la liste est relue et l\'erreur gardée '
        'pour un message', () async {
      var reads = 0;
      when(() => repository.listForTrip('trip-1')).thenAnswer(
        (_) async => reads++ == 0
            ? [_parcel('a')]
            : [_parcel('a', status: ExternalParcelStatus.delivered)],
      );
      when(
        () => repository.transition('a', ExternalParcelAction.deliver),
      ).thenThrow(
        const ConflictException(
          'invalid',
          code: 'external-parcel-invalid-transition',
        ),
      );
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.load('trip-1');

      await cubit.act('a', ExternalParcelAction.deliver);

      expect(cubit.state.busyId, isNull);
      expect(cubit.state.error, isA<ConflictException>());
      expect(cubit.state.parcels.single.status, ExternalParcelStatus.delivered);
      verify(
        () => backend.capture(AnalyticsEvents.externalParcelActionFailed, {
          'action': 'deliver',
          'error_code': 'external-parcel-invalid-transition',
        }),
      ).called(1);
      verifyNever(
        () => backend.capture(AnalyticsEvents.externalParcelAction, any()),
      );
    });

    test('autre erreur : l\'erreur est gardée, la liste inchangée, busyId '
        'nul', () async {
      when(
        () => repository.listForTrip('trip-1'),
      ).thenAnswer((_) async => [_parcel('a')]);
      when(
        () => repository.transition('a', ExternalParcelAction.deliver),
      ).thenThrow(const OfflineException());
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.load('trip-1');

      await cubit.act('a', ExternalParcelAction.deliver);

      expect(cubit.state.busyId, isNull);
      expect(cubit.state.error, isA<OfflineException>());
      expect(cubit.state.parcels, [_parcel('a')]);
      verify(
        () => repository.listForTrip('trip-1'),
      ).called(1); // pas de relecture
    });

    test(
      'une seconde action pendant qu\'une autre tourne est ignorée',
      () async {
        when(
          () => repository.listForTrip('trip-1'),
        ).thenAnswer((_) async => [_parcel('a'), _parcel('b')]);
        final gate = Completer<ExternalParcel>();
        when(
          () => repository.transition('a', ExternalParcelAction.deliver),
        ).thenAnswer((_) => gate.future);
        final cubit = build();
        addTearDown(cubit.close);
        await cubit.load('trip-1');

        final first = cubit.act('a', ExternalParcelAction.deliver);
        await cubit.act('b', ExternalParcelAction.deliver);
        verifyNever(() => repository.transition('b', any()));
        gate.complete(_parcel('a', status: ExternalParcelStatus.delivered));
        await first;
      },
    );

    test(
      'fermé pendant l\'appel : rien n\'est émis après la fermeture',
      () async {
        when(
          () => repository.listForTrip('trip-1'),
        ).thenAnswer((_) async => [_parcel('a')]);
        final gate = Completer<ExternalParcel>();
        when(
          () => repository.transition('a', ExternalParcelAction.deliver),
        ).thenAnswer((_) => gate.future);
        final cubit = build();
        await cubit.load('trip-1');

        final pending = cubit.act('a', ExternalParcelAction.deliver);
        await cubit.close();
        gate.complete(_parcel('a', status: ExternalParcelStatus.delivered));
        await expectLater(pending, completes);
      },
    );
  });

  group('replace', () {
    test('remplace un colis connu, ajoute un colis inconnu', () async {
      when(
        () => repository.listForTrip('trip-1'),
      ).thenAnswer((_) async => [_parcel('a')]);
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.load('trip-1');

      cubit.replace(_parcel('a', status: ExternalParcelStatus.delivered));
      expect(cubit.state.parcels.single.status, ExternalParcelStatus.delivered);

      cubit.replace(_parcel('c'));
      expect(cubit.state.parcels.map((p) => p.id), ['a', 'c']);
    });
  });
}
