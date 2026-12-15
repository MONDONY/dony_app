import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/auth/data/models/user_model.dart';
import 'package:dony/features/auth/data/repositories/auth_repository.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/shopping/bloc/shopping_trips_cubit.dart';
import 'package:dony/features/shopping/data/models/shopping_trips_page.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:dony/features/shopping/domain/shopping_cart_draft.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockShopping extends Mock implements ShoppingRepository {}

class _MockAuth extends Mock implements AuthRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

AnnouncementModel _trip(String id, {int day = 30}) => AnnouncementModel(
  id: id,
  travelerId: 't-$id',
  departureCity: 'Paris',
  arrivalCity: 'Dakar',
  departureDate: DateTime(2026, 12, day),
  availableKg: 10,
  totalKg: 20,
  pricePerKg: 8,
  status: 'ACTIVE',
  createdAt: DateTime(2026, 12),
  updatedAt: DateTime(2026, 12),
);

/// Zara 3 à 7 jours au 15/12 : fourchette du 18 au 22, date par défaut au 22.
ShoppingTripsPage _page({
  DateTime? date,
  bool slow = false,
  List<AnnouncementModel>? trips,
  bool hasMore = false,
  int page = 0,
  DateTime? min,
  DateTime? max,
}) {
  final delivery = date ?? DateTime(2026, 12, 22);
  return ShoppingTripsPage(
    deliveryDate: delivery,
    deliveryDateMin: min ?? DateTime(2026, 12, 18),
    deliveryDateMax: max ?? DateTime(2026, 12, 22),
    earliestDeparture: delivery.add(const Duration(days: 2)),
    slowDelivery: slow,
    trips: trips ?? [_trip('a'), _trip('b')],
    hasMore: hasMore,
    page: page,
  );
}

ShoppingCartDraft _draft({String? code = 'zara'}) => ShoppingCartDraft(
  merchantKey: code ?? 'shop.example.com',
  merchantCode: code,
  merchantName: code == null ? null : 'Zara',
  createdAt: DateTime(2026, 12, 15),
);

UserModel _user(String? country) => UserModel(
  id: 'u1',
  country: country,
  roles: const ['SENDER'],
  kycStatus: 'VERIFIED',
  status: 'ACTIVE',
);

void main() {
  late _MockShopping shopping;
  late _MockAuth auth;
  late _MockAnalytics analytics;
  late List<(String, Map<String, Object?>?)> events;

  ShoppingTripsCubit build() => ShoppingTripsCubit(
    shopping,
    auth,
    analytics,
    clock: () => DateTime.utc(2026, 12, 15, 9),
  );

  void answer(ShoppingTripsPage Function(Invocation) page) {
    when(
      () => shopping.shoppingTrips(
        merchantCodes: any(named: 'merchantCodes'),
        deliveryDate: any(named: 'deliveryDate'),
        arrivalCountry: any(named: 'arrivalCountry'),
        page: any(named: 'page'),
      ),
    ).thenAnswer((i) async => page(i));
  }

  setUp(() {
    shopping = _MockShopping();
    auth = _MockAuth();
    analytics = _MockAnalytics();
    events = [];
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((i) async {
      events.add((
        i.positionalArguments.first as String,
        i.namedArguments[#properties] as Map<String, Object?>?,
      ));
    });
    when(() => auth.getProfile()).thenAnswer((_) async => _user('SN'));
  });

  test('loads with the estimated date', () async {
    answer((_) => _page());
    final cubit = build();
    await cubit.load(_draft());

    final state = cubit.state as ShoppingTripsLoaded;
    expect(state.selectedDate, DateTime(2026, 12, 22));
    expect(state.canChangeDate, isTrue);
    expect(state.minDays, 3);
    expect(state.maxDays, 7);
    expect(state.page.trips.map((t) => t.id), ['a', 'b']);
    verify(
      () =>
          shopping.shoppingTrips(merchantCodes: ['zara'], arrivalCountry: 'SN'),
    ).called(1);
    expect(events.single.$1, AnalyticsEvents.shoppingTripsViewed);
    expect(events.single.$2, {
      'merchants': 1,
      'slow': false,
      'date_changed': false,
      'count': 2,
    });
  });

  test('reader country given by the screen skips the profile; FR lets the '
      'back choose', () async {
    answer((_) => _page());
    final cubit = build();
    await cubit.load(_draft(), readerCountry: 'fr');

    verifyNever(() => auth.getProfile());
    expect(cubit.arrivalCountry, isNull);
    verify(() => shopping.shoppingTrips(merchantCodes: ['zara'])).called(1);
  });

  test('profile failure: the list still loads without a country', () async {
    when(() => auth.getProfile()).thenThrow(const OfflineException());
    answer((_) => _page());
    final cubit = build();
    await cubit.load(_draft(code: null));

    expect(cubit.state, isA<ShoppingTripsLoaded>());
    verify(() => shopping.shoppingTrips(merchantCodes: ['other'])).called(1);
  });

  test('changeDate clamps to min..max', () async {
    answer((i) {
      final requested = i.namedArguments[#deliveryDate] as DateTime?;
      return _page(date: requested);
    });
    final cubit = build();
    await cubit.load(_draft());
    events.clear();

    await cubit.changeDate(DateTime(2026, 12, 2));
    verify(
      () => shopping.shoppingTrips(
        merchantCodes: ['zara'],
        deliveryDate: DateTime(2026, 12, 18),
        arrivalCountry: 'SN',
      ),
    ).called(1);
    expect(
      (cubit.state as ShoppingTripsLoaded).selectedDate,
      DateTime(2026, 12, 18),
    );
    expect(events.single.$2!['date_changed'], isTrue);

    await cubit.changeDate(DateTime(2027, 1, 30));
    verify(
      () => shopping.shoppingTrips(
        merchantCodes: ['zara'],
        deliveryDate: DateTime(2026, 12, 22),
        arrivalCountry: 'SN',
      ),
    ).called(1);

    // Même jour : rien n'est relu.
    clearInteractions(shopping);
    await cubit.changeDate(DateTime(2026, 12, 22, 18));
    verifyNever(
      () => shopping.shoppingTrips(
        merchantCodes: any(named: 'merchantCodes'),
        deliveryDate: any(named: 'deliveryDate'),
        arrivalCountry: any(named: 'arrivalCountry'),
        page: any(named: 'page'),
      ),
    );
  });

  test('slow selection ignores changeDate', () async {
    answer(
      (_) => _page(
        slow: true,
        date: DateTime(2026, 12, 25),
        min: DateTime(2026, 12, 25),
        max: DateTime(2027, 1, 9),
      ),
    );
    final cubit = build();
    await cubit.load(_draft(code: null));
    final state = cubit.state as ShoppingTripsLoaded;
    expect(state.canChangeDate, isFalse);
    clearInteractions(shopping);

    await cubit.changeDate(DateTime(2027, 1, 5));

    expect(cubit.state, same(state));
    verifyNever(
      () => shopping.shoppingTrips(
        merchantCodes: any(named: 'merchantCodes'),
        deliveryDate: any(named: 'deliveryDate'),
        arrivalCountry: any(named: 'arrivalCountry'),
        page: any(named: 'page'),
      ),
    );
  });

  test('empty page: empty state, measured with slow only', () async {
    answer((_) => _page(trips: const [], slow: true));
    final cubit = build();
    await cubit.load(_draft());

    expect(cubit.state, isA<ShoppingTripsEmpty>());
    expect(events.single.$1, AnalyticsEvents.shoppingTripsEmpty);
    expect(events.single.$2, {'slow': true});

    cubit.alertTapped();
    expect(events.last.$1, AnalyticsEvents.shoppingTripsAlertTapped);
    expect(events.last.$2, {'slow': true});
  });

  test('loadMore asks page + 1 of the last read page and appends', () async {
    answer((i) {
      final page = i.namedArguments[#page] as int;
      return page == 0
          ? _page(hasMore: true, page: 2)
          : _page(trips: [_trip('b'), _trip('c')], page: page);
    });
    final cubit = build();
    await cubit.load(_draft());
    await cubit.loadMore();

    verify(
      () => shopping.shoppingTrips(
        merchantCodes: ['zara'],
        deliveryDate: DateTime(2026, 12, 22),
        arrivalCountry: 'SN',
        page: 3,
      ),
    ).called(1);
    final state = cubit.state as ShoppingTripsLoaded;
    expect(state.page.trips.map((t) => t.id), ['a', 'b', 'c']);
    expect(state.page.hasMore, isFalse);
    expect(state.page.page, 3);
    expect(state.loadingMore, isFalse);
  });

  test('error carries the code, retry reloads', () async {
    when(
      () => shopping.shoppingTrips(
        merchantCodes: any(named: 'merchantCodes'),
        deliveryDate: any(named: 'deliveryDate'),
        arrivalCountry: any(named: 'arrivalCountry'),
        page: any(named: 'page'),
      ),
    ).thenThrow(const OfflineException());
    final cubit = build();
    await cubit.load(_draft());
    expect(cubit.state, const ShoppingTripsError('OFFLINE'));
    expect(events.single.$1, AnalyticsEvents.shoppingTripsFailed);
    expect(events.single.$2, {'error_code': 'OFFLINE', 'stage': 'load'});

    answer((_) => _page());
    await cubit.retry();
    expect(cubit.state, isA<ShoppingTripsLoaded>());
  });

  test('loadMore failure keeps the list and flags it; a retry asks the '
      'same page again', () async {
    var fail = true;
    answer((i) {
      final page = i.namedArguments[#page] as int;
      if (page == 0) return _page(hasMore: true);
      if (fail) throw const OfflineException();
      return _page(trips: [_trip('c')], page: page);
    });
    final cubit = build();
    await cubit.load(_draft());
    await cubit.loadMore();

    var state = cubit.state as ShoppingTripsLoaded;
    expect(state.loadMoreFailed, isTrue);
    expect(events.last.$1, AnalyticsEvents.shoppingTripsFailed);
    expect(events.last.$2, {'error_code': 'OFFLINE', 'stage': 'load_more'});
    expect(state.loadingMore, isFalse);
    expect(state.page.trips.map((t) => t.id), ['a', 'b']);

    fail = false;
    await cubit.loadMore();
    state = cubit.state as ShoppingTripsLoaded;
    expect(state.loadMoreFailed, isFalse);
    expect(state.page.trips.map((t) => t.id), ['a', 'b', 'c']);
    verify(
      () => shopping.shoppingTrips(
        merchantCodes: ['zara'],
        deliveryDate: DateTime(2026, 12, 22),
        arrivalCountry: 'SN',
        page: 1,
      ),
    ).called(2);
  });

  group('422 date outdated', () {
    const tooEarly = ValidationException(
      'x',
      code: 'shopping-delivery-too-early',
    );

    test('changeDate refused: reload without date, then the new floor, never '
        'the refused date again', () async {
      final asked = <DateTime?>[];
      var calls = 0;
      answer((i) {
        final d = i.namedArguments[#deliveryDate] as DateTime?;
        asked.add(d);
        if (++calls == 1) return _page();
        if (d == DateTime(2026, 12, 18)) throw tooEarly;
        // Le jour a changé : fourchette du 19 au 23.
        return _page(
          date: d ?? DateTime(2026, 12, 23),
          min: DateTime(2026, 12, 19),
          max: DateTime(2026, 12, 23),
        );
      });
      final cubit = build();
      await cubit.load(_draft());
      asked.clear();

      await cubit.changeDate(DateTime(2026, 12, 18));

      expect(asked, [DateTime(2026, 12, 18), null, DateTime(2026, 12, 19)]);
      final state = cubit.state as ShoppingTripsLoaded;
      expect(state.selectedDate, DateTime(2026, 12, 19));
      expect(state.dateRecalculated, isTrue);
      expect(events.last.$2!['date_changed'], isTrue);
    });

    test('shop became slow (fixed date refusal): the fixed date is kept, '
        'no clamp', () async {
      final asked = <DateTime?>[];
      var calls = 0;
      answer((i) {
        final d = i.namedArguments[#deliveryDate] as DateTime?;
        if (++calls == 1) return _page();
        asked.add(d);
        if (d != null) {
          throw const ValidationException('x', code: 'shopping-delivery-fixed');
        }
        return _page(
          slow: true,
          date: DateTime(2027, 1, 9),
          min: DateTime(2026, 12, 25),
          max: DateTime(2027, 1, 9),
        );
      });
      final cubit = build();
      await cubit.load(_draft());
      await cubit.changeDate(DateTime(2026, 12, 19));

      expect(asked, [DateTime(2026, 12, 19), null]);
      final state = cubit.state as ShoppingTripsLoaded;
      expect(state.selectedDate, DateTime(2027, 1, 9));
      expect(state.canChangeDate, isFalse);
      expect(state.dateRecalculated, isTrue);
    });

    test('refused twice: error, and retry starts again without date', () async {
      final asked = <DateTime?>[];
      answer((i) {
        final d = i.namedArguments[#deliveryDate] as DateTime?;
        asked.add(d);
        if (asked.length == 1) return _page();
        throw tooEarly;
      });
      final cubit = build();
      await cubit.load(_draft());
      await cubit.changeDate(DateTime(2026, 12, 19));
      expect(
        cubit.state,
        const ShoppingTripsError('shopping-delivery-too-early'),
      );
      expect(asked, [null, DateTime(2026, 12, 19), null]);

      answer((i) {
        asked.add(i.namedArguments[#deliveryDate] as DateTime?);
        return _page();
      });
      await cubit.retry();
      expect(asked.last, isNull);
      expect(cubit.state, isA<ShoppingTripsLoaded>());
      // La date avait été choisie : la mesure le garde.
      expect(events.last.$2!['date_changed'], isTrue);
    });

    test('loadMore refused by a date code: whole view reloaded', () async {
      final asked = <(DateTime?, int)>[];
      answer((i) {
        final d = i.namedArguments[#deliveryDate] as DateTime?;
        final page = i.namedArguments[#page] as int;
        asked.add((d, page));
        if (page > 0) throw tooEarly;
        return _page(
          hasMore: true,
          date: d ?? DateTime(2026, 12, 23),
          min: DateTime(2026, 12, 19),
          max: DateTime(2026, 12, 23),
        );
      });
      final cubit = build();
      await cubit.load(_draft());
      asked.clear();
      await cubit.loadMore();

      expect(asked.first, (DateTime(2026, 12, 23), 1));
      expect(asked.skip(1).map((a) => a.$1), [null]);
      final state = cubit.state as ShoppingTripsLoaded;
      expect(state.dateRecalculated, isTrue);
      expect(state.loadMoreFailed, isFalse);
    });
  });

  test('analytics carry only numbers and booleans', () async {
    answer((_) => _page());
    final cubit = build();
    await cubit.load(_draft());
    cubit.chooseTrip(_trip('a'), 2);
    cubit.alertTapped();

    expect(events.map((e) => e.$1), [
      AnalyticsEvents.shoppingTripsViewed,
      AnalyticsEvents.shoppingTripChosen,
      AnalyticsEvents.shoppingTripsAlertTapped,
    ]);
    expect(events[1].$2, {'rank': 2});
    for (final (_, props) in events) {
      for (final value in props!.values) {
        expect(value, anyOf(isA<int>(), isA<bool>()), reason: '$props');
      }
    }
  });
}
