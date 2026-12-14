import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/shopping/bloc/shopping_home_cubit.dart';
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

  List<Map<String, Object>?> logged(String event) => verify(
    () =>
        analytics.logEvent(event, properties: captureAny(named: 'properties')),
  ).captured.cast<Map<String, Object>?>();

  test('état initial : aucune recherche, toutes les catégories', () {
    final cubit = ShoppingHomeCubit(analytics);
    expect(cubit.state, const ShoppingHomeState());
    expect(cubit.state.query, '');
    expect(cubit.state.category, isNull);
  });

  test('opened : shopping_opened une seule fois, sans propriété', () {
    ShoppingHomeCubit(analytics)
      ..opened()
      ..opened();

    verify(() => analytics.logEvent(AnalyticsEvents.shoppingOpened)).called(1);
  });

  blocTest<ShoppingHomeCubit, ShoppingHomeState>(
    'recherche et catégorie',
    build: () => ShoppingHomeCubit(analytics),
    act: (c) => c
      ..queryChanged('zar')
      ..categorySelected('fashion')
      ..categorySelected(null)
      ..queryChanged(''),
    expect: () => const [
      ShoppingHomeState(query: 'zar'),
      ShoppingHomeState(query: 'zar', category: 'fashion'),
      ShoppingHomeState(query: 'zar'),
      ShoppingHomeState(),
    ],
  );

  blocTest<ShoppingHomeCubit, ShoppingHomeState>(
    'même valeur : aucun nouvel état',
    build: () => ShoppingHomeCubit(analytics),
    act: (c) => c
      ..queryChanged('')
      ..categorySelected(null),
    expect: () => const <ShoppingHomeState>[],
  );

  blocTest<ShoppingHomeCubit, ShoppingHomeState>(
    'frappe caractère par caractère : raison cachée ; envoi : visible, '
    'gardée au changement de catégorie ; frappe suivante : cachée',
    build: () => ShoppingHomeCubit(analytics),
    act: (c) => c
      ..queryChanged('h')
      ..queryChanged('ht')
      ..querySubmitted()
      ..querySubmitted()
      ..categorySelected('fashion')
      ..queryChanged('htt'),
    expect: () => const [
      ShoppingHomeState(query: 'h'),
      ShoppingHomeState(query: 'ht'),
      ShoppingHomeState(query: 'ht', linkIssueVisible: true),
      ShoppingHomeState(
        query: 'ht',
        category: 'fashion',
        linkIssueVisible: true,
      ),
      ShoppingHomeState(query: 'htt', category: 'fashion'),
    ],
  );

  blocTest<ShoppingHomeCubit, ShoppingHomeState>(
    'collage : au moins 8 caractères d un coup, raison visible aussitôt',
    build: () => ShoppingHomeCubit(analytics),
    act: (c) => c
      ..queryChanged('http://x.com')
      ..queryChanged('http://x.co'),
    expect: () => const [
      ShoppingHomeState(query: 'http://x.com', linkIssueVisible: true),
      ShoppingHomeState(query: 'http://x.co'),
    ],
  );

  blocTest<ShoppingHomeCubit, ShoppingHomeState>(
    '7 caractères d un coup : pas un collage',
    build: () => ShoppingHomeCubit(analytics),
    act: (c) => c
      ..queryChanged('a')
      ..queryChanged('a.bcdefg'),
    expect: () => const [
      ShoppingHomeState(query: 'a'),
      ShoppingHomeState(query: 'a.bcdefg'),
    ],
  );

  test('seuil du collage : 8 caractères', () {
    expect(kShoppingPasteJump, 8);
  });

  group('siteOpened', () {
    test('boutique de la vitrine : son code et la source', () {
      ShoppingHomeCubit(
        analytics,
      ).siteOpened(source: ShoppingSiteSource.merchant, merchantCode: 'zara');

      expect(logged(AnalyticsEvents.shoppingMerchantOpened), [
        {'merchant': 'zara', 'source': 'merchant'},
      ]);
    });

    test('boutique ajoutée par le back : son code reste mesuré', () {
      ShoppingHomeCubit(analytics).siteOpened(
        source: ShoppingSiteSource.merchant,
        merchantCode: 'la-redoute',
      );

      expect(logged(AnalyticsEvents.shoppingMerchantOpened), [
        {'merchant': 'la-redoute', 'source': 'merchant'},
      ]);
    });

    test('« Autre site » : jamais de boutique, d hôte ni d URL', () {
      ShoppingHomeCubit(
        analytics,
      ).siteOpened(source: ShoppingSiteSource.otherSite);

      final props = logged(AnalyticsEvents.shoppingMerchantOpened).single!;
      expect(props, {'source': 'other_site'});
    });

    test('lien collé dans la recherche : source search_link', () {
      ShoppingHomeCubit(analytics).siteOpened(
        source: ShoppingSiteSource.searchLink,
        merchantCode: 'amazon',
      );

      expect(logged(AnalyticsEvents.shoppingMerchantOpened), [
        {'merchant': 'amazon', 'source': 'search_link'},
      ]);
    });

    test('code qui ressemble à un hôte ou à une URL : jamais envoyé', () {
      for (final code in [
        'zara.com',
        'https://zara.com',
        'Zara Store',
        'a' * 41,
        '',
      ]) {
        ShoppingHomeCubit(
          analytics,
        ).siteOpened(source: ShoppingSiteSource.merchant, merchantCode: code);
      }

      final all = logged(AnalyticsEvents.shoppingMerchantOpened);
      expect(all, hasLength(5));
      for (final props in all) {
        expect(props, {'source': 'merchant'});
      }
    });
  });
}
