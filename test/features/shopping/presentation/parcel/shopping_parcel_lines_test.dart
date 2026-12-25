import 'dart:async';

import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/services/external_url_launcher.dart';
import 'package:dony/features/matching/bloc/bid_state.dart';
import 'package:dony/features/matching/bloc/traveler_tracking_card_cubit.dart';
import 'package:dony/features/matching/data/models/address_data.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/presentation/widgets/billet/talon_retrait_code_view.dart';
import 'package:dony/features/payments/data/models/payment_status.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/presentation/shopping_items_list.dart';
import 'package:dony/features/shopping/presentation/shopping_orders_list.dart';
import 'package:dony/features/shopping/presentation/shopping_reception_card.dart';
import 'package:dony/features/tracking/data/models/traveler_tracking_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/app_fonts.dart';
import '../../../../helpers/shopping_parcel_test_helpers.dart';

class _MockLauncher extends Mock implements ExternalUrlLauncher {}

final _sheet = find.byType(BottomSheet);

/// [text] dans la feuille ouverte.
Finder _inSheet(String text) =>
    find.descendant(of: _sheet, matching: find.text(text));

void main() {
  late List<LoggedEvent> events;

  setUpAll(() async {
    await initializeDateFormatting('fr');
    await initializeDateFormatting('en');
    await loadAppFonts();
    registerFallbackValue(Uri());
  });

  setUp(() async => events = await registerParcelServices());

  tearDown(() => getIt.reset());

  /// Touche la ligne [name] et attend sa feuille.
  Future<void> open(WidgetTester tester, String name) async {
    await tester.tap(parcelLine(name));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(_sheet, findsOneWidget, reason: name);
  }

  void expectLogged(String line) {
    final sent = [
      for (final event in events)
        if (event.$1 == AnalyticsEvents.shoppingParcelLineOpened) event.$2,
    ];
    expect(sent, [
      {'line': line, 'merchant': 'zara'},
    ]);
  }

  group('à commander (D1)', () {
    testWidgets('les quatre lignes, dans l’ordre, mot pour mot', (
      tester,
    ) async {
      await pumpParcelBody(tester, parcelBid());
      const lines = {
        'items': ('2 articles, 1,5 kg', '75,90 € à payer à Zara'),
        'recipient': (
          'Retiré par Fatou, à Abidjan',
          "Le code part à l'arrivée du colis",
        ),
        'payment': ('Transport payé', "40 €, bloqués jusqu'à la livraison"),
        'late': (
          'Et si Zara livre en retard ?',
          'Attendre, ou annuler sans frais',
        ),
      };
      var top = 0.0;
      for (final MapEntry(key: name, value: (title, subtitle))
          in lines.entries) {
        expect(inParcelLine(name, title), findsOneWidget, reason: name);
        expect(inParcelLine(name, subtitle), findsOneWidget, reason: name);
        final y = tester.getTopLeft(parcelLine(name)).dy;
        expect(y, greaterThan(top));
        top = y;
      }
      for (final name in [
        'order',
        'address',
        'tracking',
        'places',
        'code',
        'reception',
      ]) {
        expect(parcelLine(name), findsNothing, reason: name);
      }
    });

    testWidgets('chaque ligne fait au moins 44 de haut et se lit comme un '
        'bouton', (tester) async {
      await pumpParcelBody(tester, parcelBid());
      for (final name in ['items', 'recipient', 'payment', 'late']) {
        expect(
          tester.getSize(parcelLine(name)).height,
          greaterThanOrEqualTo(44),
        );
        expect(
          tester.getSemantics(parcelLine(name)),
          isSemantics(isButton: true, hasTapAction: true),
        );
      }
    });
  });

  group('commandé (D3)', () {
    testWidgets('les six lignes, mot pour mot', (tester) async {
      await pumpParcelBody(tester, orderedParcelBid());
      const lines = {
        'order': ('Commande Zara, 75,90 €', 'Numéro de commande à ajouter'),
        'address': (
          'Chez Moussa, à Paris',
          'Son adresse, pour une autre commande',
        ),
        'items': (
          '2 articles, 1,5 kg',
          'Robe longue plissée, Baskets en toile',
        ),
        'recipient': (
          'Retiré par Fatou, à Abidjan',
          "Le code part à l'arrivée du colis",
        ),
        'payment': ('Transport payé', "40 €, bloqués jusqu'à la livraison"),
        'late': (
          'Et si Zara livre en retard ?',
          'Attendre, ou annuler sans frais',
        ),
      };
      for (final MapEntry(key: name, value: (title, subtitle))
          in lines.entries) {
        expect(inParcelLine(name, title), findsOneWidget, reason: name);
        expect(inParcelLine(name, subtitle), findsOneWidget, reason: name);
      }
    });
  });

  group('commande', () {
    testWidgets('sans numéro : « Ajouter » ouvre la commande, la ligne ouvre '
        'la liste', (tester) async {
      await pumpParcelBody(tester, orderedParcelBid());
      await tester.tap(find.byKey(const Key('shopping-parcel-number-add')));
      await tester.pumpAndSettle();
      expect(_inSheet('Votre commande Zara'), findsOneWidget);
      expect(_inSheet('Enregistrer'), findsOneWidget);
      expectLogged('order_number');
      Navigator.of(tester.element(_sheet)).pop();
      await tester.pumpAndSettle();

      events.clear();
      await open(tester, 'order');
      expect(find.byType(ShoppingOrdersList), findsOneWidget);
      expect(_inSheet('Votre commande Zara'), findsOneWidget);
      expect(_inSheet('Ajouter le numéro'), findsOneWidget);
      expect(_inSheet('Ajouter une commande'), findsOneWidget);
      expectLogged('order');
    });

    testWidgets('avec un numéro : il s’affiche, plus de « Ajouter »', (
      tester,
    ) async {
      await pumpParcelBody(
        tester,
        orderedParcelBid(orders: [parcelOrder(number: 'ZR48201937')]),
      );
      expect(inParcelLine('order', 'ZR48201937'), findsOneWidget);
      expect(find.byKey(const Key('shopping-parcel-number-add')), findsNothing);
      await open(tester, 'order');
      expect(_inSheet('ZR48201937'), findsOneWidget);
      expect(_inSheet('Modifier'), findsOneWidget);
    });

    testWidgets('plusieurs commandes : leur nombre, leur total et leurs '
        'numéros', (tester) async {
      await pumpParcelBody(
        tester,
        orderedParcelBid(
          orders: [
            parcelOrder(number: 'ZR1'),
            parcelOrder(id: 'order-2', number: 'ZR2', amount: 24.1),
          ],
        ),
      );
      expect(inParcelLine('order', '2 commandes Zara, 100 €'), findsOneWidget);
      expect(inParcelLine('order', 'ZR1, ZR2'), findsOneWidget);
      await open(tester, 'order');
      expect(_inSheet('Vos commandes Zara'), findsOneWidget);
      expect(_inSheet('Commande 2'), findsOneWidget);
    });

    testWidgets('plusieurs commandes, une sans numéro : « Ajouter » ouvre '
        'celle-là', (tester) async {
      await pumpParcelBody(
        tester,
        orderedParcelBid(
          orders: [
            parcelOrder(number: 'ZR1', amount: 10),
            parcelOrder(id: 'order-2', amount: 24.1),
          ],
        ),
      );
      expect(
        inParcelLine('order', 'Numéro de commande à ajouter'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('shopping-parcel-number-add')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: _sheet, matching: find.textContaining('24,10')),
        findsWidgets,
      );
    });

    testWidgets('devises différentes : pas de faux total', (tester) async {
      await pumpParcelBody(
        tester,
        orderedParcelBid(
          orders: [
            parcelOrder(number: 'ZR1'),
            const ShoppingOrder(
              id: 'order-2',
              orderNumber: 'ZR2',
              amount: 20,
              currency: 'USD',
            ),
          ],
        ),
      );
      expect(inParcelLine('order', '2 commandes Zara'), findsOneWidget);
    });

    testWidgets('sans nom de boutique', (tester) async {
      await pumpParcelBody(
        tester,
        parcelBid(
          shopping: parcelView(
            merchantName: '',
            merchantCode: null,
            orders: [parcelOrder(number: 'N1')],
          ),
        ),
      );
      expect(inParcelLine('order', 'Votre commande, 75,90 €'), findsOneWidget);
      expect(
        inParcelLine('late', 'Et si le marchand livre en retard ?'),
        findsOneWidget,
      );
      await pumpParcelBody(
        tester,
        parcelBid(shopping: parcelView(merchantName: '', merchantCode: null)),
      );
      expect(
        inParcelLine('items', '75,90 € à payer à la boutique'),
        findsOneWidget,
      );
    });

    testWidgets('reçu par le voyageur : commandes figées, sans « Ajouter »', (
      tester,
    ) async {
      await pumpParcelBody(
        tester,
        parcelBid(
          status: 'HANDED_OVER',
          confirmationCode: '123456',
          shopping: parcelView(
            state: ShoppingState.received,
            orders: [parcelOrder()],
          ),
        ),
      );
      expect(inParcelLine('order', 'Commande Zara, 75,90 €'), findsOneWidget);
      expect(find.text('Numéro de commande à ajouter'), findsNothing);
      expect(find.byKey(const Key('shopping-parcel-number-add')), findsNothing);
    });

    testWidgets('dernière commande supprimée, feuille ouverte : la feuille se '
        'ferme', (tester) async {
      final states = StreamController<BidState>.broadcast();
      addTearDown(states.close);
      await pumpParcelBody(
        tester,
        orderedParcelBid(),
        bidBloc: parcelBidBloc(states.stream),
      );
      await open(tester, 'order');
      states.add(BidDetailLoaded(parcelBid()));
      await tester.pumpAndSettle();
      expect(_sheet, findsNothing);
    });
  });

  group('chez le voyageur', () {
    testWidgets('ouvre son adresse, une ligne par champ', (tester) async {
      await pumpParcelBody(tester, orderedParcelBid());
      await open(tester, 'address');
      expect(_inSheet('Adresse de Moussa'), findsOneWidget);
      expect(_inSheet('12 rue des Lilas'), findsOneWidget);
      expectLogged('address');
    });

    for (final (name, bid, shown) in [
      (
        'problème signalé',
        parcelBid(
          shopping: parcelView(
            state: ShoppingState.problem,
            orders: [parcelOrder()],
          ),
        ),
        true,
      ),
      (
        'reçu après le départ',
        parcelBid(
          shopping: parcelView(
            state: ShoppingState.receivedDeferred,
            orders: [parcelOrder()],
          ),
        ),
        true,
      ),
      (
        'problème sans commande',
        parcelBid(shopping: parcelView(state: ShoppingState.problem)),
        true,
      ),
      (
        'remis au voyageur',
        parcelBid(
          status: 'HANDED_OVER',
          confirmationCode: '1',
          shopping: parcelView(orders: [parcelOrder()]),
        ),
        false,
      ),
      (
        'adresse non servie',
        parcelBid(shopping: parcelView(address: null, orders: [parcelOrder()])),
        false,
      ),
    ]) {
      testWidgets('$name : ${shown ? 'visible' : 'cachée'}', (tester) async {
        await pumpParcelBody(tester, bid);
        expect(parcelLine('address'), shown ? findsOneWidget : findsNothing);
        if (shown) {
          expect(inParcelLine('address', 'Son adresse'), findsOneWidget);
        }
      });
    }
  });

  group('articles', () {
    testWidgets('ouvre la liste entière, chaque article s’ouvre', (
      tester,
    ) async {
      final launcher = _MockLauncher();
      when(() => launcher.open(any())).thenAnswer((_) async => true);
      getIt.registerSingleton<ExternalUrlLauncher>(launcher);
      await pumpParcelBody(tester, parcelBid());
      await open(tester, 'items');
      expect(_inSheet('Votre liste'), findsOneWidget);
      expect(find.byType(ShoppingItemsList), findsOneWidget);
      expect(_inSheet('Robe longue plissée'), findsOneWidget);
      expectLogged('items');
      await tester.tap(find.byKey(const Key('shopping-items-open-item-1')));
      await tester.pump();
      verify(() => launcher.open(any())).called(1);
    });

    testWidgets('une liste longue s’affiche en entier', (tester) async {
      await pumpParcelBody(
        tester,
        parcelBid(
          shopping: parcelView(
            items: [
              for (var i = 0; i < 5; i++)
                ShoppingItem(
                  id: 'i$i',
                  position: i,
                  name: 'Article $i',
                  productUrl: Uri.parse('https://shop.example/$i'),
                ),
            ],
          ),
        ),
      );
      await open(tester, 'items');
      expect(_inSheet('Article 4'), findsOneWidget);
    });

    testWidgets('sans article servi : le poids et le prix, rien à ouvrir', (
      tester,
    ) async {
      await pumpParcelBody(
        tester,
        parcelBid(shopping: parcelView(items: const [])),
      );
      expect(inParcelLine('items', 'Votre panier, 1,5 kg'), findsOneWidget);
      expect(inParcelLine('items', '75,90 € à payer à Zara'), findsOneWidget);
      await tester.tap(parcelLine('items'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(_sheet, findsNothing);
    });

    testWidgets('sans valeur connue, avant la commande : les noms', (
      tester,
    ) async {
      await pumpParcelBody(tester, parcelBid(parcelValue: null));
      expect(
        inParcelLine('items', 'Robe longue plissée, Baskets en toile'),
        findsOneWidget,
      );
    });
  });

  group('suivi et lieux', () {
    testWidgets('suivi du voyageur : sa feuille d’aujourd’hui', (tester) async {
      getIt.registerFactory<TravelerTrackingCardCubit>(
        () => TravelerTrackingCardCubit(analytics: getIt<AnalyticsService>()),
      );
      await pumpParcelBody(
        tester,
        parcelBid(
          status: 'IN_TRANSIT',
          confirmationCode: '123456',
          travelerTracking: const TravelerTrackingModel(
            status: TravelerTrackingStatus.enRoute,
            progressPct: 40,
            nearestCity: 'Marseille',
          ),
        ),
      );
      expect(inParcelLine('tracking', 'Suivi du voyage'), findsOneWidget);
      expect(parcelLine('places'), findsNothing);
      await open(tester, 'tracking');
      expect(_inSheet('Suivi'), findsOneWidget);
      expectLogged('tracking');
      expect(
        events
            .where((e) => e.$1 == AnalyticsEvents.bidDetailTileOpened)
            .map((e) => e.$2?['source']),
        ['line'],
      );
    });

    testWidgets('lieu de retrait connu : la ligne « Lieux »', (tester) async {
      await pumpParcelBody(
        tester,
        parcelBid(
          deliveryAddress: const AddressData(
            label: 'Cocody, Abidjan',
            lat: 5.35,
            lng: -3.98,
          ),
        ),
      );
      expect(inParcelLine('places', 'Lieux'), findsOneWidget);
      await tester.tap(parcelLine('places'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(_sheet, findsOneWidget);
      expectLogged('places');
    });

    testWidgets('rien à suivre : aucune ligne', (tester) async {
      await pumpParcelBody(
        tester,
        parcelBid(status: 'IN_TRANSIT', confirmationCode: '123456'),
      );
      expect(parcelLine('tracking'), findsNothing);
      expect(parcelLine('places'), findsNothing);
    });
  });

  group('code de retrait', () {
    for (final status in ['HANDED_OVER', 'IN_TRANSIT', 'ARRIVED']) {
      testWidgets('$status : la ligne ouvre le code', (tester) async {
        await pumpParcelBody(
          tester,
          parcelBid(status: status, confirmationCode: '123456'),
        );
        expect(inParcelLine('code', 'Code de retrait'), findsOneWidget);
        expect(find.textContaining('123456'), findsNothing);
        await open(tester, 'code');
        expect(find.byType(TalonRetraitCodeView), findsOneWidget);
        expectLogged('pickup_code');
      });
    }

    testWidgets('colis livré : plus de code', (tester) async {
      await pumpParcelBody(
        tester,
        parcelBid(status: 'COMPLETED', confirmationCode: '123456'),
      );
      expect(parcelLine('code'), findsNothing);
    });
  });

  group('réception conforme', () {
    testWidgets('date, poids et photos restent à un toucher', (tester) async {
      await pumpParcelBody(
        tester,
        parcelBid(
          status: 'HANDED_OVER',
          confirmationCode: '123456',
          shopping: parcelView(
            state: ShoppingState.received,
            orders: [parcelOrder()],
            reception: ShoppingReception(
              receivedAt: DateTime(2037, 12, 31),
              weightKg: 1.5,
              conform: true,
            ),
          ),
        ),
      );
      expect(inParcelLine('reception', 'Reçu par Moussa'), findsOneWidget);
      expect(
        inParcelLine('reception', 'Conforme à votre commande'),
        findsOneWidget,
      );
      await open(tester, 'reception');
      expect(find.byType(ShoppingReceptionCard), findsOneWidget);
      expectLogged('reception');
    });
  });

  group('destinataire', () {
    testWidgets('sans lien de suivi : « Colis et destinataire »', (
      tester,
    ) async {
      await pumpParcelBody(tester, parcelBid());
      await open(tester, 'recipient');
      expect(_inSheet('Colis et destinataire'), findsOneWidget);
      expect(_inSheet('+2250700000000'), findsOneWidget);
      expectLogged('recipient');
    });

    testWidgets('le message peut partir : « Prévenir Fatou »', (tester) async {
      await pumpParcelBody(tester, parcelBid(trackingToken: 'jeton'));
      expect(inParcelLine('recipient', 'Prévenir Fatou'), findsOneWidget);
      await open(tester, 'recipient');
      expect(_inSheet('Prévenir Fatou Sow'), findsOneWidget);
    });

    testWidgets('colis chez le voyageur ou plus loin : plus « Le code '
        'part à l’arrivée »', (tester) async {
      for (final status in ['HANDED_OVER', 'IN_TRANSIT', 'ARRIVED']) {
        await pumpParcelBody(
          tester,
          parcelBid(status: status, confirmationCode: '123456'),
        );
        expect(
          inParcelLine('recipient', 'Colis et destinataire'),
          findsOneWidget,
        );
      }
    });

    testWidgets('expéditeur qui retire lui-même son colis', (tester) async {
      await pumpParcelBody(
        tester,
        parcelBid(recipientIsSender: true, trackingToken: 'jeton'),
      );
      expect(
        inParcelLine('recipient', 'Retiré par vous, à Abidjan'),
        findsOneWidget,
      );
      expect(
        inParcelLine('recipient', 'Avec votre code de retrait'),
        findsOneWidget,
      );
    });

    testWidgets('sans nom, désigné par identifiant, refusé, livré', (
      tester,
    ) async {
      await pumpParcelBody(tester, parcelBid(recipientName: null));
      expect(
        inParcelLine('recipient', 'Retiré par le destinataire, à Abidjan'),
        findsOneWidget,
      );
      await pumpParcelBody(
        tester,
        parcelBid(
          recipientName: '@fatou',
          recipientDesignatedByUsername: true,
          recipientAppStatus: 'PENDING',
          trackingToken: 'jeton',
        ),
      );
      expect(
        inParcelLine('recipient', 'Retiré par @fatou, à Abidjan'),
        findsOneWidget,
      );
      expect(
        inParcelLine('recipient', 'En attente de confirmation'),
        findsOneWidget,
      );
      await pumpParcelBody(
        tester,
        parcelBid(recipientAppStatus: 'DECLINED', trackingToken: 'jeton'),
      );
      expect(
        inParcelLine('recipient', 'Ce destinataire a refusé le colis.'),
        findsOneWidget,
      );
      await pumpParcelBody(tester, parcelBid(status: 'COMPLETED'));
      expect(
        inParcelLine('recipient', 'Colis et destinataire'),
        findsOneWidget,
      );
      expect(
        inParcelLine('recipient', "Le code part à l'arrivée du colis"),
        findsNothing,
      );
    });
  });

  group('transport', () {
    Future<void> expectPayment(
      WidgetTester tester,
      BidModel bid,
      String title,
      String? subtitle, {
      PaymentStatus status = PaymentStatus.escrow,
    }) async {
      await pumpParcelBody(tester, bid, payment: parcelPayment(status));
      expect(inParcelLine('payment', title), findsOneWidget);
      if (subtitle != null) {
        expect(inParcelLine('payment', subtitle), findsOneWidget);
      }
    }

    testWidgets('carte : ouvre le détail du paiement', (tester) async {
      await expectPayment(
        tester,
        parcelBid(),
        'Transport payé',
        "40 €, bloqués jusqu'à la livraison",
      );
      await open(tester, 'payment');
      expect(_inSheet('Paiement'), findsOneWidget);
      expect(
        find.descendant(of: _sheet, matching: find.textContaining('séquestré')),
        findsOneWidget,
      );
      expectLogged('transport');
    });

    testWidgets('mobile money : payé aussi', (tester) async {
      await expectPayment(
        tester,
        parcelBid(paymentMethod: BidPaymentMethod.mobileMoney),
        'Transport payé',
        "40 €, bloqués jusqu'à la livraison",
      );
    });

    testWidgets('espèces, avant et après la livraison', (tester) async {
      await expectPayment(
        tester,
        parcelBid(paymentMethod: BidPaymentMethod.cash),
        'Transport en espèces',
        '40 € à remettre à la livraison',
      );
      await expectPayment(
        tester,
        parcelBid(paymentMethod: BidPaymentMethod.cash, status: 'COMPLETED'),
        'Transport en espèces',
        '40 € remis à la livraison',
      );
    });

    testWidgets('livré : libéré', (tester) async {
      await expectPayment(
        tester,
        parcelBid(status: 'COMPLETED'),
        'Transport payé',
        '40 €, libérés à la livraison',
      );
    });

    testWidgets('paiement échoué : jamais « payé »', (tester) async {
      await expectPayment(
        tester,
        parcelBid(),
        'Transport à payer',
        'Paiement échoué',
        status: PaymentStatus.failed,
      );
      expect(find.text('Transport payé'), findsNothing);
    });

    testWidgets('montant inconnu : pas de tiret', (tester) async {
      await expectPayment(
        tester,
        parcelBid(totalSenderAmount: null),
        'Transport payé',
        null,
      );
      expect(find.textContaining('-,'), findsNothing);
    });
  });

  group('retard', () {
    testWidgets('la réponse, dans une feuille', (tester) async {
      await pumpParcelBody(tester, orderedParcelBid());
      await open(tester, 'late');
      expect(_inSheet('Et si Zara livre en retard ?'), findsOneWidget);
      expect(
        _inSheet(
          'Le colis attend le prochain voyage de Moussa, au même prix, ou '
          'vous annulez sans frais.',
        ),
        findsOneWidget,
      );
      expectLogged('late');
    });

    for (final (name, bid) in [
      (
        'reçu',
        parcelBid(
          status: 'HANDED_OVER',
          confirmationCode: '1',
          shopping: parcelView(orders: [parcelOrder()]),
        ),
      ),
      (
        'problème signalé',
        parcelBid(
          shopping: parcelView(
            state: ShoppingState.problem,
            orders: [parcelOrder()],
          ),
        ),
      ),
      (
        'resté à quai',
        parcelBid(
          shopping: parcelView(
            state: ShoppingState.deferred,
            orders: [parcelOrder()],
          ),
        ),
      ),
      ('livré', parcelBid(status: 'COMPLETED')),
      (
        'back sans date de commande (ni attente ni annulation sans frais)',
        parcelBid(
          shopping: parcelView(
            orders: const [
              ShoppingOrder(
                id: 'o',
                orderNumber: 'N',
                amount: 10,
                currency: 'EUR',
              ),
            ],
          ),
        ),
      ),
    ]) {
      testWidgets('$name : plus de ligne', (tester) async {
        await pumpParcelBody(tester, bid);
        expect(parcelLine('late'), findsNothing);
      });
    }
  });

  testWidgets('les mesures ne portent ni nom, ni adresse, ni montant', (
    tester,
  ) async {
    await pumpParcelBody(tester, orderedParcelBid());
    for (final name in ['order', 'address', 'items', 'recipient', 'payment']) {
      await open(tester, name);
      Navigator.of(tester.element(_sheet)).pop();
      await tester.pumpAndSettle();
    }
    final sent = events
        .where((e) => e.$1 == AnalyticsEvents.shoppingParcelLineOpened)
        .toList();
    expect(sent, hasLength(5));
    for (final (_, properties) in sent) {
      expect(properties!.keys, unorderedEquals(['line', 'merchant']));
    }
  });
}
