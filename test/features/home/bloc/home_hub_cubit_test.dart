import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/home/bloc/home_hub_cubit.dart';
import 'package:dony/features/home/domain/home_route.dart';
import 'package:dony/features/home/domain/search_mode.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAnalytics extends Mock implements AnalyticsService {}

void main() {
  late _MockAnalytics analytics;

  setUp(() {
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
  });

  HomeHubCubit build({SearchMode mode = SearchMode.trips}) =>
      HomeHubCubit(analytics, initialMode: mode);

  void expectEvent(String event, Map<String, Object> properties) => verify(
    () => analytics.logEvent(
      event,
      properties: {...properties, 'experience': 'test'},
    ),
  ).called(1);

  test('commence sur le mode donné', () {
    expect(build().state.mode, SearchMode.trips);
    expect(build(mode: SearchMode.parcels).state.mode, SearchMode.parcels);
  });

  test('setMode change le mode et le mesure', () {
    final cubit = build()..setMode(SearchMode.parcels);

    expect(cubit.state, const HomeHubState(mode: SearchMode.parcels));
    expectEvent(AnalyticsEvents.homeSearchModeChanged, {
      'mode': 'parcels',
      'source': 'hub',
    });
  });

  test('setMode sur le mode courant ne fait rien', () {
    build().setMode(SearchMode.trips);

    verifyNever(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    );
  });

  test('serviceTapped porte le service, la source, soon et le mode', () {
    build().serviceTapped('shopping', source: 'row', soon: true);

    expectEvent(AnalyticsEvents.homeHubServiceTapped, {
      'service': 'shopping',
      'source': 'row',
      'soon': true,
      'mode': 'trips',
    });
  });

  test('allServicesOpened porte le mode', () {
    build(mode: SearchMode.parcels).allServicesOpened();

    expectEvent(AnalyticsEvents.homeHubAllServicesOpened, {'mode': 'parcels'});
  });

  test('actionsShown ne part qu une fois par écran', () {
    build()
      ..actionsShown(requests: 2, negotiations: 1)
      ..actionsShown(requests: 3, negotiations: 1);

    expectEvent(AnalyticsEvents.homeHubActionsShown, {
      'count': 3,
      'requests': 2,
      'negotiations': 1,
    });
  });

  test('actionTapped, resultsSeeAll et offerTapped', () {
    build()
      ..actionTapped('requests', 2)
      ..resultsSeeAll(count: 14, source: 'button')
      ..offerTapped('referral');

    expectEvent(AnalyticsEvents.homeHubActionTapped, {
      'action': 'requests',
      'count': 2,
    });
    expectEvent(AnalyticsEvents.homeHubResultsSeeAll, {
      'mode': 'trips',
      'count': 14,
      'source': 'button',
    });
    expectEvent(AnalyticsEvents.homeHubOfferTapped, {'offer': 'referral'});
  });

  test('cardOpened porte le mode et la position', () {
    build().cardOpened(2);

    expectEvent(AnalyticsEvents.homeHubCardOpened, {
      'mode': 'trips',
      'position': 2,
    });
  });

  test('carouselSwiped : une fois par mode', () {
    final cubit = build()
      ..carouselSwiped()
      ..carouselSwiped();
    expectEvent(AnalyticsEvents.homeHubCarouselSwiped, {'mode': 'trips'});

    cubit
      ..setMode(SearchMode.parcels)
      ..carouselSwiped();
    expectEvent(AnalyticsEvents.homeHubCarouselSwiped, {'mode': 'parcels'});

    // Revenir sur un mode déjà mesuré ne remesure rien.
    cubit
      ..setMode(SearchMode.trips)
      ..carouselSwiped();
    verifyNever(
      () => analytics.logEvent(
        AnalyticsEvents.homeHubCarouselSwiped,
        properties: any(named: 'properties'),
      ),
    );
  });

  group('route de l accueil', () {
    HomeRoute route(String from, String to, HomeRouteSource source) =>
        HomeRoute(departureCity: from, arrivalCity: to, source: source);

    void verifyNoMoreShown() => verifyNever(
      () => analytics.logEvent(
        AnalyticsEvents.homeRouteShown,
        properties: any(named: 'properties'),
      ),
    );

    test('routeShown : une fois par mode et par route, sans ville ; '
        'alert_active seulement sans résultat', () {
      final paris = route('Paris', 'Abidjan', HomeRouteSource.request);
      final cubit = build()
        ..routeShown(paris, count: 5, alertActive: false)
        ..routeShown(paris, count: 6, alertActive: true)
        // Même route venue d'une autre source, écrite autrement.
        ..routeShown(
          route(' paris', 'ABIDJAN', HomeRouteSource.recent),
          count: 5,
          alertActive: false,
        );
      expectEvent(AnalyticsEvents.homeRouteShown, {
        'mode': 'trips',
        'source': 'request',
        'count': 5,
      });

      cubit.routeShown(
        route('Lyon', 'Dakar', HomeRouteSource.alert),
        count: 0,
        alertActive: true,
      );
      expectEvent(AnalyticsEvents.homeRouteShown, {
        'mode': 'trips',
        'source': 'alert',
        'count': 0,
        'alert_active': true,
      });

      cubit
        ..setMode(SearchMode.parcels)
        ..routeShown(paris, count: 2, alertActive: false);
      expectEvent(AnalyticsEvents.homeRouteShown, {
        'mode': 'parcels',
        'source': 'request',
        'count': 2,
      });

      cubit
        ..setMode(SearchMode.trips)
        ..routeShown(paris, count: 5, alertActive: false);
      verifyNoMoreShown();
    });

    test('routeRowOpened : position, et route ou alternative', () {
      build()
        ..routeRowOpened(2)
        ..routeRowOpened(0, alternative: true);

      expectEvent(AnalyticsEvents.homeRouteRowOpened, {
        'mode': 'trips',
        'position': 2,
        'kind': 'route',
      });
      expectEvent(AnalyticsEvents.homeRouteRowOpened, {
        'mode': 'trips',
        'position': 0,
        'kind': 'alternative',
      });
    });

    test('routeSeeAll, routeChanged et routeAlertCreated', () {
      build(mode: SearchMode.parcels)
        ..routeSeeAll(5)
        ..routeChanged(HomeRouteSource.alert)
        ..routeAlertCreated();

      expectEvent(AnalyticsEvents.homeRouteSeeAll, {
        'mode': 'parcels',
        'count': 5,
      });
      expectEvent(AnalyticsEvents.homeRouteChanged, {
        'mode': 'parcels',
        'source': 'alert',
      });
      expectEvent(AnalyticsEvents.homeRouteAlertCreated, {'mode': 'parcels'});
    });
  });

  test('copyWith garde le mode sans argument', () {
    const state = HomeHubState(mode: SearchMode.parcels);

    expect(state.copyWith(), state);
  });
}
