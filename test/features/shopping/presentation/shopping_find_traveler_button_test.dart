import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/home/domain/home_search_filters.dart';
import 'package:dony/features/matching/data/models/transport_mode.dart';
import 'package:dony/features/shopping/bloc/shopping_site_cubit.dart';
import 'package:dony/features/shopping/domain/shopping_cart_draft.dart';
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
final _cart = Uri.parse('https://www.zara.com/fr/panier?session=secret');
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

  tearDown(ShoppingCartDraftStore.clear);

  /// Monte le bouton sur un faux site. [readPage] : lecture de l'adresse de
  /// la page affichée (celle du contrôleur du site, en vrai).
  Future<void> pump(
    WidgetTester tester, {
    required Future<Uri?> Function() readPage,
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
                    readPage: readPage,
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

  testWidgets('lit l adresse de la page, pose le brouillon (lien sans ses '
      'paramètres), ouvre la recherche des trajets en avion', (tester) async {
    await pump(tester, readPage: () async => _cart);

    expect(find.text('Trouver un voyageur'), findsOneWidget);
    await tester.tap(_button);
    await tester.pumpAndSettle();

    final draft = ShoppingCartDraftStore.current!;
    expect(draft.merchantCode, 'zara');
    expect(draft.merchantName, 'Zara');
    expect(draft.cartUrl, Uri.parse('https://www.zara.com/fr/panier'));

    expect(location, kShoppingFindTravelerRoute);
    final filters = searchExtra! as HomeSearchFilters;
    expect(filters.transportMode, TransportMode.plane);
    expect(filters.departureCity, isNull);
    expect(filters.arrivalCity, isNull);
  });

  testWidgets('mesure : le code de la boutique seulement, jamais l adresse', (
    tester,
  ) async {
    await pump(tester, readPage: () async => _cart);
    await tester.tap(_button);
    await tester.pumpAndSettle();

    final props = emitted().single;
    expect(props, {'merchant': 'zara'});
    for (final value in props.values) {
      for (final leak in ['http', 'zara.com', 'panier', 'secret']) {
        expect('$value', isNot(contains(leak)));
      }
    }
  });

  // Plus de repli sur l'adresse de départ (revue finale du lot 2, I2) : une
  // page d'accueil n'est pas un panier, le brouillon part sans lien.
  testWidgets('page illisible : brouillon sans lien, jamais l adresse de '
      'départ', (tester) async {
    await pump(tester, readPage: () async => null);
    await tester.tap(_button);
    await tester.pumpAndSettle();
    final draft = ShoppingCartDraftStore.current!;
    expect(draft.cartUrl, isNull);
    expect(draft.merchantCode, 'zara');
    expect(location, kShoppingFindTravelerRoute);
  });

  testWidgets('page non https : brouillon sans lien', (tester) async {
    await pump(
      tester,
      readPage: () async => Uri.parse('http://www.zara.com/fr/panier'),
    );
    await tester.tap(_button);
    await tester.pumpAndSettle();
    expect(ShoppingCartDraftStore.current!.cartUrl, isNull);
  });

  testWidgets('lecture en échec : brouillon sans lien, la recherche s ouvre', (
    tester,
  ) async {
    await pump(tester, readPage: () async => throw StateError('WebView'));
    await tester.tap(_button);
    await tester.pumpAndSettle();
    expect(ShoppingCartDraftStore.current!.cartUrl, isNull);
    expect(location, kShoppingFindTravelerRoute);
  });

  testWidgets('page de départ de la boutique (avec paramètres) : brouillon '
      'sans lien', (tester) async {
    await pump(
      tester,
      readPage: () async => Uri.parse('https://www.zara.com/fr/?utm=app'),
    );
    await tester.tap(_button);
    await tester.pumpAndSettle();
    expect(ShoppingCartDraftStore.current!.cartUrl, isNull);
  });

  testWidgets('autre site : brouillon sans boutique, mesure sans propriété', (
    tester,
  ) async {
    final other = Uri.parse('https://shop.example.com/robe?token=secret');
    await pump(
      tester,
      readPage: () async => other,
      merchantCode: null,
      merchantName: null,
      startUrl: other,
    );
    await tester.tap(_button);
    await tester.pumpAndSettle();

    final draft = ShoppingCartDraftStore.current!;
    expect(draft.merchantCode, isNull);
    expect(draft.merchantName, isNull);
    // Page de départ du site : aucun lien.
    expect(draft.cartUrl, isNull);
    expect(emitted().single, isEmpty);
  });

  testWidgets('double appui pendant la lecture : un seul brouillon, une '
      'seule mesure', (tester) async {
    final read = Completer<Uri?>();
    var reads = 0;
    await pump(
      tester,
      readPage: () {
        reads++;
        return read.future;
      },
    );
    await tester.tap(_button);
    await tester.pump();
    await tester.tap(_button);
    await tester.pump();
    read.complete(_cart);
    await tester.pumpAndSettle();

    expect(reads, 1);
    expect(emitted(), hasLength(1));
    expect(location, kShoppingFindTravelerRoute);
  });

  group('360 dp', () {
    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets('${locale.languageCode} : libellé sur une ligne, à sa '
          'taille', (tester) async {
        await pump(
          tester,
          readPage: () async => _cart,
          locale: locale,
          width: 360,
        );
        expect(tester.takeException(), isNull);
        expectDonyButtonLabelsFit(
          tester,
          find.byType(ShoppingFindTravelerButton),
        );
      });
    }
  });
}
