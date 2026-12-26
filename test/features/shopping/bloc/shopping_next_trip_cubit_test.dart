import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/bloc/shopping_next_trip_cubit.dart';
import 'package:dony/features/shopping/data/models/shopping_next_trips.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/shopping_fiche_test_helpers.dart';

class _MockRepository extends Mock implements ShoppingRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

ShoppingNextTripOption _trip(String id, {bool fits = true}) =>
    ShoppingNextTripOption(
      announcementId: id,
      departureCity: 'Paris',
      arrivalCity: 'Dakar',
      departureDate: DateTime(2027, 2, 2),
      remainingKg: 12,
      fits: fits,
    );

void main() {
  late _MockRepository repository;
  late _MockAnalytics analytics;
  final bid = shoppingTestBid(
    shopping: shoppingTestView(
      state: ShoppingState.deferred,
      nextTrip: ShoppingNextTrip(departureDate: DateTime(2027, 2, 2)),
    ),
  );
  final updated = shoppingTestBid();

  setUp(() {
    repository = _MockRepository();
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
  });

  ShoppingNextTripCubit cubit() {
    final c = ShoppingNextTripCubit(repository, analytics);
    addTearDown(c.close);
    return c;
  }

  Object? props(String event) => verify(
    () =>
        analytics.logEvent(event, properties: captureAny(named: 'properties')),
  ).captured.single;

  test('attendre : la fiche rendue par le back, mesuré sans date', () async {
    when(
      () => repository.waitForNextTrip('bid-shop-1'),
    ).thenAnswer((_) async => updated);
    final c = cubit();
    await c.waitForNextTrip(bid);
    expect(c.state.updated, updated);
    expect(props(AnalyticsEvents.shoppingWaitChosen), {
      'merchant': 'zara',
      'has_date': true,
    });
  });

  test('double appui : un seul envoi', () async {
    final reply = Completer<BidModel>();
    when(
      () => repository.waitForNextTrip(any()),
    ).thenAnswer((_) => reply.future);
    final c = cubit();
    unawaited(c.waitForNextTrip(bid));
    unawaited(c.waitForNextTrip(bid));
    expect(c.state.busy, isTrue);
    reply.complete(updated);
    await Future<void>.delayed(Duration.zero);
    verify(() => repository.waitForNextTrip(any())).called(1);
  });

  test('le premier trajet où le colis tient est choisi, un trajet plein ne se '
      'choisit pas', () async {
    when(() => repository.nextTrips(any())).thenAnswer(
      (_) async => ShoppingNextTrips(
        clientWaits: true,
        trips: [_trip('plein', fits: false), _trip('a'), _trip('b')],
      ),
    );
    final c = cubit();
    await c.load(bid);
    expect(c.state.selected?.announcementId, 'a');
    c.select('plein');
    expect(c.state.selected?.announcementId, 'a');
    c.select('b');
    expect(c.state.selected?.announcementId, 'b');
  });

  test('ajouter : au trajet choisi ; refusé, la liste reste et l échec se '
      'mesure avec son code', () async {
    when(() => repository.nextTrips(any())).thenAnswer(
      (_) async =>
          ShoppingNextTrips(clientWaits: true, trips: [_trip('a'), _trip('b')]),
    );
    when(
      () => repository.moveToNextTrip(any(), any()),
    ).thenThrow(const ConflictException('full', code: 'capacity-insufficient'));
    final c = cubit();
    await c.load(bid);
    await c.add(bid);
    expect(c.state.error?.code, 'capacity-insufficient');
    expect(c.state.selected?.announcementId, 'a');
    expect(props(AnalyticsEvents.shoppingNextTripFailed), {
      'merchant': 'zara',
      'action': 'add',
      'error_code': 'capacity-insufficient',
    });

    when(
      () => repository.moveToNextTrip('bid-shop-1', 'b'),
    ).thenAnswer((_) async => updated);
    c.select('b');
    await c.add(bid);
    expect(c.state.updated, updated);
    expect(props(AnalyticsEvents.shoppingNextTripAdded), {
      'merchant': 'zara',
      'trips': 2,
    });
  });

  test('sans trajet choisi, « Ajouter » n envoie rien ; lecture ratée, '
      'réessayable', () async {
    when(
      () => repository.nextTrips(any()),
    ).thenThrow(const NetworkException('offline'));
    final c = cubit();
    await c.add(bid);
    verifyNever(() => repository.moveToNextTrip(any(), any()));
    await c.load(bid);
    expect(c.state.error, isNotNull);
    expect(c.state.loading, isFalse);
    when(() => repository.nextTrips(any())).thenAnswer(
      (_) async => const ShoppingNextTrips(clientWaits: true, trips: []),
    );
    await c.load(bid);
    expect(c.state.error, isNull);
    expect(c.state.trips?.trips, isEmpty);
  });
}
