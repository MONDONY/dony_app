import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/home/bloc/home_hub_cubit.dart';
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

  test('copyWith garde le mode sans argument', () {
    const state = HomeHubState(mode: SearchMode.parcels);

    expect(state.copyWith(), state);
  });
}
