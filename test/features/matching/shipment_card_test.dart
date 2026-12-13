import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/presentation/widgets/parcel_status_pill.dart';
import 'package:dony/features/matching/presentation/widgets/shipment_card.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import '../../helpers/l10n_test_helpers.dart';
import '../../helpers/shopping_fiche_test_helpers.dart';

BidModel _bid(String status) => BidModel.fromJson({
  'id': 'b1',
  'announcementId': 'a1',
  'senderId': 's1',
  'status': status,
  'weightKg': 4.5,
  'recipientName': 'Mariama D.',
  'departureCity': 'Paris',
  'arrivalCity': 'Dakar',
  'travelerName': 'Ibrahima Diallo',
  'departureDate': DateTime.now()
      .add(const Duration(days: 3))
      .toIso8601String(),
  // Required fields discovered in BidModel constructor:
  'createdAt': DateTime.now().toIso8601String(),
  'updatedAt': DateTime.now().toIso8601String(),
});

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr');
  });

  testWidgets('affiche la date du trajet (Départ dans 3 jours)', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(ShipmentCard(bid: _bid('ACCEPTED'), onTap: () {}, index: 0)),
    );
    await tester.pump(const Duration(milliseconds: 600));

    // La date du départ, absente auparavant, doit désormais figurer sur la carte.
    expect(find.textContaining('Départ dans 3 jours'), findsOneWidget);
  });

  testWidgets('IN_TRANSIT : stepper étape 2, badge transit', (tester) async {
    await tester.pumpWidget(
      _wrap(ShipmentCard(bid: _bid('IN_TRANSIT'), onTap: () {}, index: 0)),
    );
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.textContaining('En transit'), findsOneWidget);
    expect(find.byType(ShipmentStepper), findsOneWidget);
    expect(find.textContaining('4,5 kg'), findsOneWidget);
    expect(find.textContaining('Mariama'), findsOneWidget);
    expect(find.textContaining('Ibrahima'), findsOneWidget);
  });

  testWidgets('PENDING : pas de stepper (pré-acceptation)', (tester) async {
    await tester.pumpWidget(
      _wrap(ShipmentCard(bid: _bid('PENDING'), onTap: () {}, index: 0)),
    );
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.byType(ShipmentStepper), findsNothing);
    expect(find.textContaining('En attente'), findsOneWidget);
  });

  test('shipmentStepFor mappe les statuts vers les étapes', () {
    expect(shipmentStepFor('ACCEPTED'), 1);
    expect(shipmentStepFor('HANDED_OVER'), 2);
    expect(shipmentStepFor('IN_TRANSIT'), 2);
    expect(shipmentStepFor('ARRIVED'), 3);
    expect(shipmentStepFor('COMPLETED'), 4);
    expect(shipmentStepFor('PENDING'), isNull);
    expect(shipmentStepFor('AWAITING_PAYMENT'), isNull);
  });

  testWidgets('ARRIVED : stepper étape 3, badge arrivé', (tester) async {
    await tester.pumpWidget(
      _wrap(ShipmentCard(bid: _bid('ARRIVED'), onTap: () {}, index: 0)),
    );
    await tester.pump(const Duration(milliseconds: 600));

    // Pastille de statut (« Arrivé » figure aussi dans le stepper et le
    // sous-titre).
    expect(
      find.descendant(
        of: find.byType(ParcelStatusPill),
        matching: find.text('Arrivé'),
      ),
      findsOneWidget,
    );
    expect(find.byType(ShipmentStepper), findsOneWidget);
    expect(find.textContaining('Arrivé, prêt à être récupéré'), findsOneWidget);
  });

  group('date de départ lointaine — non-régression du motif (yMMMEd)', () {
    BidModel bidWithDate(DateTime date) => BidModel.fromJson({
      'id': 'b-far',
      'announcementId': 'a1',
      'senderId': 's1',
      'status': 'ACCEPTED',
      'weightKg': 4.5,
      'departureCity': 'Paris',
      'arrivalCity': 'Dakar',
      'departureDate': date.toIso8601String(),
      'createdAt': DateTime.now().toIso8601String(),
      'updatedAt': DateTime.now().toIso8601String(),
    });

    testWidgets('fr : plus de 6 jours → même rendu que DateFormat.yMMMEd(fr)', (
      tester,
    ) async {
      final farDate = DateTime.now().add(const Duration(days: 20));
      await tester.pumpWidget(
        _wrap(ShipmentCard(bid: bidWithDate(farDate), onTap: () {}, index: 0)),
      );
      await tester.pump(const Duration(milliseconds: 600));

      expect(
        find.text(DateFormat.yMMMEd('fr').format(farDate)),
        findsOneWidget,
      );
    });

    testWidgets('en : plus de 6 jours → même rendu que DateFormat.yMMMEd(en)', (
      tester,
    ) async {
      useEnglish();
      final farDate = DateTime.now().add(const Duration(days: 20));
      await tester.pumpWidget(
        _wrap(ShipmentCard(bid: bidWithDate(farDate), onTap: () {}, index: 0)),
      );
      await tester.pump(const Duration(milliseconds: 600));

      expect(
        find.text(DateFormat.yMMMEd('en').format(farDate)),
        findsOneWidget,
      );
    });
  });

  // Achat en ligne : le badge suit la frise (« À commander », « Commandé »…),
  // jamais « À remettre ».
  group('achat en ligne : badge aligné sur la frise', () {
    String? pillLabel(WidgetTester tester) => tester
        .widget<Text>(
          find.descendant(
            of: find.byType(ParcelStatusPill),
            matching: find.byType(Text),
          ),
        )
        .data;

    Future<void> pumpCard(WidgetTester tester, BidModel bid) async {
      await tester.pumpWidget(
        _wrap(ShipmentCard(bid: bid, onTap: () {}, index: 0)),
      );
      await tester.pump(const Duration(milliseconds: 600));
    }

    for (final (label, state, orders, expected) in [
      ('sans commande', ShoppingState.consented, false, 'À commander'),
      ('commandé', ShoppingState.consented, true, 'Commandé'),
      ('reçu', ShoppingState.received, true, 'Reçu'),
      ('reporté', ShoppingState.deferred, true, 'Reporté'),
      ('problème', ShoppingState.problem, true, 'Problème signalé'),
    ]) {
      testWidgets('accepté, $label : badge « $expected »', (tester) async {
        await pumpCard(
          tester,
          shoppingTestBid(
            shopping: shoppingTestView(
              state: state,
              receptionAddress: null,
              orders: orders ? [shoppingTestOrder()] : const [],
            ),
          ),
        );
        expect(pillLabel(tester), expected);
        expect(find.text('À remettre'), findsNothing);
      });
    }

    testWidgets('en route : badge habituel', (tester) async {
      await pumpCard(tester, shoppingTestBid(status: 'IN_TRANSIT'));
      expect(pillLabel(tester), 'En transit');
    });

    testWidgets('colis ordinaire accepté : « À remettre », comme avant', (
      tester,
    ) async {
      await pumpCard(tester, _bid('ACCEPTED'));
      expect(pillLabel(tester), 'À remettre');
    });
  });

  group('traductions', () {
    testWidgets('en anglais : badge, ligne poids/destinataire, CTA, stepper', (
      tester,
    ) async {
      useEnglish();
      await tester.pumpWidget(
        _wrap(ShipmentCard(bid: _bid('IN_TRANSIT'), onTap: () {}, index: 0)),
      );
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('In transit'), findsOneWidget);
      expect(find.text('Track the parcel →'), findsOneWidget);
      // Décimale au point en anglais (avant ce correctif, la virgule
      // française restait figée par un `replaceAll('.', ',')`).
      expect(find.textContaining('Parcel 4.5 kg'), findsOneWidget);
      expect(find.textContaining('for Mariama'), findsOneWidget);
      expect(find.text('Handed over'), findsOneWidget);
      expect(find.text('On the way'), findsOneWidget);
      expect(find.text('On the way to Dakar'), findsOneWidget);
      expect(find.text('Delivery'), findsOneWidget);
    });

    testWidgets('en anglais : ACCEPTED → "DROP-OFF DUE" et "View the QR →"', (
      tester,
    ) async {
      useEnglish();
      await tester.pumpWidget(
        _wrap(ShipmentCard(bid: _bid('ACCEPTED'), onTap: () {}, index: 0)),
      );
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('Drop-off due'), findsOneWidget);
      expect(find.text('View the QR →'), findsOneWidget);
      expect(find.text('Drop-off with the traveler coming up'), findsOneWidget);
    });

    testWidgets('en anglais : REJECTED → badge "DECLINED"', (tester) async {
      useEnglish();
      await tester.pumpWidget(
        _wrap(ShipmentCard(bid: _bid('REJECTED'), onTap: () {}, index: 0)),
      );
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('Declined'), findsOneWidget);
    });

    testWidgets('en anglais : PENDING → badge "PENDING"', (tester) async {
      useEnglish();
      await tester.pumpWidget(
        _wrap(ShipmentCard(bid: _bid('PENDING'), onTap: () {}, index: 0)),
      );
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('Pending'), findsOneWidget);
    });
  });
}
