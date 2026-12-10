import 'package:dony/core/design/theme/app_theme.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/presentation/widgets/billet/billet_route.dart';
import 'package:dony/features/matching/presentation/widgets/billet/billet_status_stamp.dart';
import 'package:dony/features/matching/presentation/widgets/billet/billet_talon.dart';
import 'package:dony/features/matching/presentation/widgets/billet/colis_billet.dart';
import 'package:dony/features/matching/presentation/widgets/billet_perforation.dart';
import 'package:dony/features/matching/presentation/widgets/shipment_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../../../helpers/l10n_test_helpers.dart';

BidModel _bid({
  String status = 'ACCEPTED',
  DateTime? departureDate,
  String? departureTime,
  String? trackingNumber = 'DON-3TSTR9VH',
}) => BidModel(
  id: 'bid-1',
  announcementId: 'a-1',
  senderId: 's-1',
  weightKg: 5,
  status: status,
  createdAt: DateTime(2026, 5),
  updatedAt: DateTime(2026, 5),
  trackingNumber: trackingNumber,
  departureCity: 'Paris',
  arrivalCity: 'Abidjan',
  departureDate: departureDate,
  departureTime: departureTime,
);

Future<void> _pump(WidgetTester tester, BidModel bid, bool isSender) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(
        body: ColisBillet(bid: bid, isSender: isSender),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  testWidgets('carte d\'état : état en grand, étapes, talon dessous, plus de '
      'billet (nouveau style, lot 2b)', (tester) async {
    // isSender: false → talon voyageur, sans bloc : la bande du numéro de
    // suivi seule à partir de la remise.
    await _pump(tester, _bid(status: 'HANDED_OVER'), false);
    expect(find.byType(BilletStatusStamp), findsOneWidget);
    expect(find.byType(BilletTalon), findsOneWidget);
    expect(find.byType(BilletPerforation), findsNothing);
    expect(find.text('YADONY · TRANSPORT DE COLIS'), findsNothing);
    expect(find.text('Ce colis est'), findsOneWidget);
    expect(find.byType(ShipmentStepper), findsOneWidget);
    // « En route » : état en grand et étape du suivi.
    expect(find.text('En route'), findsWidgets);
    // Le talon est sous la carte d'état, plus dedans.
    expect(
      tester.getRect(find.byType(BilletTalon)).top,
      greaterThan(tester.getRect(find.byType(BilletDates)).bottom),
    );
    expect(find.text('Numéro de suivi'), findsOneWidget);
    expect(find.textContaining('Paris'), findsWidgets);
  });

  // Voyageur, colis accepté : numéro de suivi masqué avant la remise et plus
  // de bouton « Lire les QR des étapes » ; le talon n'a rien à montrer.
  testWidgets('voyageur + ACCEPTED → carte d\'état seule, sans talon', (
    tester,
  ) async {
    await _pump(tester, _bid(), false);
    expect(find.text('Confirmé'), findsOneWidget);
    expect(find.text('Remise au voyageur à venir'), findsOneWidget);
    expect(find.textContaining('Paris'), findsWidgets);
    expect(find.byType(BilletTalon), findsNothing);
  });

  // Décision du propriétaire : plus de « QR du colis » dans le talon de
  // l'expéditeur avant la remise (le footer porte « Afficher le QR de
  // remise ») ; le talon garde le numéro de suivi, ou disparaît.
  testWidgets('expéditeur + ACCEPTED avec numéro → bande de suivi seule', (
    tester,
  ) async {
    await _pump(tester, _bid(), true);
    expect(find.byType(BilletTalon), findsOneWidget);
    expect(find.text('Votre colis est'), findsOneWidget);
    expect(find.text('Numéro de suivi'), findsOneWidget);
    expect(find.textContaining('QR du colis'), findsNothing);
  });

  testWidgets('expéditeur + ACCEPTED sans numéro → ni talon ni perforation', (
    tester,
  ) async {
    await _pump(tester, _bid(trackingNumber: null), true);
    expect(find.byType(BilletTalon), findsNothing);
    expect(find.byType(BilletPerforation), findsNothing);
  });

  testWidgets('sender + PENDING → placeholder hourglass visible', (
    tester,
  ) async {
    // isSender: true + PENDING renders _PendingPlaceholder — no BLoC needed.
    await _pump(tester, _bid(status: 'PENDING'), true);
    expect(find.byType(BilletStatusStamp), findsOneWidget);
    expect(find.byType(BilletTalon), findsOneWidget);
    // Colis carte pas encore payé : c'est l'expéditeur qui doit agir
    // (FLUTTER-G7), pas le voyageur.
    expect(find.text('En attente de votre paiement'), findsOneWidget);
    // Tampon cohérent avec le talon : « À payer ».
    expect(find.text('À payer'), findsOneWidget);
  });

  testWidgets('affiche le corridor départ → arrivée', (tester) async {
    await _pump(tester, _bid(), false);
    expect(find.textContaining('Paris'), findsWidgets);
    expect(find.textContaining('Abidjan'), findsWidgets);
    // Plus de codes d'aéroport : les villes en clair.
    expect(find.text('CDG'), findsNothing);
    expect(find.text('ABJ'), findsNothing);
    expect(find.byKey(const Key('billet_departure_city')), findsOneWidget);
  });

  testWidgets('REJECTED → tampon de statut avec label correct', (tester) async {
    await _pump(tester, _bid(status: 'REJECTED'), false);
    expect(find.byType(BilletStatusStamp), findsOneWidget);
    // Label shown by BilletStatusStamp for REJECTED
    expect(find.text('Refusé'), findsOneWidget);
  });

  testWidgets('COMPLETED → « Livré » en grand, plus de bloc « Colis livré »', (
    tester,
  ) async {
    await _pump(tester, _bid(status: 'COMPLETED'), false);
    expect(find.text('Livré'), findsOneWidget);
    expect(find.text('Livré à destination'), findsOneWidget);
    expect(find.text('Colis livré'), findsNothing);
    expect(find.text('Numéro de suivi'), findsOneWidget);
    expect(find.text('DON-3TSTR9VH'), findsOneWidget);
  });

  // Régression staging : le rôle (isSender, déjà porté par ColisBillet)
  // atteint bien BilletStatusStamp de bout en bout — pas seulement testé en
  // isolation dans billet_status_stamp_test.dart.
  testWidgets(
    'voyageur + AWAITING_PAYMENT → tampon "Paiement en attente", jamais '
    '"À payer"',
    (tester) async {
      await _pump(tester, _bid(status: 'AWAITING_PAYMENT'), false);
      expect(find.text('Paiement en attente'), findsOneWidget);
      expect(find.text('À payer'), findsNothing);
    },
  );

  testWidgets('expéditeur + AWAITING_PAYMENT → tampon "À payer" (inchangé)', (
    tester,
  ) async {
    await _pump(tester, _bid(status: 'AWAITING_PAYMENT'), true);
    expect(find.text('À payer'), findsOneWidget);
  });

  group('date de départ — non-régression du motif (DateFormat.MMMd)', () {
    setUpAll(() async {
      await initializeDateFormatting('fr');
      await initializeDateFormatting('en');
    });

    testWidgets(
      'fr : le 5 mars (zéro de tête) rend "5 mars", comme l\'ancien motif fixe',
      (tester) async {
        await _pump(
          tester,
          _bid(departureDate: DateTime(2026, 3, 5), departureTime: '09:05:00'),
          false,
        );
        expect(find.textContaining('5 mars · 09:05'), findsOneWidget);
      },
    );

    testWidgets('en : le 5 mars rend "Mar 5" (squelette MMMd anglais)', (
      tester,
    ) async {
      useEnglish();
      await _pump(
        tester,
        _bid(departureDate: DateTime(2026, 3, 5), departureTime: '09:05:00'),
        false,
      );
      expect(find.textContaining('Mar 5 · 09:05'), findsOneWidget);
    });
  });

  group('traductions', () {
    testWidgets(
      'en anglais : phrase d\'intro, labels Departure/Arrival, statut Delivered',
      (tester) async {
        useEnglish();
        await _pump(tester, _bid(status: 'COMPLETED'), false);
        expect(find.text('YADONY · PARCEL TRANSPORT'), findsNothing);
        expect(find.text('This parcel is'), findsOneWidget);
        expect(find.text('Departure'), findsOneWidget);
        expect(find.text('Arrival'), findsOneWidget);
        expect(find.text('Delivered'), findsOneWidget);
        expect(find.text('Tracking number'), findsOneWidget);
      },
    );
  });
}
