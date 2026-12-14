import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/home/domain/home_search_filters.dart';
import 'package:dony/features/matching/data/models/transport_mode.dart';
import 'package:dony/features/shopping/bloc/shopping_site_cubit.dart';
import 'package:dony/features/shopping/domain/shopping_cart_draft.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/presentation/shopping_find_traveler_button.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/button_label_fit.dart';

class _MockAnalytics extends Mock implements AnalyticsService {}

final _start = Uri.parse('https://www.zara.com/fr/');
final _button = find.byKey(const Key('shopping-find-traveler'));

void main() {
  late _MockAnalytics analytics;
  late Object? searchExtra;
  late String location;

  setUpAll(loadAppFonts);

  setUp(() {
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    searchExtra = null;
    location = '/site';
  });

  tearDown(() {
    ShoppingCartDraftStore.clear();
    ShoppingSelectionStore.clear();
  });

  ShoppingSelectionItem item(
    String id, {
    String key = 'zara',
    String? code = 'zara',
    String url = 'https://www.zara.com/fr/fr/robe-p1.html',
  }) => ShoppingSelectionItem(
    localId: id,
    merchantKey: key,
    merchantCode: code,
    merchantName: code == null ? key : 'Zara',
    name: 'Robe midi',
    priceAmount: 39.95,
    priceCurrency: 'EUR',
    productUrl: Uri.parse(url),
    imageSourceUrl: null,
    source: ShoppingItemSource.page,
    addedAt: DateTime(2026, 12, 14, 10),
  );

  /// Monte le bouton sur un faux site de la boutique [merchantKey].
  Future<void> pump(
    WidgetTester tester, {
    String merchantKey = 'zara',
    String? merchantCode = 'zara',
    String? merchantName = 'Zara',
    Uri? startUrl,
    Locale locale = AppL10n.fr,
    double width = 400,
  }) async {
    tester.view.physicalSize = Size(width * 3, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final cubit = ShoppingSiteCubit(analytics, ShoppingSiteBannerMemory())
      ..opened(
        merchantCode: merchantCode,
        startUrl: startUrl ?? _start,
        withParcel: false,
      );
    addTearDown(cubit.close);
    final router = GoRouter(
      initialLocation: '/site',
      routes: [
        GoRoute(
          path: '/site',
          builder: (_, _) => BlocProvider<ShoppingSiteCubit>.value(
            value: cubit,
            child: Scaffold(
              body: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.all(DonySpacing.base),
                  child: ShoppingFindTravelerButton(
                    merchantKey: merchantKey,
                    merchantName: merchantName,
                  ),
                ),
              ),
            ),
          ),
        ),
        GoRoute(
          path: kShoppingFindTravelerRoute,
          builder: (_, state) {
            searchExtra = state.extra;
            location = state.uri.path;
            return const Scaffold(body: Text('Recherche'));
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    );
    await tester.pump();
  }

  List<Map<String, Object>> emitted() => verify(
    () => analytics.logEvent(
      AnalyticsEvents.shoppingFindTravelerTapped,
      properties: captureAny(named: 'properties'),
    ),
  ).captured.cast<Map<String, Object>>();

  testWidgets('ne lit plus la page : brouillon avec les articles de la '
      'boutique du site, recherche des trajets en avion', (tester) async {
    ShoppingSelectionStore.add(item('a'));
    ShoppingSelectionStore.add(
      item(
        'b',
        key: 'amazon',
        code: 'amazon',
        url: 'https://www.amazon.fr/dp/B0C1ABCD23',
      ),
    );
    await pump(tester);

    expect(find.text('Trouver un voyageur'), findsOneWidget);
    await tester.tap(_button);
    await tester.pumpAndSettle();

    final draft = ShoppingCartDraftStore.current!;
    expect(draft.merchantKey, 'zara');
    expect(draft.merchantCode, 'zara');
    expect(draft.merchantName, 'Zara');
    expect(draft.items.map((i) => i.localId), ['a']);

    expect(location, kShoppingFindTravelerRoute);
    final filters = searchExtra! as HomeSearchFilters;
    expect(filters.transportMode, TransportMode.plane);
    expect(filters.departureCity, isNull);
    expect(filters.arrivalCity, isNull);
  });

  testWidgets('sans article : la recherche s ouvre quand même (capture du '
      'panier en secours)', (tester) async {
    await pump(tester);
    await tester.tap(_button);
    await tester.pumpAndSettle();
    expect(ShoppingCartDraftStore.current!.items, isEmpty);
    expect(location, kShoppingFindTravelerRoute);
  });

  testWidgets('mesure : le code de la boutique et le nombre d articles, '
      'jamais une adresse', (tester) async {
    ShoppingSelectionStore.add(item('a'));
    await pump(tester);
    await tester.tap(_button);
    await tester.pumpAndSettle();

    final props = emitted().single;
    expect(props, {'merchant': 'zara', 'items': 1});
    for (final value in props.values) {
      for (final leak in ['http', 'zara.com', 'robe']) {
        expect('$value', isNot(contains(leak)));
      }
    }
  });

  testWidgets('autre site : brouillon sans boutique, mesure sans l hôte', (
    tester,
  ) async {
    final other = Uri.parse('https://shop.example.com/robe?token=secret');
    ShoppingSelectionStore.add(
      item(
        'x',
        key: 'shop.example.com',
        code: null,
        url: 'https://shop.example.com/robe',
      ),
    );
    await pump(
      tester,
      merchantKey: 'shop.example.com',
      merchantCode: null,
      merchantName: null,
      startUrl: other,
    );
    await tester.tap(_button);
    await tester.pumpAndSettle();

    final draft = ShoppingCartDraftStore.current!;
    expect(draft.merchantCode, isNull);
    expect(draft.merchantName, isNull);
    expect(draft.items, hasLength(1));
    expect(emitted().single, {'items': 1});
  });

  testWidgets('double appui : un seul brouillon, une seule mesure', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(_button);
    await tester.tap(_button, warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(emitted(), hasLength(1));
    expect(location, kShoppingFindTravelerRoute);
  });

  group('360 dp', () {
    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets('${locale.languageCode} : libellé sur une ligne, à sa '
          'taille', (tester) async {
        await pump(tester, locale: locale, width: 360);
        expect(tester.takeException(), isNull);
        expectDonyButtonLabelsFit(
          tester,
          find.byType(ShoppingFindTravelerButton),
        );
      });
    }
  });
}
