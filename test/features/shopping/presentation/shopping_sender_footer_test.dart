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

/// Achat en ligne accepté, sans commande, chez [merchantCode].
BidModel _bid({
  String? merchantCode = 'zara',
  String merchantName = 'Zara',
  String? cartUrl,
  ShoppingState state = ShoppingState.consented,
}) => shoppingTestBid(
  shopping: shoppingTestView(
    merchantCode: merchantCode,
    merchantName: merchantName,
    cartUrl: cartUrl,
    state: state,
  ),
);

void main() {
  setUpAll(() => registerFallbackValue(BidDetailRequested('x')));
  setUp(() => setShoppingConfig(const ShoppingConfig(enabled: true)));
  tearDown(resetShoppingFlagForTest);

  group('shoppingSiteArgsForParcel : la vitrine seulement pour une boutique '
      'connue et une adresse vérifiée', () {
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

    test('lien du panier https vérifié : le panier', () {
      expect(
        shoppingSiteArgsForParcel(
          _bid(cartUrl: 'https://www.zara.com/fr/panier?id=42'),
        )?.startUrl,
        Uri.parse('https://www.zara.com/fr/panier?id=42'),
      );
    });

    // Un lien à identifiants n'est plus un lien de panier recevable
    // (`isValidShoppingCartUrl`, revue finale du lot 2) : il est écarté, le
    // site connu de la boutique s'ouvre à sa place, jamais `user:secret@`.
    test('identifiants dans le lien : lien écarté, site connu de la '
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
      'boutique hors vitrine (nom libre)': _bid(
        merchantCode: null,
        merchantName: 'Ma Boutique',
        cartUrl: 'https://ma-boutique.example.com/panier',
      ),
      'code inconnu de la vitrine': _bid(
        merchantCode: 'decathlon',
        merchantName: 'Decathlon',
        cartUrl: 'https://www.decathlon.fr/panier',
      ),
      'adresse IP': _bid(cartUrl: 'https://192.168.1.10/panier'),
      'fragment': _bid(cartUrl: 'https://www.zara.com/fr/panier#etape'),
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

    Future<void> pump(WidgetTester tester, BidModel bid) async {
      final router = GoRouter(
        initialLocation: '/bid',
        routes: [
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

    testWidgets('icône de boutique pour la vitrine, de lien externe pour le '
        'navigateur', (tester) async {
      await pump(tester, _bid());
      expect(tester.widget<DonyButton>(_shop).iconAsset, 'store');

      await pump(tester, _bid(cartUrl: 'https://www.zara.com/fr/panier#etape'));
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

    testWidgets('lien non vérifié : navigateur externe, jamais la vitrine', (
      tester,
    ) async {
      await pump(tester, _bid(cartUrl: 'https://www.zara.com/fr/panier#etape'));
      await tester.tap(_shop);
      await tester.pumpAndSettle();

      expect(siteExtra, isNull);
      expect(platform.urls, ['https://www.zara.com/fr/panier#etape']);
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
