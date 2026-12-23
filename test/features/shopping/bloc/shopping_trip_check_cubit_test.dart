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
    cubit = ShoppingTripCheckCubit(
      shopping,
      analytics,
      clock: () => DateTime.utc(2026, 12, 22, 10),
    );
  });

  tearDown(() => cubit.close());

  void serve(
    Future<({AnnouncementModel trip, DateTime deliveryDate, double? maxKg})?>
    Function()
    f,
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
    serve(() async => (trip: moussa().trip, deliveryDate: date, maxKg: 5.0));
    await cubit.check(choice, merchantCodes: const ['zara']);
    final state = cubit.state as ShoppingTripReady;
    expect(state.trip.id, 'moussa');
    expect(state.deliveryDate, date);
    expect(state.maxKg, 5);
    expect(checked, [
      {'outcome': 'ready'},
    ]);
  });

  test('complet ou parti : son nom, pour le dire', () async {
    serve(() async => null);
    await cubit.check(choice, merchantCodes: const ['zara']);
    final state = cubit.state as ShoppingTripGone;
    expect(state.traveler, 'Moussa D.');
    expect(state.tooLateFor, isNull);
    expect(checked, [
      {'outcome': 'gone'},
    ]);
  });

  group('boutique trop lente pour lui : la boutique est en cause, pas lui', () {
    Future<void> check(List<String> codes) async {
      when(
        () => shopping.recheckTrip(
          'moussa',
          merchantCodes: codes,
          arrivalCountry: 'CI',
          arrivalCity: 'Abidjan',
        ),
      ).thenAnswer((_) async => null);
      await cubit.check(choice, merchantCodes: codes);
    }

    for (final (name, codes) in [
      ('Shein', ['shein']),
      ('site hors vitrine', <String>[]),
    ]) {
      test(name, () async {
        await check(codes);
        final state = cubit.state as ShoppingTripGone;
        expect(state.tooLateFor, DateTime(2027, 1, 5));
        expect(checked, [
          {'outcome': 'late'},
        ]);
      });
    }

    test('dernier jour passé depuis le choix', () async {
      await cubit.close();
      cubit = ShoppingTripCheckCubit(
        shopping,
        analytics,
        clock: () => DateTime.utc(2026, 12, 28, 10),
      );
      await check(['zara']);
      expect((cubit.state as ShoppingTripGone).tooLateFor, isNotNull);
    });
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
