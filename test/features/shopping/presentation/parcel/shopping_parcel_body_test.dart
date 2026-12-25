import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/features/matching/bloc/bid_amendment/amendment_action_cubit.dart';
import 'package:dony/features/matching/bloc/bid_supplement/supplement_action_cubit.dart';
import 'package:dony/features/matching/data/models/bid_amendment.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/bid_supplement.dart';
import 'package:dony/features/matching/data/repositories/bid_amendment_repository.dart';
import 'package:dony/features/matching/data/repositories/bid_supplement_repository.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/next_action_card.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/sender_detail_body.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/voyageur_contact_card.dart';
import 'package:dony/features/matching/presentation/widgets/billet/colis_billet.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/presentation/parcel/shopping_parcel_body.dart';
import 'package:dony/features/shopping/presentation/shopping_order_reminder_banner.dart';
import 'package:dony/features/shopping/presentation/shopping_reached_log.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/app_fonts.dart';
import '../../../../helpers/shopping_parcel_test_helpers.dart';

class _MockSupplements extends Mock implements BidSupplementRepository {}

class _MockAmendments extends Mock implements BidAmendmentRepository {}

Finder _section(String name) => find.byKey(ValueKey<String>(name));

void main() {
  late List<LoggedEvent> events;

  setUpAll(() async {
    await initializeDateFormatting('fr');
    await initializeDateFormatting('en');
    await loadAppFonts();
  });

  setUp(() async {
    ShoppingReachedLog.clear();
    events = await registerParcelServices();
  });

  tearDown(() => getIt.reset());

  group('quand', () {
    for (final status in [
      'ACCEPTED',
      'HANDED_OVER',
      'IN_TRANSIT',
      'ARRIVED',
      'COMPLETED',
      'DELIVERED',
    ]) {
      test('$status : un seul écran pour un achat, jamais pour un colis '
          'ordinaire', () {
        expect(ShoppingParcelBody.shows(parcelBid(status: status)), isTrue);
        expect(
          ShoppingParcelBody.shows(
            parcelBid(
              status: status,
              parcelKind: 'STANDARD',
              withShopping: false,
            ),
          ),
          isFalse,
        );
      });
    }

    for (final status in [
      'NEGOTIATING',
      'PENDING',
      'PAYMENT_ESCROWED',
      'AWAITING_PAYMENT',
      'CANCELLED',
      'REJECTED',
      'EXPIRED',
      'NO_SHOW',
      'PARCEL_REFUSED',
      'INCONNU',
    ]) {
      test('$status : la fiche d’avant', () {
        expect(ShoppingParcelBody.shows(parcelBid(status: status)), isFalse);
      });
    }

    test('achat sans bloc shopping : un seul écran quand même', () {
      expect(ShoppingParcelBody.shows(parcelBid(withShopping: false)), isTrue);
    });
  });

  group('titre et phrase', () {
    Future<void> expectHead(
      WidgetTester tester,
      BidModel bid,
      String title,
      String? sentence,
    ) async {
      await pumpParcelBody(tester, bid);
      expect(tester.takeException(), isNull);
      expect(
        tester
            .widget<Text>(find.byKey(const Key('shopping-parcel-title')))
            .data,
        title,
      );
      final line = find.byKey(const Key('shopping-parcel-sentence'));
      expect(line, sentence == null ? findsNothing : findsOneWidget);
      if (sentence != null) {
        expect(tester.widget<Text>(line).data, sentence);
      }
    }

    testWidgets('à commander (D1)', (tester) async {
      await expectHead(
        tester,
        parcelBid(),
        'À commander chez Zara',
        "Jusqu'au dim. 27 déc. Moussa part le mar. 5 janv.",
      );
    });

    testWidgets('à commander, mois écrit en entier : un seul point', (
      tester,
    ) async {
      await expectHead(
        tester,
        parcelBid(
          departureDate: DateTime(2038, 5, 20),
          arrivalDate: DateTime(2038, 5, 21),
          shopping: parcelView(orderBefore: DateTime(2038, 5, 12)),
        ),
        'À commander chez Zara',
        "Jusqu'au mer. 12 mai. Moussa part le jeu. 20 mai.",
      );
    });

    testWidgets('sans nom de boutique ni prénom', (tester) async {
      await expectHead(
        tester,
        parcelBid(
          travelerName: null,
          shopping: parcelView(merchantName: ' ', merchantCode: null),
        ),
        'À commander chez le marchand',
        "Jusqu'au dim. 27 déc. Le voyageur part le mar. 5 janv.",
      );
    });

    testWidgets('dernier jour passé : le dire, et proposer d’annuler', (
      tester,
    ) async {
      await expectHead(
        tester,
        parcelBid(shopping: parcelView(orderBefore: DateTime(2026))),
        'À commander chez Zara',
        'La date limite pour commander, le 1 janv., est passée : votre achat '
            "risque d'arriver après le départ.",
      );
      expect(find.byKey(const Key('shopping-parcel-cancel')), findsOneWidget);
      expect(find.text('Annuler la demande'), findsOneWidget);
    });

    testWidgets('avant le dernier jour : pas de bouton d’annulation', (
      tester,
    ) async {
      await pumpParcelBody(tester, parcelBid());
      expect(find.byKey(const Key('shopping-parcel-cancel')), findsNothing);
    });

    testWidgets('commandé (D3)', (tester) async {
      await expectHead(
        tester,
        orderedParcelBid(),
        'En route vers Moussa',
        'Moussa devrait le recevoir vers le jeu. 31 déc.',
      );
    });

    testWidgets('commandé, date estimée passée : le départ, pas une promesse '
        'dépassée', (tester) async {
      await expectHead(
        tester,
        parcelBid(
          shopping: parcelView(
            orders: [parcelOrder()],
            expectedDeliveryDate: DateTime(2025, 12, 20),
          ),
        ),
        'En route vers Moussa',
        'Moussa part le mar. 5 janv.',
      );
    });

    testWidgets('pas arrivé, départ demain', (tester) async {
      final now = DateTime.now();
      await expectHead(
        tester,
        parcelBid(
          departureDate: DateTime(now.year, now.month, now.day + 1),
          shopping: parcelView(orders: [parcelOrder()]),
        ),
        "Votre colis n'est pas encore arrivé",
        'Moussa part demain.',
      );
    });

    testWidgets('bien arrivé chez le voyageur', (tester) async {
      await expectHead(
        tester,
        parcelBid(
          status: 'HANDED_OVER',
          confirmationCode: '123456',
          shopping: parcelView(
            state: ShoppingState.received,
            orders: [parcelOrder()],
          ),
        ),
        'Bien arrivé chez Moussa',
        'Moussa part le mar. 5 janv.',
      );
    });

    testWidgets('problème signalé', (tester) async {
      await expectHead(
        tester,
        parcelBid(
          shopping: parcelView(
            state: ShoppingState.problem,
            orders: [parcelOrder()],
          ),
        ),
        'Problème signalé',
        'Moussa a signalé un problème à la réception.',
      );
    });

    testWidgets('resté à quai', (tester) async {
      await expectHead(
        tester,
        parcelBid(
          shopping: parcelView(
            state: ShoppingState.deferred,
            orders: [parcelOrder()],
            nextTrip: const ShoppingNextTrip(),
          ),
        ),
        'Resté à Paris',
        "Pas reçu avant le départ : en attente d'un prochain voyage.",
      );
      expect(_section('shopping-deferred'), findsOneWidget);
    });

    testWidgets('resté à quai sans commande : jamais « À commander »', (
      tester,
    ) async {
      await expectHead(
        tester,
        parcelBid(shopping: parcelView(state: ShoppingState.deferred)),
        'Reporté',
        "Pas reçu avant le départ : en attente d'un prochain voyage.",
      );
      expect(_section('address'), findsNothing);
      expect(_section('dates'), findsNothing);
    });

    testWidgets('en route vers la ville', (tester) async {
      await expectHead(
        tester,
        parcelBid(status: 'IN_TRANSIT', confirmationCode: '123456'),
        'En route vers Abidjan',
        'À retirer dès le mer. 6 janv.',
      );
      await expectHead(
        tester,
        parcelBid(
          status: 'IN_TRANSIT',
          confirmationCode: '123456',
          withArrival: false,
        ),
        'En route vers Abidjan',
        'À retirer après le mar. 5 janv.',
      );
    });

    testWidgets('arrivé : qui le retire', (tester) async {
      await expectHead(
        tester,
        parcelBid(status: 'ARRIVED', confirmationCode: '123456'),
        'Arrivé à Abidjan',
        'Fatou peut le retirer avec son code.',
      );
      await expectHead(
        tester,
        parcelBid(
          status: 'ARRIVED',
          confirmationCode: '123456',
          recipientIsSender: true,
        ),
        'Arrivé à Abidjan',
        'Retirez-le avec votre code.',
      );
    });

    testWidgets('arrivé, code bloqué : ne promet pas le retrait', (
      tester,
    ) async {
      await expectHead(
        tester,
        parcelBid(status: 'ARRIVED'),
        'Arrivé à Abidjan',
        null,
      );
    });

    for (final status in ['COMPLETED', 'DELIVERED']) {
      testWidgets('$status : livré', (tester) async {
        await expectHead(tester, parcelBid(status: status), 'Livré', null);
      });
    }

    testWidgets('achat sans bloc shopping : à commander, sans planter', (
      tester,
    ) async {
      await expectHead(
        tester,
        parcelBid(withShopping: false),
        'À commander chez le marchand',
        'Moussa part le mar. 5 janv.',
      );
    });
  });

  group('blocs de l’écran', () {
    testWidgets('à commander : adresse, pas de dates ; commandé : dates, pas '
        'd’adresse', (tester) async {
      await pumpParcelBody(tester, parcelBid());
      expect(_section('address'), findsOneWidget);
      expect(_section('dates'), findsNothing);
      await pumpParcelBody(tester, orderedParcelBid());
      expect(_section('address'), findsNothing);
      expect(_section('dates'), findsOneWidget);
    });

    testWidgets('le billet, la carte voyageur, la prochaine action et le '
        'rappel de commande ne sont plus là', (tester) async {
      for (final bid in [
        parcelBid(),
        orderedParcelBid(),
        parcelBid(status: 'ARRIVED', confirmationCode: '123456'),
      ]) {
        await pumpParcelBody(tester, bid);
        expect(find.byType(ColisBillet), findsNothing);
        expect(find.byType(VoyageurContactCard), findsNothing);
        expect(find.byType(NextActionCard), findsNothing);
        expect(find.byType(ShoppingOrderReminderBanner), findsNothing);
      }
    });

    testWidgets('livré et noté : le badge de l’évaluation reste', (
      tester,
    ) async {
      await pumpParcelBody(
        tester,
        parcelBid(status: 'COMPLETED', senderHasRated: true),
      );
      expect(find.byType(RatingDoneBadge), findsOneWidget);
    });

    testWidgets('étapes franchies par le voyageur : toujours mesurées, une '
        'fois', (tester) async {
      await pumpParcelBody(tester, parcelBid());
      await pumpParcelBody(tester, parcelBid());
      expect(
        [
          for (final (name, properties) in events)
            if (name == AnalyticsEvents.shoppingStepReached)
              properties?['step'],
        ],
        ['agreed', 'booked'],
      );
    });
  });

  group('cas rares, au-dessus des lignes', () {
    void expectAboveLines(WidgetTester tester, Finder card) {
      expect(card, findsOneWidget);
      expect(
        tester.getTopLeft(card).dy,
        lessThan(tester.getTopLeft(_section('lines')).dy),
      );
      expect(tester.takeException(), isNull);
    }

    testWidgets('problème à la réception : la carte du voyageur, une fois', (
      tester,
    ) async {
      await pumpParcelBody(
        tester,
        parcelBid(
          shopping: parcelView(
            state: ShoppingState.problem,
            orders: [parcelOrder()],
            reception: ShoppingReception(
              receivedAt: DateTime(2037, 12, 31),
              conform: false,
              problemReason: ShoppingProblemReason.damaged,
              problemComment: 'Carton ouvert',
            ),
          ),
        ),
      );
      expectAboveLines(tester, _section('reception'));
      expect(find.text('Colis abîmé'), findsOneWidget);
      expect(find.text('Carton ouvert'), findsOneWidget);
      expect(parcelLine('reception'), findsNothing);
    });

    testWidgets('attendre ou annuler, achat resté à quai', (tester) async {
      await pumpParcelBody(
        tester,
        parcelBid(
          shopping: parcelView(
            state: ShoppingState.deferred,
            orders: [parcelOrder()],
            nextTrip: const ShoppingNextTrip(),
          ),
        ),
      );
      expectAboveLines(tester, _section('shopping-deferred'));
      expect(find.byKey(const Key('shopping-deferred-wait')), findsOneWidget);
    });

    for (final (name, bid) in [
      ('bloqué', parcelBid(status: 'IN_TRANSIT')),
      (
        'expiré',
        parcelBid(
          status: 'ARRIVED',
          confirmationCode: '123456',
          pickupCodeRenewalNeeded: true,
        ),
      ),
    ]) {
      testWidgets('code de retrait $name : en demander un nouveau, sans ligne '
          '« Code de retrait »', (tester) async {
        await pumpParcelBody(tester, bid);
        expectAboveLines(tester, find.byKey(const Key('talon-blocked-code')));
        expect(
          find.byKey(const Key('talon-generate-new-code')),
          findsOneWidget,
        );
        expect(parcelLine('code'), findsNothing);
      });
    }

    testWidgets('pas de code à l’étape « accepté » : ni ligne ni blocage', (
      tester,
    ) async {
      await pumpParcelBody(tester, parcelBid());
      expect(find.byKey(const Key('talon-blocked-code')), findsNothing);
      expect(parcelLine('code'), findsNothing);
    });

    testWidgets('consignes de retrait du voyageur', (tester) async {
      await pumpParcelBody(
        tester,
        parcelBid(
          status: 'ARRIVED',
          confirmationCode: '123456',
          arrivalInstructions: 'Appeler avant de venir',
        ),
      );
      expectAboveLines(tester, _section('info-arrival'));
    });

    testWidgets('destinataire à remplacer : tuile « À traiter »', (
      tester,
    ) async {
      await pumpParcelBody(
        tester,
        parcelBid(
          recipientDesignatedByUsername: true,
          recipientAppStatus: 'DECLINED',
          trackingToken: 'jeton',
        ),
      );
      expectAboveLines(tester, _section('todo'));
      expect(find.text('À traiter'), findsOneWidget);
    });

    const supplement = BidSupplement(
      id: 'sup-1',
      status: BidSupplementStatus.proposed,
      grossAmount: 17,
      blocksHandover: true,
    );
    const amendment = BidAmendment(
      id: 'am-1',
      status: BidAmendmentStatus.proposed,
      rail: 'CASH',
      addedWeightKg: 3,
      grossAmount: 26.8,
    );

    void registerRequests() {
      getIt
        ..registerFactory<SupplementActionCubit>(
          () => SupplementActionCubit(_MockSupplements(), getIt()),
        )
        ..registerFactory<AmendmentActionCubit>(
          () => AmendmentActionCubit(_MockAmendments(), getIt()),
        );
    }

    double offset(WidgetTester tester) => tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position
        .pixels;

    testWidgets('supplément demandé : à traiter, et amené à l’écran par '
        '?action=supplement', (tester) async {
      registerRequests();
      await pumpParcelBody(tester, parcelBid(supplement: supplement));
      expectAboveLines(tester, _section('todo'));
      expect(offset(tester), 0);
      await tester.pumpWidget(const SizedBox.shrink());
      await pumpParcelBody(
        tester,
        parcelBid(supplement: supplement),
        size: const Size(390, 380),
        focusSupplement: true,
      );
      expect(offset(tester), greaterThan(0));
    });

    testWidgets('?action=amendment : la feuille s’ouvre, une seule fois', (
      tester,
    ) async {
      registerRequests();
      await pumpParcelBody(
        tester,
        parcelBid(amendments: const [amendment]),
        focusAmendment: true,
      );
      expect(find.byType(BottomSheet), findsOneWidget);
      Navigator.of(tester.element(find.byType(BottomSheet))).pop();
      await tester.pumpAndSettle();
      await pumpParcelBody(
        tester,
        parcelBid(amendments: const [amendment]),
        focusAmendment: true,
      );
      expect(find.byType(BottomSheet), findsNothing);
    });
  });

  group('pied, à commander', () {
    testWidgets('« C’est commandé » ouvre la feuille de commande', (
      tester,
    ) async {
      await pumpParcelBody(
        tester,
        parcelBid(),
        size: const Size(390, 844),
        footer: true,
      );
      expect(find.text('Commander chez Zara'), findsOneWidget);
      await tester.tap(find.byKey(const Key('shopping-footer-ordered')));
      await tester.pumpAndSettle();
      expect(find.text("C'est commandé ?"), findsOneWidget);
    });

    testWidgets('commandé : plus de pied', (tester) async {
      await pumpParcelBody(tester, orderedParcelBid(), footer: true);
      expect(find.byKey(const Key('shopping-footer-ordered')), findsNothing);
      expect(find.byKey(const Key('shopping-footer-shop')), findsNothing);
    });
  });

  group('replay de session', () {
    testWidgets('adresse, numéro, articles et prix restent masqués', (
      tester,
    ) async {
      void expectMasked(String text) => expect(
        find.ancestor(
          of: find.textContaining(text),
          matching: find.byType(DonyReplayMask),
        ),
        findsWidgets,
        reason: text,
      );
      await pumpParcelBody(tester, parcelBid());
      for (final text in [
        'Moussa Diop',
        '12 rue des Lilas',
        '75012 Paris',
        '+33 6 00 00 00 57',
        '75,90',
        '40\u00a0€',
        'Fatou',
      ]) {
        expectMasked(text);
      }
      await pumpParcelBody(tester, orderedParcelBid());
      expectMasked('Robe longue plissée');
    });
  });
}
