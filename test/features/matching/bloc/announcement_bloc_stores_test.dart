import 'package:bloc_test/bloc_test.dart';
import 'package:dio/dio.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/matching/bloc/announcement_bloc.dart';
import 'package:dony/features/matching/bloc/announcement_event.dart';
import 'package:dony/features/matching/bloc/announcement_state.dart';
import 'package:dony/features/matching/data/models/address_data.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/repositories/announcement_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepository extends Mock implements AnnouncementRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

const _pickup = AddressData(label: 'Paris 18e', lat: 48.89, lng: 2.35);
const _delivery = AddressData(label: 'Cocody', lat: 5.36, lng: -3.99);

final _trip = AnnouncementModel(
  id: 'ann-1',
  travelerId: 'co-1',
  departureCity: 'Paris',
  arrivalCity: 'Abidjan',
  departureDate: DateTime(2026, 12, 4),
  availableKg: 20,
  totalKg: 20,
  status: 'ACTIVE',
  createdAt: DateTime(2026, 12),
  updatedAt: DateTime(2026, 12),
);

AnnouncementCreateRequested _create({
  String? departureStoreId,
  String? arrivalStoreId,
  String? carrierId,
}) => AnnouncementCreateRequested(
  idempotencyKey: 'k1',
  departureCity: 'Paris',
  arrivalCity: 'Abidjan',
  departureDate: DateTime(2026, 12, 4),
  departureTime: '10:00',
  pickupAddress: _pickup,
  deliveryAddress: _delivery,
  availableKg: 20,
  pricePerKg: 8,
  transportMode: TransportMode.plane,
  handoverDeadline: DateTime(2026, 12, 3, 18),
  departureStoreId: departureStoreId,
  arrivalStoreId: arrivalStoreId,
  carrierId: carrierId,
);

AnnouncementUpdateRequested _update(TripStoreUpdate stores) =>
    AnnouncementUpdateRequested(
      id: 'ann-1',
      departureCity: 'Paris',
      arrivalCity: 'Abidjan',
      departureDate: DateTime(2026, 12, 4),
      departureTime: '10:00',
      pickupAddress: _pickup,
      deliveryAddress: _delivery,
      availableKg: 20,
      pricePerKg: 8,
      transportMode: TransportMode.plane,
      handoverDeadline: DateTime(2026, 12, 3, 18),
      stores: stores,
    );

void main() {
  late _MockRepository repo;
  late _MockAnalytics analytics;

  setUpAll(() {
    registerFallbackValue(_pickup);
    registerFallbackValue(TransportMode.other);
    registerFallbackValue(DateTime(2026));
    registerFallbackValue(TripStoreUpdate.none);
  });

  setUp(() {
    repo = _MockRepository();
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
  });

  Future<AnnouncementModel> createCall() => repo.createAnnouncement(
    idempotencyKey: any(named: 'idempotencyKey'),
    departureCity: any(named: 'departureCity'),
    arrivalCity: any(named: 'arrivalCity'),
    departureDate: any(named: 'departureDate'),
    departureTime: any(named: 'departureTime'),
    pickupAddress: any(named: 'pickupAddress'),
    deliveryAddress: any(named: 'deliveryAddress'),
    availableKg: any(named: 'availableKg'),
    pricePerKg: any(named: 'pricePerKg'),
    transportMode: any(named: 'transportMode'),
    handoverDeadline: any(named: 'handoverDeadline'),
    currency: any(named: 'currency'),
    departureStoreId: any(named: 'departureStoreId'),
    arrivalStoreId: any(named: 'arrivalStoreId'),
    carrierId: any(named: 'carrierId'),
  );

  Future<AnnouncementModel> updateCall() => repo.updateAnnouncement(
    id: any(named: 'id'),
    departureCity: any(named: 'departureCity'),
    arrivalCity: any(named: 'arrivalCity'),
    departureDate: any(named: 'departureDate'),
    departureTime: any(named: 'departureTime'),
    pickupAddress: any(named: 'pickupAddress'),
    deliveryAddress: any(named: 'deliveryAddress'),
    availableKg: any(named: 'availableKg'),
    pricePerKg: any(named: 'pricePerKg'),
    transportMode: any(named: 'transportMode'),
    handoverDeadline: any(named: 'handoverDeadline'),
    stores: any(named: 'stores'),
  );

  AnnouncementBloc build() => AnnouncementBloc(repo, analytics);

  blocTest<AnnouncementBloc, AnnouncementState>(
    'création : magasins et voyageur passent au dépôt et à la mesure',
    setUp: () => when(createCall).thenAnswer((_) async => _trip),
    build: build,
    act: (b) => b.add(
      _create(departureStoreId: 's1', arrivalStoreId: 's2', carrierId: 'u1'),
    ),
    expect: () => [isA<AnnouncementLoading>(), isA<AnnouncementCreated>()],
    verify: (_) {
      verify(
        () => repo.createAnnouncement(
          idempotencyKey: 'k1',
          departureCity: any(named: 'departureCity'),
          arrivalCity: any(named: 'arrivalCity'),
          departureDate: any(named: 'departureDate'),
          departureTime: any(named: 'departureTime'),
          pickupAddress: any(named: 'pickupAddress'),
          deliveryAddress: any(named: 'deliveryAddress'),
          availableKg: any(named: 'availableKg'),
          pricePerKg: any(named: 'pricePerKg'),
          transportMode: any(named: 'transportMode'),
          handoverDeadline: any(named: 'handoverDeadline'),
          currency: any(named: 'currency'),
          departureStoreId: 's1',
          arrivalStoreId: 's2',
          carrierId: 'u1',
        ),
      ).called(1);
      final props =
          verify(
                () => analytics.logEvent(
                  AnalyticsEvents.announcementCreated,
                  properties: captureAny(named: 'properties'),
                ),
              ).captured.single
              as Map<String, Object?>;
      expect(props['departure_store'], isTrue);
      expect(props['arrival_store'], isTrue);
      expect(props['with_carrier'], isTrue);
    },
  );

  blocTest<AnnouncementBloc, AnnouncementState>(
    'création sans magasin : mesure d’hier, sans clé neuve',
    setUp: () => when(createCall).thenAnswer((_) async => _trip),
    build: build,
    act: (b) => b.add(_create()),
    verify: (_) {
      final props =
          verify(
                () => analytics.logEvent(
                  AnalyticsEvents.announcementCreated,
                  properties: captureAny(named: 'properties'),
                ),
              ).captured.single
              as Map<String, Object?>;
      expect(props.containsKey('departure_store'), isFalse);
      expect(props.containsKey('arrival_store'), isFalse);
      expect(props.containsKey('with_carrier'), isFalse);
    },
  );

  blocTest<AnnouncementBloc, AnnouncementState>(
    'modification : le changement de magasin part au dépôt',
    setUp: () => when(updateCall).thenAnswer((_) async => _trip),
    build: build,
    act: (b) =>
        b.add(_update(const TripStoreUpdate(removeDepartureStore: true))),
    verify: (_) => verify(
      () => repo.updateAnnouncement(
        id: 'ann-1',
        departureCity: any(named: 'departureCity'),
        arrivalCity: any(named: 'arrivalCity'),
        departureDate: any(named: 'departureDate'),
        departureTime: any(named: 'departureTime'),
        pickupAddress: any(named: 'pickupAddress'),
        deliveryAddress: any(named: 'deliveryAddress'),
        availableKg: any(named: 'availableKg'),
        pricePerKg: any(named: 'pricePerKg'),
        transportMode: any(named: 'transportMode'),
        handoverDeadline: any(named: 'handoverDeadline'),
        stores: const TripStoreUpdate(removeDepartureStore: true),
      ),
    ).called(1),
  );

  for (final code in ['departure-store-locked', 'arrival-store-locked']) {
    blocTest<AnnouncementBloc, AnnouncementState>(
      '409 $code : son propre code, pas « modification impossible »',
      setUp: () => when(updateCall).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: '/announcements/ann-1'),
          response: Response(
            requestOptions: RequestOptions(path: '/announcements/ann-1'),
            statusCode: 409,
          ),
          error: ConflictException('x', code: code),
        ),
      ),
      build: build,
      act: (b) => b.add(_update(TripStoreUpdate.none)),
      expect: () => [
        isA<AnnouncementLoading>(),
        isA<AnnouncementError>().having((s) => s.error.code, 'code', code),
      ],
    );
  }
}
