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

/// Zara 3 à 7 jours au 15/12 : fourchette du 18 au 22, date retenue au 22.
ShoppingTripsPage _page({
  DateTime? date,
  bool slow = false,
  List<AnnouncementModel>? trips,
  bool hasMore = false,
  int page = 0,
  DateTime? min,
  DateTime? max,
  Map<String, double> maxKg = const {},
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
    maxKgByTrip: maxKg,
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

  test('loads with the end of the shop range', () async {
    answer((_) => _page());
    final cubit = build();
    await cubit.load(_draft());

    final state = cubit.state as ShoppingTripsLoaded;
    expect(state.selectedDate, DateTime(2026, 12, 22));
    expect(state.minDays, 3);
    expect(state.maxDays, 7);
    expect(state.page.trips.map((t) => t.id), ['a', 'b']);
    verify(
      () =>
          shopping.shoppingTrips(merchantCodes: ['zara'], arrivalCountry: 'SN'),
    ).called(1);
    expect(events.single.$1, AnalyticsEvents.shoppingTripsViewed);
    expect(events.single.$2, {'merchants': 1, 'slow': false, 'count': 2});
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

  test('the first page never sends a date, at opening and on retry', () async {
    final asked = <DateTime?>[];
    answer((i) {
      asked.add(i.namedArguments[#deliveryDate] as DateTime?);
      return _page();
    });
    final cubit = build();
    await cubit.load(_draft());
    await cubit.retry();
    await cubit.load(_draft(code: null));

    expect(asked, [null, null, null]);
  });

  test(
    'the proposal receives the end of the range, fast or slow shop',
    () async {
      // Boutique rapide : fourchette du 18 au 22.
      answer((_) => _page());
      final cubit = build();
      await cubit.load(_draft());
      var state = cubit.state as ShoppingTripsLoaded;
      expect(state.selectedDate, state.page.deliveryDateMax);
      expect(state.selectedDate, DateTime(2026, 12, 22));

      // Autre site, lent : 10 à 25 jours.
      answer(
        (_) => _page(
          slow: true,
          date: DateTime(2027, 1, 9),
          min: DateTime(2026, 12, 25),
          max: DateTime(2027, 1, 9),
        ),
      );
      await cubit.load(_draft(code: null));
      state = cubit.state as ShoppingTripsLoaded;
      expect(state.selectedDate, DateTime(2027, 1, 9));
      expect(state.minDays, 10);
      expect(state.maxDays, 25);
    },
  );

  test('viewed event has no date_changed, even after a reload', () async {
    answer((_) => _page());
    final cubit = build();
    await cubit.load(_draft());
    await cubit.retry();

    final viewed = events
        .where((e) => e.$1 == AnalyticsEvents.shoppingTripsViewed)
        .toList();
    expect(viewed, hasLength(2));
    for (final (_, props) in viewed) {
      expect(props!.keys, unorderedEquals(['merchants', 'slow', 'count']));
    }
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

  test('loadMore keeps the per-order maximum of the first page', () async {
    answer((i) {
      final page = i.namedArguments[#page] as int;
      return page == 0
          ? _page(hasMore: true, maxKg: {'a': 5})
          : _page(trips: [_trip('c')], page: page, maxKg: {'c': 3});
    });
    final cubit = build();
    await cubit.load(_draft());
    await cubit.loadMore();
    final state = cubit.state as ShoppingTripsLoaded;
    expect(state.page.maxKgByTrip, {'a': 5.0, 'c': 3.0});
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

    for (final code in [
      'shopping-delivery-too-early',
      'shopping-delivery-fixed',
    ]) {
      test('a date refused while loading more reloads the view once '
          '($code)', () async {
        final asked = <(DateTime?, int)>[];
        answer((i) {
          final d = i.namedArguments[#deliveryDate] as DateTime?;
          final page = i.namedArguments[#page] as int;
          asked.add((d, page));
          if (page > 0) throw ValidationException('x', code: code);
          // Le jour a changé entre les deux lectures : fin au 23.
          return asked.length == 1
              ? _page(hasMore: true)
              : _page(
                  hasMore: true,
                  date: DateTime(2026, 12, 23),
                  min: DateTime(2026, 12, 19),
                  max: DateTime(2026, 12, 23),
                );
        });
        final cubit = build();
        await cubit.load(_draft());
        await cubit.loadMore();

        // La vue entière est relue sans date, la nouvelle fin est retenue.
        expect(asked, [(null, 0), (DateTime(2026, 12, 22), 1), (null, 0)]);
        var state = cubit.state as ShoppingTripsLoaded;
        expect(state.selectedDate, DateTime(2026, 12, 23));
        expect(state.loadMoreFailed, isFalse);
        expect(
          events.map((e) => e.$1),
          isNot(contains(AnalyticsEvents.shoppingTripsFailed)),
        );

        // Refusée de nouveau juste après : pied « Réessayer », pas de boucle.
        asked.clear();
        await cubit.loadMore();
        expect(asked, [(DateTime(2026, 12, 23), 1)]);
        state = cubit.state as ShoppingTripsLoaded;
        expect(state.loadMoreFailed, isTrue);
        expect(state.loadingMore, isFalse);
        expect(state.page.trips.map((t) => t.id), ['a', 'b']);
        expect(events.last.$2, {'error_code': code, 'stage': 'load_more'});

        // « Réessayer » : geste de l'expéditeur, une relecture de plus.
        asked.clear();
        await cubit.loadMore();
        expect(asked, [(DateTime(2026, 12, 23), 1), (null, 0)]);
        expect((cubit.state as ShoppingTripsLoaded).loadMoreFailed, isFalse);
      });
    }

    test('the previous view stays while it reloads', () async {
      answer((i) {
        if (i.namedArguments[#page] as int > 0) throw tooEarly;
        return _page(hasMore: true);
      });
      final cubit = build();
      await cubit.load(_draft());
      final states = <ShoppingTripsState>[];
      final sub = cubit.stream.listen(states.add);
      await cubit.loadMore();
      await sub.cancel();

      final loading = states.whereType<ShoppingTripsLoading>().single;
      expect(loading.previous!.selectedDate, DateTime(2026, 12, 22));
    });

    test('refused on the first page: plain error, no second read', () async {
      var calls = 0;
      answer((_) {
        calls++;
        throw tooEarly;
      });
      final cubit = build();
      await cubit.load(_draft());

      expect(calls, 1);
      expect(
        cubit.state,
        const ShoppingTripsError('shopping-delivery-too-early'),
      );
      expect(events.single.$2, {
        'error_code': 'shopping-delivery-too-early',
        'stage': 'load',
      });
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
