import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/features/external_parcels/bloc/my_external_parcels_cubit.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel.dart';
import 'package:dony/features/external_parcels/data/models/my_external_parcel.dart';
import 'package:dony/features/external_parcels/data/repositories/external_parcel_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/mock_analytics_backend.dart';

class _MockRepository extends Mock implements ExternalParcelRepository {}

MyExternalParcel _parcel(
  String id, {
  ExternalParcelStatus status = ExternalParcelStatus.withTraveler,
  ExternalParcelRole role = ExternalParcelRole.sender,
}) => MyExternalParcel(
  id: id,
  trackingNumber: 'DON-HY-$id',
  role: role,
  status: status,
  departureCity: 'Paris',
  arrivalCity: 'Dakar',
  departureAt: DateTime.utc(2026, 12, 20),
  weightKg: 12,
  contentCategory: 'Vêtements',
  photoUrl: null,
  counterpartFirstName: 'Khady',
  travelerFirstName: 'Ibrahima',
  trackingUrl: 'https://yadony.com/t/$id',
  steps: const [],
);

void main() {
  late _MockRepository repository;
  late MockAnalyticsBackend backend;

  setUp(() {
    repository = _MockRepository();
    backend = MockAnalyticsBackend();
  });

  MyExternalParcelsCubit build() {
    final analytics = makeEnabledAnalytics(backend)..onConfigured();
    return MyExternalParcelsCubit(repository, analytics);
  }

  test('état de départ : loading, aucune liste', () {
    final c = build();
    expect(c.state.status, MyExternalParcelsStatus.loading);
    expect(c.state.parcels, isEmpty);
    expect(c.state.isUnavailable, isFalse);
    c.close();
  });

  group('load', () {
    blocTest<MyExternalParcelsCubit, MyExternalParcelsState>(
      'rend la liste lue',
      build: () {
        when(
          () => repository.mine(),
        ).thenAnswer((_) async => [_parcel('a'), _parcel('b')]);
        return build();
      },
      act: (c) => c.load(),
      expect: () => [
        MyExternalParcelsState(
          status: MyExternalParcelsStatus.loaded,
          parcels: [_parcel('a'), _parcel('b')],
        ),
      ],
    );

    blocTest<MyExternalParcelsCubit, MyExternalParcelsState>(
      '404 (drapeau éteint) : unavailable, liste vide, aucune erreur gardée',
      build: () {
        when(() => repository.mine()).thenThrow(const NotFoundException());
        return build();
      },
      act: (c) => c.load(),
      expect: () => [
        const MyExternalParcelsState(
          status: MyExternalParcelsStatus.unavailable,
        ),
      ],
      verify: (_) => verifyNever(
        () => backend.capture(AnalyticsEvents.externalParcelListFailed, any()),
      ),
    );

    blocTest<MyExternalParcelsCubit, MyExternalParcelsState>(
      'une fois indisponible, un rechargement automatique ne relit pas',
      build: () {
        when(() => repository.mine()).thenThrow(const NotFoundException());
        return build();
      },
      act: (c) async {
        await c.load();
        await c.load();
      },
      verify: (_) => verify(() => repository.mine()).called(1),
    );

    blocTest<MyExternalParcelsCubit, MyExternalParcelsState>(
      'une fois indisponible, load(force: true) relit (tirer pour rafraîchir)',
      build: () {
        var calls = 0;
        when(() => repository.mine()).thenAnswer((_) async {
          calls++;
          if (calls == 1) throw const NotFoundException();
          return [_parcel('a')];
        });
        return build();
      },
      act: (c) async {
        await c.load();
        await c.load(force: true);
      },
      expect: () => [
        const MyExternalParcelsState(
          status: MyExternalParcelsStatus.unavailable,
        ),
        MyExternalParcelsState(
          status: MyExternalParcelsStatus.loaded,
          parcels: [_parcel('a')],
        ),
      ],
    );

    blocTest<MyExternalParcelsCubit, MyExternalParcelsState>(
      'autre échec : failure, dernière liste gardée, mesuré avec error_code',
      build: () {
        var calls = 0;
        when(() => repository.mine()).thenAnswer((_) async {
          calls++;
          if (calls == 1) return [_parcel('a')];
          throw const ServerException('boom', 'invalid_payload');
        });
        return build();
      },
      act: (c) async {
        await c.load();
        await c.load();
      },
      expect: () => [
        MyExternalParcelsState(
          status: MyExternalParcelsStatus.loaded,
          parcels: [_parcel('a')],
        ),
        MyExternalParcelsState(
          status: MyExternalParcelsStatus.failure,
          parcels: [_parcel('a')],
        ),
      ],
      verify: (_) => verify(
        () => backend.capture(AnalyticsEvents.externalParcelListFailed, {
          'error_code': 'invalid_payload',
        }),
      ).called(1),
    );

    blocTest<MyExternalParcelsCubit, MyExternalParcelsState>(
      'échec sans code : error_code unknown',
      build: () {
        when(
          () => repository.mine(),
        ).thenThrow(const NetworkException('hors ligne'));
        return build();
      },
      act: (c) => c.load(),
      verify: (_) => verify(
        () => backend.capture(AnalyticsEvents.externalParcelListFailed, {
          'error_code': 'unknown',
        }),
      ).called(1),
    );

    blocTest<MyExternalParcelsCubit, MyExternalParcelsState>(
      'une demande reçue pendant une lecture est refaite une fois',
      build: () {
        final first = Completer<List<MyExternalParcel>>();
        var calls = 0;
        when(() => repository.mine()).thenAnswer((_) {
          calls++;
          if (calls == 1) return first.future;
          return Future.value([_parcel('fresh')]);
        });
        Timer.run(() => first.complete([_parcel('old')]));
        return build();
      },
      act: (c) async {
        final a = c.load();
        final b = c.load();
        await Future.wait([a, b]);
      },
      verify: (c) {
        verify(() => repository.mine()).called(2);
        expect(c.state.parcels.map((p) => p.id), ['fresh']);
      },
    );

    test('ne fait rien sur un cubit fermé', () async {
      when(() => repository.mine()).thenAnswer((_) async => [_parcel('a')]);
      final c = build();
      await c.close();
      await c.load();
      verifyNever(() => repository.mine());
    });
  });

  group('add', () {
    blocTest<MyExternalParcelsCubit, MyExternalParcelsState>(
      'ajoute un colis rattaché et passe en loaded',
      build: build,
      act: (c) => c.add(_parcel('a')),
      expect: () => [
        MyExternalParcelsState(
          status: MyExternalParcelsStatus.loaded,
          parcels: [_parcel('a')],
        ),
      ],
    );

    blocTest<MyExternalParcelsCubit, MyExternalParcelsState>(
      'sans doublon : le même id est remplacé en place',
      build: build,
      seed: () => MyExternalParcelsState(
        status: MyExternalParcelsStatus.loaded,
        parcels: [_parcel('a'), _parcel('b')],
      ),
      act: (c) => c.add(_parcel('a', status: ExternalParcelStatus.arrived)),
      expect: () => [
        MyExternalParcelsState(
          status: MyExternalParcelsStatus.loaded,
          parcels: [
            _parcel('a', status: ExternalParcelStatus.arrived),
            _parcel('b'),
          ],
        ),
      ],
    );

    blocTest<MyExternalParcelsCubit, MyExternalParcelsState>(
      'sur un cubit indisponible, le colis ajouté rend la liste visible',
      build: build,
      seed: () => const MyExternalParcelsState(
        status: MyExternalParcelsStatus.unavailable,
      ),
      act: (c) => c.add(_parcel('a')),
      verify: (c) {
        expect(c.state.status, MyExternalParcelsStatus.loaded);
        expect(c.state.isUnavailable, isFalse);
        expect(c.state.parcels, hasLength(1));
      },
    );
  });

  group('mesures', () {
    test('ouverture de la feuille : rôle et statut, jamais de nom', () async {
      final c = build();
      c.trackDetailOpened(_parcel('a', role: ExternalParcelRole.recipient));
      await Future<void>.delayed(Duration.zero);
      verify(
        () => backend.capture(AnalyticsEvents.externalParcelDetailOpened, {
          'role': 'recipient',
          'status': 'WITH_TRAVELER',
        }),
      ).called(1);
      await c.close();
    });

    test('ouverture du suivi : rôle et issue', () async {
      final c = build();
      c.trackTrackingOpened(_parcel('a'), opened: false);
      await Future<void>.delayed(Duration.zero);
      verify(
        () => backend.capture(AnalyticsEvents.externalParcelTrackingOpened, {
          'role': 'sender',
          'opened': false,
        }),
      ).called(1);
      await c.close();
    });
  });
}
