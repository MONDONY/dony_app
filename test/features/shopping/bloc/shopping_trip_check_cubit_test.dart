import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/shopping/bloc/shopping_trip_check_cubit.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:dony/features/shopping/domain/shopping_trip_choice.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/shopping_departures_test_helpers.dart';

class _MockShopping extends Mock implements ShoppingRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

void main() {
  late _MockShopping shopping;
  late _MockAnalytics analytics;
  late ShoppingTripCheckCubit cubit;
  late List<Map<String, Object?>?> checked;
  final choice = ShoppingTripChoice.of(moussa(), abidjan);

  setUp(() {
    shopping = _MockShopping();
    analytics = _MockAnalytics();
    checked = [];
    when(
      () => analytics.logEvent(
        'shopping_trip_checked',
        properties: any(named: 'properties'),
      ),
    ).thenAnswer((i) async {
      checked.add(i.namedArguments[#properties] as Map<String, Object?>?);
    });
    cubit = ShoppingTripCheckCubit(shopping, analytics);
  });

  tearDown(() => cubit.close());

  void serve(
    Future<({AnnouncementModel trip, DateTime deliveryDate})?> Function() f,
  ) => when(
    () => shopping.recheckTrip(
      'moussa',
      merchantCodes: const ['zara'],
      arrivalCountry: 'CI',
      arrivalCity: 'Abidjan',
    ),
  ).thenAnswer((_) => f());

  test('toujours disponible : le trajet relu et la date du back', () async {
    final date = DateTime(2026, 12, 29);
    serve(() async => (trip: moussa().trip, deliveryDate: date));
    await cubit.check(choice, merchantCodes: const ['zara']);
    final state = cubit.state as ShoppingTripReady;
    expect(state.trip.id, 'moussa');
    expect(state.deliveryDate, date);
    expect(checked, [
      {'outcome': 'ready'},
    ]);
  });

  test('complet, parti ou trop proche : son nom, pour le dire', () async {
    serve(() async => null);
    await cubit.check(choice, merchantCodes: const ['zara']);
    expect((cubit.state as ShoppingTripGone).traveler, 'Moussa D.');
    expect(checked, [
      {'outcome': 'gone'},
    ]);
  });

  test('relecture impossible : la liste des voyageurs', () async {
    serve(() => throw const ServerException('x', 'boom'));
    await cubit.check(choice, merchantCodes: const ['zara']);
    expect(cubit.state, isA<ShoppingTripCheckNone>());
    expect(checked, [
      {'outcome': 'error', 'error_code': 'boom'},
    ]);
  });

  test('aucun voyageur choisi : rien n est lu', () async {
    await cubit.check(null, merchantCodes: const ['zara']);
    expect(cubit.state, isA<ShoppingTripCheckNone>());
    verifyZeroInteractions(shopping);
  });
}
