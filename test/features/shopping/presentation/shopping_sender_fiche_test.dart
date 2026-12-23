import 'package:cached_network_image/cached_network_image.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/features/handover_confirmation/bloc/parcel_declaration_cubit.dart';
import 'package:dony/features/matching/bloc/contact_reveal/contact_reveal_bloc.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/next_action.dart';
import 'package:dony/features/matching/presentation/widgets/billet/billet_status_stamp.dart';
import 'package:dony/features/matching/presentation/widgets/billet/colis_billet.dart';
import 'package:dony/features/matching/presentation/widgets/shipment_card.dart';
import 'package:dony/features/shopping/bloc/shopping_order_cubit.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:dony/features/shopping/presentation/shopping_orders_list.dart';
import 'package:dony/features/shopping/presentation/shopping_parcel_labels.dart';
import 'package:dony/features/shopping/presentation/shopping_reception_card.dart';
import 'package:dony/features/shopping/presentation/shopping_sender_section.dart';
import 'package:dony/features/shopping/presentation/shopping_stepper.dart';
import 'package:dony/features/tracking/data/models/scan_method.dart';
import 'package:dony/features/tracking/data/models/tracking_event_model.dart';
import 'package:dony/features/tracking/presentation/widgets/journey_timeline.dart';
import 'package:dony/features/tracking/presentation/widgets/shipment_progress_bar.dart';
import 'package:dony/features/video_modal/data/models/parcel_role.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/shopping_fiche_test_helpers.dart';

class _MockBidRepository extends Mock implements BidRepository {}

class _MockShoppingRepository extends Mock implements ShoppingRepository {}

final _l = lookupAppLocalizations(AppL10n.fr);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr');
    await initializeDateFormatting('en');
    await loadAppFonts();
  });

  setUp(() async {
    await getIt.reset();
    getIt
      ..registerFactory<ContactRevealBloc>(
        () => ContactRevealBloc(_MockBidRepository()),
      )
      ..registerFactory<ShoppingOrderCubit>(
        () => ShoppingOrderCubit(_MockShoppingRepository()),
      );
  });

  tearDown(() => getIt.reset());

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    Locale locale = AppL10n.fr,
    Size size = const Size(400, 1400),
  }) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: SingleChildScrollView(child: child)),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
  }

  /// Chaque texte de la frise tient sur une ligne, sans mot coupé ni points de
  /// suspension.
  void expectWholeWords(WidgetTester tester) {
    final texts = find.descendant(
      of: find.byType(ShoppingStepper),
      matching: find.byType(RichText),
    );
    expect(texts, findsWidgets);
    for (final element in texts.evaluate()) {
      final paragraph = element.renderObject! as RenderParagraph;
      final text = paragraph.text.toPlainText();
      expect(paragraph.didExceedMaxLines, isFalse, reason: text);
      final lines = paragraph
          .getBoxesForSelection(
            TextSelection(baseOffset: 0, extentOffset: text.length),
          )
          .map((box) => box.top.round())
          .toSet();
      expect(lines, hasLength(1), reason: text);
    }
  }

  group('carte d’état et frise', () {
    testWidgets('sans commande : « À commander », six étapes, la première en '
        'cours', (tester) async {
      await pump(tester, ColisBillet(bid: shoppingTestBid(), isSender: true));
      final stamp = tester.widget<BilletStatusStamp>(
        find.byType(BilletStatusStamp),
      );
      expect(stamp.label, 'À commander');
      final stepper = tester.widget<ShoppingStepper>(
        find.byType(ShoppingStepper),
      );
      expect(stepper.currentStep, 1);
      expect(stepper.labels, [
        'À commander',
        'Commandé',
        'Reçu par Moussa',
        'En route',
        'Arrivé',
        'Livraison',
      ]);
      expect(find.byType(ShipmentStepper), findsNothing);
      // Six colonnes sont trop étroites pour six mots en français : la frise
      // dit où l'on en est et ce qui suit, en entier.
      expect(find.text('Étape 1 sur 6'), findsOneWidget);
      expect(find.text('Ensuite : Commandé'), findsOneWidget);
      expect(find.text('Livraison'), findsNothing);
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Semantics &&
              w.properties.label ==
                  'Étape 1 sur 6 : À commander. Ensuite : Commandé',
        ),
        findsOneWidget,
      );
      expect(
        find.text('Moussa a accepté : commandez chez Zara.'),
        findsOneWidget,
      );
    });

    testWidgets('avec une commande : « Commandé », date attendue', (
      tester,
    ) async {
      await pump(
        tester,
        ColisBillet(
          bid: shoppingTestBid(
            shopping: shoppingTestView(orders: [shoppingTestOrder()]),
          ),
          isSender: true,
        ),
      );
      expect(
        tester.widget<BilletStatusStamp>(find.byType(BilletStatusStamp)).label,
        'Commandé',
      );
      expect(
        tester
            .widget<ShoppingStepper>(find.byType(ShoppingStepper))
            .currentStep,
        2,
      );
      expect(find.text('Attendu chez Moussa vers le 15 déc.'), findsOneWidget);
    });

    testWidgets('reçu après le départ : « Reporté », « Reçu » pas validé', (
      tester,
    ) async {
      await pump(
        tester,
        ColisBillet(
          bid: shoppingTestBid(
            shopping: shoppingTestView(
              state: ShoppingState.receivedDeferred,
              orders: [shoppingTestOrder()],
            ),
          ),
          isSender: true,
        ),
      );
      expect(
        tester.widget<BilletStatusStamp>(find.byType(BilletStatusStamp)).label,
        'Reporté',
      );
      final stepper = tester.widget<ShoppingStepper>(
        find.byType(ShoppingStepper),
      );
      // L'étape « Reçu » est en cours, jamais cochée.
      expect(stepper.currentStep, 3);
      expect(stepper.isDone(3), isFalse);
      expect(find.text('Remis'), findsNothing);
    });

    testWidgets('problème signalé : « Problème signalé »', (tester) async {
      await pump(
        tester,
        ColisBillet(
          bid: shoppingTestBid(
            shopping: shoppingTestView(
              state: ShoppingState.problem,
              orders: [shoppingTestOrder()],
            ),
          ),
          isSender: true,
        ),
      );
      expect(
        tester.widget<BilletStatusStamp>(find.byType(BilletStatusStamp)).label,
        'Problème signalé',
      );
      // La suite dépend du problème : aucune étape n'est promise.
      expect(find.text('Étape 2 sur 6'), findsOneWidget);
      expect(find.textContaining('Ensuite'), findsNothing);
    });

    testWidgets('livré : dernière étape, plus rien ensuite', (tester) async {
      await pump(
        tester,
        ColisBillet(
          bid: shoppingTestBid(
            status: 'COMPLETED',
            shopping: shoppingTestView(state: ShoppingState.received),
          ),
          isSender: true,
        ),
      );
      expect(find.text('Étape 6 sur 6'), findsOneWidget);
      expect(find.textContaining('Ensuite'), findsNothing);
    });

    testWidgets('colis ordinaire accepté : frise et tampon habituels', (
      tester,
    ) async {
      await pump(
        tester,
        ColisBillet(
          bid: shoppingTestBid(parcelKind: 'STANDARD', withShopping: false),
          isSender: true,
        ),
      );
      expect(find.byType(ShoppingStepper), findsNothing);
      final stepper = tester.widget<ShipmentStepper>(
        find.byType(ShipmentStepper),
      );
      expect(stepper.currentStep, 1);
      expect(
        tester.widget<BilletStatusStamp>(find.byType(BilletStatusStamp)).label,
        isNull,
      );
      expect(find.text('Confirmé'), findsOneWidget);
    });

    testWidgets('reçu (remis) : pas de QR au talon, le code de retrait reste', (
      tester,
    ) async {
      await pump(
        tester,
        ColisBillet(
          bid: shoppingTestBid(
            status: 'HANDED_OVER',
            confirmationCode: '123456',
            shopping: shoppingTestView(state: ShoppingState.received),
          ),
          isSender: true,
        ),
      );
      expect(find.text(_l.ticketQrButtonCompact), findsNothing);
      expect(find.text(_l.ticketPickupCode), findsOneWidget);
      expect(
        tester.widget<BilletStatusStamp>(find.byType(BilletStatusStamp)).label,
        'Reçu',
      );
    });

    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets('frise à 360 dp ${locale.languageCode}, prénom long', (
        tester,
      ) async {
        await pump(
          tester,
          ColisBillet(
            bid: shoppingTestBid(
              travelerName: 'Mamadou-Abdoulaye Traoré',
              shopping: shoppingTestView(orders: [shoppingTestOrder()]),
            ),
            isSender: true,
          ),
          locale: locale,
          size: const Size(360, 780),
        );
        expect(tester.takeException(), isNull);
        expectWholeWords(tester);
      });

      for (final (i, step) in [
        (1, shoppingTestBid()),
        (
          2,
          shoppingTestBid(
            shopping: shoppingTestView(orders: [shoppingTestOrder()]),
          ),
        ),
        (
          3,
          shoppingTestBid(
            status: 'HANDED_OVER',
            shopping: shoppingTestView(state: ShoppingState.received),
          ),
        ),
        (
          4,
          shoppingTestBid(
            status: 'IN_TRANSIT',
            shopping: shoppingTestView(state: ShoppingState.received),
          ),
        ),
        (
          5,
          shoppingTestBid(
            status: 'ARRIVED',
            shopping: shoppingTestView(state: ShoppingState.received),
          ),
        ),
      ]) {
        testWidgets('« Mes colis » à 360 dp ${locale.languageCode}, étape $i : '
            'aucun mot coupé', (tester) async {
          await pump(
            tester,
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ShipmentCard(bid: step, onTap: () {}, index: 0),
            ),
            locale: locale,
            size: const Size(360, 780),
          );
          expect(tester.takeException(), isNull);
          expectWholeWords(tester);
        });
      }
    }
  });

  group('autres surfaces', () {
    testWidgets('liste « Mes colis » : frise shopping, jamais « Voir le QR »', (
      tester,
    ) async {
      await pump(
        tester,
        ShipmentCard(bid: shoppingTestBid(), onTap: () {}, index: 0),
      );
      expect(find.byType(ShoppingStepper), findsOneWidget);
      expect(find.text(_l.shipmentCtaViewQr), findsNothing);
    });

    testWidgets('barre de progression : six segments pour un achat en ligne', (
      tester,
    ) async {
      await pump(tester, const ShipmentProgressBar(step: 2, count: 6));
      final bars = find.descendant(
        of: find.byType(ShipmentProgressBar),
        matching: find.byType(Container),
      );
      expect(bars, findsNWidgets(6));
    });

    test('« J’ai donné mon colis » jamais proposé pour un achat en ligne', () {
      expect(
        parcelDeclarationOfferFor(
          shoppingTestBid(),
          isSender: true,
          available: true,
        ),
        isNull,
      );
      expect(
        parcelDeclarationOfferFor(
          shoppingTestBid(parcelKind: 'STANDARD', withShopping: false),
          isSender: true,
          available: true,
        ),
        ParcelDeclarationOffer.handedOver,
      );
    });

    test('prochaine action : rien pour un achat en ligne accepté', () {
      NextAction? of({required bool shopping}) => nextActionFor(
        NextActionInput(
          status: 'ACCEPTED',
          role: ParcelRole.sender,
          isShopping: shopping,
        ),
      );
      expect(of(shopping: true), isNull);
      expect(of(shopping: false), isNotNull);
      expect(
        nextActionFor(
          const NextActionInput(
            status: 'IN_TRANSIT',
            role: ParcelRole.sender,
            isShopping: true,
          ),
        ),
        isNotNull,
      );
    });

    test('frise du suivi : réception chez le voyageur', () {
      TrackingEventModel event(ScanMethod? method) => TrackingEventModel(
        id: 'e1',
        bidId: 'bid-shop-1',
        eventType: 'DEPART',
        scannedAt: DateTime(2026, 12, 14),
        createdAt: DateTime(2026, 12, 14),
        scanMethod: method,
      );
      expect(
        ScanMethod.fromWire('SHOPPING_RECEPTION'),
        ScanMethod.shoppingReception,
      );
      expect(
        doneStepTitle(_l, event(ScanMethod.shoppingReception)),
        'Reçu par le voyageur',
      );
      expect(doneStepTitle(_l, event(ScanMethod.qr)), 'Remis au voyageur');
    });
  });

  group('section de la fiche', () {
    testWidgets('accepté : « Livrer chez », pas encore de commandes', (
      tester,
    ) async {
      final bid = shoppingTestBid();
      expect(ShoppingSenderSection.shows(bid), isTrue);
      await pump(tester, ShoppingSenderSection(bid: bid));
      expect(find.text('Livrer chez Moussa'), findsOneWidget);
      expect(find.byType(ShoppingOrdersList), findsNothing);
    });

    test(
      'colis ordinaire ou adresse absente sans commande : pas de section',
      () {
        expect(
          ShoppingSenderSection.shows(
            shoppingTestBid(parcelKind: 'STANDARD', withShopping: false),
          ),
          isFalse,
        );
        expect(
          ShoppingSenderSection.shows(
            shoppingTestBid(
              status: 'PENDING',
              shopping: shoppingTestView(receptionAddress: null),
            ),
          ),
          isFalse,
        );
        expect(
          ShoppingSenderSection.shows(shoppingTestBid(withShopping: false)),
          isFalse,
        );
      },
    );

    testWidgets('commande : carte de la commande, puis « Livrer chez »', (
      tester,
    ) async {
      await pump(
        tester,
        ShoppingSenderSection(
          bid: shoppingTestBid(
            shopping: shoppingTestView(
              orders: [
                shoppingTestOrder(
                  expectedDeliveryDate: DateTime(2026, 12, 15),
                  trackingUrl: 'https://suivi.test/zr',
                ),
              ],
            ),
          ),
        ),
      );
      expect(find.text('Votre commande Zara'), findsOneWidget);
      expect(find.text('ZR48201937'), findsOneWidget);
      expect(find.textContaining('79,90'), findsOneWidget);
      expect(find.text('Ouvrir le suivi'), findsOneWidget);
      expect(find.text('Modifier'), findsOneWidget);
      expect(find.text('Ajouter une commande'), findsOneWidget);
      final orders = tester.getTopLeft(find.byType(ShoppingOrdersList));
      final delivery = tester.getTopLeft(find.text('Livrer chez Moussa'));
      expect(orders.dy, lessThan(delivery.dy));
    });

    testWidgets('lien de suivi http : pas de bouton de suivi', (tester) async {
      await pump(
        tester,
        ShoppingOrdersList(
          bid: shoppingTestBid(
            shopping: shoppingTestView(
              orders: [shoppingTestOrder(trackingUrl: 'http://suivi.test')],
            ),
          ),
        ),
      );
      expect(find.text('Ouvrir le suivi'), findsNothing);
    });

    testWidgets('dix commandes : plus d’ajout', (tester) async {
      await pump(
        tester,
        ShoppingOrdersList(
          bid: shoppingTestBid(
            shopping: shoppingTestView(
              orders: [
                for (var i = 0; i < 10; i++)
                  shoppingTestOrder(id: 'o$i', orderNumber: 'N$i'),
              ],
            ),
          ),
        ),
      );
      expect(find.text('Vos commandes Zara'), findsOneWidget);
      expect(find.text('Ajouter une commande'), findsNothing);
    });

    testWidgets('reçu : commandes figées, sans « Modifier » ni ajout', (
      tester,
    ) async {
      await pump(
        tester,
        ShoppingOrdersList(
          bid: shoppingTestBid(
            status: 'HANDED_OVER',
            shopping: shoppingTestView(
              state: ShoppingState.received,
              orders: [shoppingTestOrder()],
            ),
          ),
        ),
      );
      expect(find.text('Modifier'), findsNothing);
      expect(find.text('Ajouter une commande'), findsNothing);
    });

    testWidgets('réception : photos et conformité, clé de cache stable', (
      tester,
    ) async {
      BidModel received(String signature) => shoppingTestBid(
        status: 'HANDED_OVER',
        shopping: shoppingTestView(
          state: ShoppingState.received,
          reception: ShoppingReception(
            receivedAt: DateTime(2026, 12, 14, 10),
            weightKg: 2.5,
            conform: true,
            photoUrls: [
              'https://s3.test/yadony/tracking/bid-shop-1/1_a.jpg?sig=$signature',
            ],
          ),
        ),
      );
      await pump(tester, ShoppingSenderSection(bid: received('1')));
      expect(find.byType(ShoppingReceptionCard), findsOneWidget);
      expect(find.text('Reçu par Moussa'), findsOneWidget);
      expect(find.text('Conforme à votre commande'), findsOneWidget);
      final first = tester.widget<CachedNetworkImage>(
        find.byType(CachedNetworkImage),
      );
      // Relevé suivant : même photo, signature différente.
      await pump(tester, ShoppingSenderSection(bid: received('2')));
      final second = tester.widget<CachedNetworkImage>(
        find.byType(CachedNetworkImage),
      );
      expect(second.cacheKey, first.cacheKey);
      expect(
        second.cacheKey,
        'https://s3.test/yadony/tracking/bid-shop-1/1_a.jpg',
      );
    });

    testWidgets('problème à la réception : motif et commentaire', (
      tester,
    ) async {
      await pump(
        tester,
        ShoppingReceptionCard(
          bid: shoppingTestBid(
            shopping: shoppingTestView(
              state: ShoppingState.problem,
              reception: ShoppingReception(
                receivedAt: DateTime(2026, 12, 14),
                conform: false,
                problemReason: ShoppingProblemReason.damaged,
                problemComment: 'Carton ouvert',
              ),
            ),
          ),
          travelerFirstName: 'Moussa',
        ),
      );
      expect(find.text('Problème signalé'), findsOneWidget);
      expect(find.text('Colis abîmé'), findsOneWidget);
      expect(find.text('Carton ouvert'), findsOneWidget);
      // Signalé sans peser : la date seule.
      expect(find.textContaining('14 déc.'), findsOneWidget);
      expect(find.textContaining('kg'), findsNothing);
    });

    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets('section à 360 dp ${locale.languageCode}', (tester) async {
        await pump(
          tester,
          ShoppingSenderSection(
            bid: shoppingTestBid(
              travelerName: 'Mamadou-Abdoulaye Traoré',
              shopping: shoppingTestView(
                merchantName: 'Zalando Lounge Privé Outlet',
                orders: [
                  shoppingTestOrder(
                    orderNumber: 'ZR48201937-ABCDEFGH-123456',
                    amount: 12345.67,
                    expectedDeliveryDate: DateTime(2026, 12, 15),
                    trackingUrl: 'https://suivi.test/zr',
                  ),
                ],
              ),
            ),
          ),
          locale: locale,
          size: const Size(360, 1400),
        );
        expect(tester.takeException(), isNull);
        // Date annoncée : libellé et valeur chacun sur une ligne.
        final l = lookupAppLocalizations(locale);
        for (final text in [
          l.shoppingOrderDateLabel,
          shoppingDayLabel(l, DateTime(2026, 12, 15)),
        ]) {
          final paragraph = tester.renderObject<RenderParagraph>(
            find.descendant(
              of: find.byType(ShoppingOrdersList),
              matching: find.text(text),
            ),
          );
          final style = paragraph.text.style!;
          expect(
            paragraph.size.height,
            lessThan(style.fontSize! * style.height! * 1.5),
            reason: text,
          );
        }
      });
    }
  });
}
