// « Colis attendu chez vous » sur le trajet du voyageur : une carte par
// achat en ligne accepté (expéditeur, boutique, dernière commande, date,
// adresse choisie, lien de suivi https, « Je l'ai reçu »), rien sans colis,
// jamais le panier du client, adresse masquée du replay, FR et EN à 360 dp.
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/external_url_launcher.dart';
import 'package:dony/core/services/trip_bids_events_service.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/presentation/shopping_expected_parcel_card.dart';
import 'package:dony/features/shopping/presentation/shopping_reception_screen.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:dony/features/shopping/presentation/shopping_trip_block.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';
import 'package:posthog_flutter/posthog_flutter.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/shopping_fiche_test_helpers.dart';

class _MockLauncher extends Mock implements ExternalUrlLauncher {}

void main() {
  late _MockLauncher launcher;
  late List<({String location, Object? extra})> pushed;
  late ShoppingReceptionOutcome? outcome;

  setUpAll(() async {
    registerFallbackValue(Uri.parse('https://example.com'));
    await initializeDateFormatting('fr');
    await initializeDateFormatting('en');
    await loadAppFonts();
  });

  setUp(() async {
    launcher = _MockLauncher();
    when(() => launcher.open(any())).thenAnswer((_) async => true);
    pushed = [];
    outcome = null;
    DonySnackbar.clearDedup();
    await getIt.reset();
  });

  tearDown(() => getIt.reset());

  ShoppingOrder order(
    String id,
    String number, {
    String? trackingUrl,
    double amount = 40,
  }) => shoppingTestOrder(
    id: id,
    orderNumber: number,
    trackingUrl: trackingUrl,
    amount: amount,
  );

  BidModel parcel({
    String id = 'bid-shop-1',
    List<ShoppingOrder> orders = const [],
    ShoppingState state = ShoppingState.consented,
    ShoppingReceptionAddress? address = shoppingTestAddress,
    String? senderName = 'Awa Diop',
    String merchantName = 'Zara',
    DateTime? date,
    String? cartUrl,
  }) => shoppingTestBid(
    id: id,
    senderName: senderName,
    shopping: shoppingTestView(
      state: state,
      merchantName: merchantName,
      receptionAddress: address,
      orders: orders,
      expectedDeliveryDate: date,
      cartUrl: cartUrl,
    ),
  );

  Future<void> pump(
    WidgetTester tester,
    List<BidModel> bids, {
    Locale locale = AppL10n.fr,
    double textScale = 1,
    Size size = const Size(360, 1400),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: ShoppingTripBlock(bids: bids, launcher: launcher),
            ),
          ),
        ),
        GoRoute(
          path: kShoppingReceptionRoute,
          builder: (context, state) {
            pushed.add((location: state.uri.toString(), extra: state.extra));
            return Scaffold(
              body: TextButton(
                onPressed: () => context.pop(outcome),
                child: const Text('retour'),
              ),
            );
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        routerConfig: router,
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
  }

  Finder key(String k) => find.byKey(Key(k));

  group('affichage', () {
    testWidgets('aucun colis attendu : rien, aucune erreur', (tester) async {
      await pump(tester, const []);
      expect(key('shopping-trip-block'), findsNothing);
      expect(tester.getSize(find.byType(ShoppingTripBlock)).height, 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('seuls des colis hors périmètre : rien', (tester) async {
      await pump(tester, [
        shoppingTestBid(parcelKind: 'STANDARD', withShopping: false),
        parcel(state: ShoppingState.received),
        shoppingTestBid(status: 'PENDING'),
      ]);
      expect(key('shopping-trip-block'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('un colis : titre, expéditeur, boutique, commande, date', (
      tester,
    ) async {
      await pump(tester, [
        parcel(orders: [order('o1', 'ZR111'), order('o2', 'ZR48201937')]),
      ]);
      expect(key('shopping-trip-block'), findsOneWidget);
      expect(find.text('Colis attendu chez vous'), findsOneWidget);
      expect(find.text('Commande Zara'), findsOneWidget);
      expect(find.text('Expéditeur : Awa'), findsOneWidget);
      // Dernière commande seulement.
      expect(find.text('N° de commande ZR48201937'), findsOneWidget);
      expect(find.textContaining('ZR111'), findsNothing);
      expect(find.text('Attendu vers le 15 déc.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('adresse choisie par le voyageur, lignes par champ', (
      tester,
    ) async {
      await pump(tester, [parcel()]);
      final address = key('shopping-expected-address-bid-shop-1');
      expect(address, findsOneWidget);
      for (final line in [
        'Maison',
        '24 rue des Pyrénées',
        'Bât. B, 3e étage',
        '75020 Paris',
      ]) {
        expect(
          find.descendant(of: address, matching: find.text(line)),
          findsOneWidget,
          reason: line,
        );
      }
    });

    testWidgets('l’adresse est masquée du replay', (tester) async {
      await pump(tester, [parcel()]);
      expect(
        find.descendant(
          of: find.byType(PostHogMaskWidget),
          matching: key('shopping-expected-address-bid-shop-1'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('sans commande enregistrée : pas de numéro', (tester) async {
      await pump(tester, [parcel()]);
      expect(find.textContaining('N° de commande'), findsNothing);
      expect(find.text("Je l'ai reçu"), findsOneWidget);
    });

    testWidgets('sans prénom d’expéditeur ni boutique : pas de ligne vide', (
      tester,
    ) async {
      await pump(tester, [parcel(senderName: null, merchantName: '  ')]);
      expect(find.textContaining('Expéditeur'), findsNothing);
      expect(find.text('Achat en ligne'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('sans adresse servie : la ligne d’adresse manque', (
      tester,
    ) async {
      await pump(tester, [parcel(address: null)]);
      expect(key('shopping-expected-address-bid-shop-1'), findsNothing);
      expect(key('shopping-expected-receive-bid-shop-1'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('plusieurs colis : nombre au titre, triés par date', (
      tester,
    ) async {
      await pump(tester, [
        parcel(id: 'late', date: DateTime(2026, 12, 20), merchantName: 'Nike'),
        parcel(id: 'soon', date: DateTime(2026, 12, 14)),
      ]);
      expect(find.text('Colis attendus chez vous · 2'), findsOneWidget);
      expect(
        tester.getTopLeft(key('shopping-expected-card-soon')).dy,
        lessThan(tester.getTopLeft(key('shopping-expected-card-late')).dy),
      );
      expect(find.byType(ShoppingExpectedParcelCard), findsNWidgets(2));
    });

    testWidgets('jamais le panier ni sa capture du client', (tester) async {
      await pump(tester, [parcel(cartUrl: 'https://www.zara.com/fr/panier')]);
      expect(find.textContaining('anier'), findsNothing);
      expect(find.textContaining('zara.com'), findsNothing);
      expect(find.textContaining('apture'), findsNothing);
    });
  });

  group('lien de suivi', () {
    testWidgets('https : ligne et ouverture hors de l’app', (tester) async {
      await pump(tester, [
        parcel(
          orders: [
            order('o1', 'ZR1', trackingUrl: 'https://suivi.test/ancien'),
            order('o2', 'ZR2', trackingUrl: 'https://suivi.test/colis?id=2'),
          ],
        ),
      ]);
      final link = key('shopping-expected-tracking-bid-shop-1');
      expect(link, findsOneWidget);
      expect(find.text('Suivi du livreur'), findsOneWidget);
      await tester.tap(link);
      await tester.pump();
      verify(
        () => launcher.open(Uri.parse('https://suivi.test/colis?id=2')),
      ).called(1);
    });

    testWidgets('http : jamais affiché', (tester) async {
      await pump(tester, [
        parcel(
          orders: [order('o1', 'ZR1', trackingUrl: 'http://suivi.test/colis')],
        ),
      ]);
      expect(key('shopping-expected-tracking-bid-shop-1'), findsNothing);
      expect(find.text('Suivi du livreur'), findsNothing);
    });

    testWidgets('sans lien : pas de ligne', (tester) async {
      await pump(tester, [
        parcel(orders: [order('o1', 'ZR1')]),
      ]);
      expect(key('shopping-expected-tracking-bid-shop-1'), findsNothing);
    });

    testWidgets('ouverture refusée : message, aucune exception', (
      tester,
    ) async {
      when(() => launcher.open(any())).thenAnswer((_) async => false);
      await pump(tester, [
        parcel(
          orders: [order('o1', 'ZR1', trackingUrl: 'https://suivi.test/c')],
        ),
      ]);
      await tester.tap(key('shopping-expected-tracking-bid-shop-1'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Impossible d\'ouvrir le suivi.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('« Je l\'ai reçu »', () {
    testWidgets('ouvre la réception du colis avec la fiche en extra', (
      tester,
    ) async {
      final bid = parcel();
      await pump(tester, [bid]);
      await tester.tap(key('shopping-expected-receive-bid-shop-1'));
      await tester.pumpAndSettle();
      expect(pushed, hasLength(1));
      expect(pushed.single.location, '/bids/bid-shop-1/shopping/reception');
      expect(pushed.single.extra, same(bid));
    });

    testWidgets('réception enregistrée : le trajet est relu', (tester) async {
      final events = TripBidsEventsService();
      getIt.registerSingleton<TripBidsEventsService>(events);
      final changes = <String?>[];
      final sub = events.changes.listen(changes.add);
      addTearDown(sub.cancel);
      outcome = ShoppingReceptionDone(
        bid: parcel(state: ShoppingState.received),
        weightKg: 2,
        conform: true,
      );
      await pump(tester, [parcel()]);
      await tester.tap(key('shopping-expected-receive-bid-shop-1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('retour'));
      await tester.pumpAndSettle();
      expect(changes, ['ann-1']);
      expect(
        find.text('Réception confirmée : nous prévenons Awa.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('reçu plus lourd que prévu : la feuille de supplément, '
        'le trajet relu avant', (tester) async {
      final events = TripBidsEventsService();
      getIt.registerSingleton<TripBidsEventsService>(events);
      final changes = <String?>[];
      final sub = events.changes.listen(changes.add);
      addTearDown(sub.cancel);
      outcome = ShoppingReceptionDone(
        bid: shoppingTestBid(
          supplementRequestAllowed: true,
          shopping: shoppingTestView(
            state: ShoppingState.received,
            reception: const ShoppingReception(weightKg: 3.5, conform: true),
          ),
        ),
        weightKg: 3.5,
        conform: true,
      );
      await pump(tester, [parcel()]);
      await tester.tap(key('shopping-expected-receive-bid-shop-1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('retour'));
      await tester.pumpAndSettle();
      expect(changes, ['ann-1']);
      expect(find.text('Colis reçu'), findsOneWidget);
      await tester.tap(key('shopping-supplement-offer-later'));
      await tester.pumpAndSettle();
      expect(find.text('Colis reçu'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('colis changé entre-temps : le trajet est relu', (
      tester,
    ) async {
      final events = TripBidsEventsService();
      getIt.registerSingleton<TripBidsEventsService>(events);
      final changes = <String?>[];
      final sub = events.changes.listen(changes.add);
      addTearDown(sub.cancel);
      outcome = const ShoppingReceptionStale();
      await pump(tester, [parcel()]);
      await tester.tap(key('shopping-expected-receive-bid-shop-1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('retour'));
      await tester.pumpAndSettle();
      expect(changes, ['ann-1']);
    });

    testWidgets('retour sans résultat : rien ne change', (tester) async {
      final events = TripBidsEventsService();
      getIt.registerSingleton<TripBidsEventsService>(events);
      final changes = <String?>[];
      final sub = events.changes.listen(changes.add);
      addTearDown(sub.cancel);
      await pump(tester, [parcel()]);
      await tester.tap(key('shopping-expected-receive-bid-shop-1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('retour'));
      await tester.pumpAndSettle();
      expect(changes, isEmpty);
    });
  });

  group('aucune ligne de remise en main propre', () {
    testWidgets('ni présence ni QR sur la carte', (tester) async {
      await pump(tester, [parcel()]);
      expect(find.textContaining('présence'), findsNothing);
      expect(find.textContaining('QR'), findsNothing);
      expect(find.textContaining('absence'), findsNothing);
    });
  });

  group('360 dp, FR et EN', () {
    for (final locale in [AppL10n.fr, AppL10n.en]) {
      for (final scale in [1.0, 1.3]) {
        testWidgets('${locale.languageCode} x$scale : aucun débordement', (
          tester,
        ) async {
          await pump(
            tester,
            [
              parcel(
                orders: [
                  order(
                    'o1',
                    'ZR48201937',
                    trackingUrl: 'https://suivi.test/colis',
                  ),
                ],
              ),
              parcel(id: 'b2', date: DateTime(2026, 12, 21)),
            ],
            locale: locale,
            textScale: scale,
          );
          expect(tester.takeException(), isNull);
          final button = find.descendant(
            of: key('shopping-expected-receive-bid-shop-1'),
            matching: find.byType(Text),
          );
          expect(button, findsOneWidget);
          final label = tester.widget<Text>(button).data!;
          expect(
            label,
            locale == AppL10n.fr ? "Je l'ai reçu" : "I've received it",
          );
          // Une ligne : la hauteur du libellé ne dépasse pas une ligne de texte.
          final fontSize = 15 * scale;
          expect(
            tester.getSize(button).height,
            lessThan(fontSize * 1.6),
            reason: 'libellé sur une ligne',
          );
        });
      }
    }

    testWidgets('l’anglais n’est pas une copie du français', (tester) async {
      final fr = lookupAppLocalizations(AppL10n.fr);
      final en = lookupAppLocalizations(AppL10n.en);
      expect(en.shoppingTripBlockTitle(1), isNot(fr.shoppingTripBlockTitle(1)));
      expect(en.shoppingTripBlockTitle(2), isNot(fr.shoppingTripBlockTitle(2)));
      expect(
        en.shoppingTripCardTitle('Zara'),
        isNot(fr.shoppingTripCardTitle('Zara')),
      );
      expect(en.shoppingTripSender('Awa'), isNot(fr.shoppingTripSender('Awa')));
      expect(
        en.shoppingTripOrderNumber('1'),
        isNot(fr.shoppingTripOrderNumber('1')),
      );
      expect(
        en.shoppingTripExpectedOn('x'),
        isNot(fr.shoppingTripExpectedOn('x')),
      );
      expect(en.shoppingTripTrackingLabel, isNot(fr.shoppingTripTrackingLabel));
    });
  });
}
