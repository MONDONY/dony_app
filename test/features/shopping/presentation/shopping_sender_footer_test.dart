import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/services/external_url_launcher.dart';
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/bloc/bid_state.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:dony/features/shopping/presentation/shopping_sender_footer.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/recording_url_launcher.dart';
import '../../../helpers/shopping_fiche_test_helpers.dart';

class _MockBidBloc extends MockBloc<BidEvent, BidState> implements BidBloc {}

final _shop = find.byKey(const Key('shopping-footer-shop'));

final _item = shoppingTestItem(productUrl: 'https://boutique.example/p/9?x=1');

/// Adresse IP : refusée par la vitrine (`parseShoppingSiteUrl`).
final _unsafeItem = shoppingTestItem(productUrl: 'https://192.168.1.10/p/9');

/// Achat en ligne accepté, sans commande, chez [merchantCode].
BidModel _bid({
  String? merchantCode = 'zara',
  String merchantName = 'Zara',
  String? cartUrl,
  List<ShoppingItem> items = const [],
  ShoppingState state = ShoppingState.consented,
}) => shoppingTestBid(
  shopping: shoppingTestView(
    merchantCode: merchantCode,
    merchantName: merchantName,
    cartUrl: cartUrl,
    items: items,
    state: state,
  ),
);

void main() {
  setUpAll(() => registerFallbackValue(BidDetailRequested('x')));
  setUp(() => setShoppingConfig(const ShoppingConfig(enabled: true)));
  tearDown(resetShoppingFlagForTest);

  // Cas complets (autre site, adresses dangereuses) :
  // `domain/shopping_site_targets_test.dart`.
  group('shoppingSiteArgsForParcel : le site dans l app seulement pour une '
      'adresse vérifiée', () {
    test('boutique de la vitrine sans panier : son site, avec le colis', () {
      expect(
        shoppingSiteArgsForParcel(_bid()),
        ShoppingSiteArgs(
          merchantCode: 'zara',
          startUrl: Uri.parse('https://www.zara.com/fr/'),
          bidId: 'bid-shop-1',
        ),
      );
    });

    // Le lien du panier n'est plus lu (lot 2b : il menait à l'accueil du
    // site) : le site connu de la boutique s'ouvre, jamais le lien servi.
    test('lien du panier servi : ignoré, site connu de la boutique', () {
      expect(
        shoppingSiteArgsForParcel(
          _bid(cartUrl: 'https://www.zara.com/fr/panier?id=42'),
        )?.startUrl,
        Uri.parse('https://www.zara.com/fr/'),
      );
    });

    test('identifiants dans le lien servi : jamais lu, site connu de la '
        'boutique', () {
      for (final link in [
        'https://user:secret@www.zara.com/fr/panier',
        'https://@www.zara.com/fr/panier',
      ]) {
        expect(
          shoppingSiteArgsForParcel(_bid(cartUrl: link))?.startUrl,
          Uri.parse('https://www.zara.com/fr/'),
          reason: link,
        );
      }
    });

    final refused = <String, BidModel>{
      'boutique hors vitrine (nom libre), sans article': _bid(
        merchantCode: null,
        merchantName: 'Ma Boutique',
        cartUrl: 'https://ma-boutique.example.com/panier',
      ),
      'code inconnu de la vitrine, sans article': _bid(
        merchantCode: 'decathlon',
        merchantName: 'Decathlon',
        cartUrl: 'https://www.decathlon.fr/panier',
      ),
      'colis reporté (la carte ne le propose pas)': _bid(
        state: ShoppingState.deferred,
      ),
      'commande déjà enregistrée': shoppingTestBid(
        shopping: shoppingTestView(orders: [shoppingTestOrder()]),
      ),
      'colis ordinaire': shoppingTestBid(parcelKind: 'STANDARD'),
    };
    for (final MapEntry(key: name, value: bid) in refused.entries) {
      test('$name : navigateur externe', () {
        expect(shoppingSiteArgsForParcel(bid), isNull);
      });
    }

    test('drapeau éteint : navigateur externe', () {
      resetShoppingFlagForTest();
      expect(shoppingSiteArgsForParcel(_bid()), isNull);
    });
  });

  group('« Commander chez »', () {
    late RecordingUrlLauncher platform;
    late _MockBidBloc bids;
    Object? siteExtra;

    /// Pages du site ouvertes (une par `push`, pas par reconstruction).
    var sitePushes = 0;

    setUp(() {
      platform = RecordingUrlLauncher();
      bids = _MockBidBloc();
      whenListen<BidState>(
        bids,
        const Stream.empty(),
        initialState: BidInitial(),
      );
      when(() => bids.isClosed).thenReturn(false);
      siteExtra = null;
      sitePushes = 0;
    });

    late GoRouter router;

    Future<void> pump(
      WidgetTester tester,
      BidModel bid, {
      String initialLocation = '/bid',
    }) async {
      router = GoRouter(
        initialLocation: initialLocation,
        routes: [
          GoRoute(path: '/host', builder: (_, _) => const Text('hôte')),
          GoRoute(
            path: '/bid',
            builder: (_, _) => Scaffold(
              body: BlocProvider<BidBloc>.value(
                value: bids,
                child: Center(
                  child: ShoppingSenderFooter(
                    bid: bid,
                    launcher: ExternalUrlLauncher(launcher: platform),
                  ),
                ),
              ),
            ),
          ),
          GoRoute(
            path: kShoppingSiteRoute,
            builder: (context, state) {
              siteExtra = state.extra;
              return _SitePage(onCreated: () => sitePushes++);
            },
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: router,
          theme: AppTheme.light(),
          locale: AppL10n.fr,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('boutique connue : le site s ouvre dans l app avec le colis, '
        'jamais le navigateur', (tester) async {
      await pump(tester, _bid());
      expect(find.text('Commander chez Zara'), findsOneWidget);

      await tester.tap(_shop);
      await tester.pumpAndSettle();

      expect(find.text('site'), findsOneWidget);
      expect(
        siteExtra,
        ShoppingSiteArgs(
          merchantCode: 'zara',
          startUrl: Uri.parse('https://www.zara.com/fr/'),
          bidId: 'bid-shop-1',
        ),
      );
      expect(platform.urls, isEmpty);
    });

    testWidgets('retour du site : la fiche du colis est relue', (tester) async {
      await pump(tester, _bid());
      await tester.tap(_shop);
      await tester.pumpAndSettle();
      verifyNever(() => bids.add(any()));

      await tester.tap(find.text('site'));
      await tester.pumpAndSettle();

      final event =
          verify(() => bids.add(captureAny())).captured.single
              as BidDetailExternalChangeDetected;
      expect(event.bidId, 'bid-shop-1');
      expect(event.push, isNull);
    });

    testWidgets('icône de boutique pour le site dans l app, de lien externe '
        'pour le navigateur', (tester) async {
      await pump(tester, _bid());
      expect(tester.widget<DonyButton>(_shop).iconAsset, 'store');

      await pump(tester, _bid(merchantCode: null, items: [_item]));
      expect(tester.widget<DonyButton>(_shop).iconAsset, 'store');

      await pump(tester, _bid(merchantCode: null, items: [_unsafeItem]));
      expect(tester.widget<DonyButton>(_shop).iconAsset, 'external-link');
    });

    testWidgets('double appui : une seule page du site, un seul retour', (
      tester,
    ) async {
      await pump(tester, _bid());
      await tester.tap(_shop);
      await tester.tap(_shop, warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(sitePushes, 1);
      await tester.tap(find.text('site'));
      await tester.pumpAndSettle();
      expect(find.text('site'), findsNothing);
      expect(find.text('Commander chez Zara'), findsOneWidget);
      verify(() => bids.add(any())).called(1);
    });

    /// « Ma sélection » du site remplace l'écran du site par celui d'une
    /// autre boutique : le `push` d'origine ne se termine alors jamais.
    Future<void> switchShop(WidgetTester tester) async {
      unawaited(
        router.pushReplacement<void>(
          kShoppingSiteRoute,
          extra: ShoppingSiteArgs(
            merchantCode: 'shein',
            startUrl: Uri.parse('https://fr.shein.com/'),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('boutique changée depuis le site : au retour, la fiche est '
        'relue une fois et le bouton rouvre le site', (tester) async {
      await pump(tester, _bid());
      await tester.tap(_shop);
      await tester.pumpAndSettle();
      await switchShop(tester);
      verifyNever(() => bids.add(any()));

      await tester.tap(find.text('site'));
      await tester.pumpAndSettle();
      final event =
          verify(() => bids.add(captureAny())).captured.single
              as BidDetailExternalChangeDetected;
      expect(event.bidId, 'bid-shop-1');

      sitePushes = 0;
      await tester.tap(_shop);
      await tester.pumpAndSettle();
      expect(sitePushes, 1);
      expect((siteExtra! as ShoppingSiteArgs).merchantCode, 'zara');
    });

    // Dans l'app, la fiche est poussée (Mes colis, « En cours »).
    testWidgets('fiche elle-même poussée : même retour', (tester) async {
      await pump(tester, _bid(), initialLocation: '/host');
      unawaited(router.push<void>('/bid'));
      await tester.pumpAndSettle();
      await tester.tap(_shop);
      await tester.pumpAndSettle();
      await switchShop(tester);

      await tester.tap(find.text('site'));
      await tester.pumpAndSettle();
      verify(() => bids.add(any())).called(1);
      await tester.tap(_shop);
      await tester.pumpAndSettle();
      expect(find.text('site'), findsOneWidget);
    });

    testWidgets('retour d un autre écran : la fiche n est pas relue ici', (
      tester,
    ) async {
      await pump(tester, _bid());
      unawaited(router.push<void>('/host'));
      await tester.pumpAndSettle();
      router.pop();
      await tester.pumpAndSettle();
      verifyNever(() => bids.add(any()));
    });

    testWidgets('navigateur qui ne s ouvre pas : le bouton sert encore', (
      tester,
    ) async {
      platform.result = false;
      await pump(tester, _bid(merchantCode: null, items: [_unsafeItem]));
      await tester.tap(_shop);
      await tester.pumpAndSettle();
      await tester.tap(_shop);
      await tester.pumpAndSettle();
      expect(platform.urls, hasLength(2));
      await tester.pump(const Duration(seconds: 6));
    });

    testWidgets('fiche fermée pendant la visite du site : rien n est envoyé '
        'au bloc fermé', (tester) async {
      await pump(tester, _bid());
      await tester.tap(_shop);
      await tester.pumpAndSettle();
      when(() => bids.isClosed).thenReturn(true);

      await tester.tap(find.text('site'));
      await tester.pumpAndSettle();
      verifyNever(() => bids.add(any()));
    });

    testWidgets('boutique hors vitrine : dans l app, sur l origine du premier '
        'article, avec le colis et sans code de boutique', (tester) async {
      await pump(tester, _bid(merchantCode: null, items: [_item]));
      await tester.tap(_shop);
      await tester.pumpAndSettle();

      expect(
        siteExtra,
        ShoppingSiteArgs(
          startUrl: Uri.parse('https://boutique.example/'),
          bidId: 'bid-shop-1',
        ),
      );
      expect(platform.urls, isEmpty);
    });

    testWidgets('boutique hors vitrine, adresse refusée par la vitrine : '
        'navigateur externe, comme avant', (tester) async {
      await pump(tester, _bid(merchantCode: null, items: [_unsafeItem]));
      await tester.tap(_shop);
      await tester.pumpAndSettle();

      expect(siteExtra, isNull);
      expect(platform.urls, ['https://192.168.1.10/']);
    });

    testWidgets('boutique hors vitrine, drapeau éteint : navigateur '
        'externe', (tester) async {
      resetShoppingFlagForTest();
      await pump(tester, _bid(merchantCode: null, items: [_item]));
      await tester.tap(_shop);
      await tester.pumpAndSettle();

      expect(siteExtra, isNull);
      expect(platform.urls, ['https://boutique.example/']);
    });

    testWidgets('lien à identifiants : jamais ouvert, ni dans l app ni dans '
        'le navigateur ; le site connu de la boutique s ouvre', (tester) async {
      await pump(
        tester,
        _bid(cartUrl: 'https://user:secret@www.zara.com/fr/panier'),
      );
      await tester.tap(_shop);
      await tester.pumpAndSettle();

      expect(
        (siteExtra! as ShoppingSiteArgs).startUrl,
        Uri.parse('https://www.zara.com/fr/'),
      );
      expect(platform.urls, isEmpty);
    });

    testWidgets('drapeau éteint : navigateur externe', (tester) async {
      resetShoppingFlagForTest();
      await pump(tester, _bid());
      await tester.tap(_shop);
      await tester.pumpAndSettle();

      expect(siteExtra, isNull);
      expect(platform.urls, ['https://www.zara.com/fr/']);
    });
  });
}

/// Page du site factice : compte ses créations (une par ouverture de la
/// route), la croix la referme.
class _SitePage extends StatefulWidget {
  const _SitePage({required this.onCreated});

  final VoidCallback onCreated;

  @override
  State<_SitePage> createState() => _SitePageState();
}

class _SitePageState extends State<_SitePage> {
  @override
  void initState() {
    super.initState();
    widget.onCreated();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: TextButton(onPressed: () => context.pop(), child: const Text('site')),
  );
}
