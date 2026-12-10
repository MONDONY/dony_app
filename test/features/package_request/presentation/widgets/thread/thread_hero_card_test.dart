import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/features/package_request/data/models/negotiation_thread.dart';
import 'package:dony/features/package_request/presentation/widgets/thread/thread_hero_card.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../../helpers/l10n_test_helpers.dart';

NegotiationThread _thread({
  required NegotiationThreadStatus status,
  double price = 42,
  int rounds = 1,
  int roundsRemaining = 3,
  bool canAccept = false,
  bool canCounter = false,
}) => NegotiationThread(
  id: 't1',
  packageRequestId: 'pr1',
  travelerId: 'traveler-1',
  travelerTravelDate: DateTime(2026, 6, 15),
  travelerAvailableKg: 10,
  status: status,
  currentPriceEur: price,
  roundsCount: rounds,
  roundsRemaining: roundsRemaining,
  canAccept: canAccept,
  canCounter: canCounter,
  lastActivityAt: DateTime(2026, 5, 11, 10),
  createdAt: DateTime(2026, 5, 11, 9),
  messages: const [],
);

void main() {
  // Épingle le taux de commission : ces tests assertent des montants
  // calculés à 12 % (indépendants du défaut kDonyCommissionRateDefault).
  setUpAll(() => setDonyCommissionRate(0.12));
  tearDownAll(() => setDonyCommissionRate(kDonyCommissionRateDefault));

  Widget wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

  group('ThreadStatusVariant.fromThread', () {
    test('mappe les 7 statuts vers les 5 variants', () {
      expect(
        ThreadStatusVariant.fromThread(NegotiationThreadStatus.open),
        ThreadStatusVariant.open,
      );
      expect(
        ThreadStatusVariant.fromThread(NegotiationThreadStatus.awaitingTrip),
        ThreadStatusVariant.awaitingTrip,
      );
      expect(
        ThreadStatusVariant.fromThread(NegotiationThreadStatus.awaitingPayment),
        ThreadStatusVariant.awaitingPayment,
      );
      expect(
        ThreadStatusVariant.fromThread(NegotiationThreadStatus.awaitingDeposit),
        ThreadStatusVariant.awaitingDeposit,
      );
      expect(
        ThreadStatusVariant.fromThread(NegotiationThreadStatus.accepted),
        ThreadStatusVariant.accepted,
      );
      expect(
        ThreadStatusVariant.fromThread(NegotiationThreadStatus.rejected),
        ThreadStatusVariant.terminal,
      );
      expect(
        ThreadStatusVariant.fromThread(NegotiationThreadStatus.autoRejected),
        ThreadStatusVariant.terminal,
      );
      expect(
        ThreadStatusVariant.fromThread(NegotiationThreadStatus.expired),
        ThreadStatusVariant.terminal,
      );
    });
  });

  group('ThreadStatusVariant.awaitingDeposit', () {
    test('reprend le visuel violet de awaitingPayment', () {
      expect(
        ThreadStatusVariant.awaitingDeposit.shadowColor,
        ThreadStatusVariant.awaitingPayment.shadowColor,
      );
      expect(
        ThreadStatusVariant.awaitingDeposit.background,
        ThreadStatusVariant.awaitingPayment.background,
      );
    });

    test('libellés : pastille « Dépôt », prix « Dépôt en cours »', () {
      final l = lookupAppLocalizations(AppL10n.fr);
      expect(ThreadStatusVariant.awaitingDeposit.badge(l), 'Dépôt');
      expect(
        ThreadStatusVariant.awaitingDeposit.priceLabel(l),
        'Dépôt en cours',
      );
      expect(ThreadStatusVariant.awaitingDeposit.iconAsset, 'smartphone');
    });

    testWidgets('la carte affiche « Dépôt en cours » et « Dépôt »', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          ThreadHeroCard(
            thread: _thread(status: NegotiationThreadStatus.awaitingDeposit),
            statusVariant: ThreadStatusVariant.awaitingDeposit,
            isTraveler: false,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Dépôt en cours'), findsOneWidget);
      expect(find.text('Dépôt'), findsOneWidget);
    });
  });

  group('ThreadHeroCard rendering', () {
    testWidgets(
      'traveler — affiche prix net "Vous recevez X €" + label "EN COURS" + Round X/5 pour OPEN',
      (tester) async {
        await tester.pumpWidget(
          wrap(
            ThreadHeroCard(
              thread: _thread(status: NegotiationThreadStatus.open),
              statusVariant: ThreadStatusVariant.open,
              isTraveler: true,
            ),
          ),
        );
        await tester.pumpAndSettle();
        // Traveler sees net: "Vous recevez 42,00 €"
        expect(find.text('Vous recevez 42,00\u00A0€'), findsOneWidget);
        expect(find.text('En cours'), findsOneWidget);
        expect(find.text('Round 1/5'), findsOneWidget);
        expect(find.text('Prix actuel'), findsOneWidget);
        // No last-round warning when roundsRemaining > 0
        expect(
          find.text('⚠ Dernier round : Accepter ou Refuser uniquement'),
          findsNothing,
        );
      },
    );

    testWidgets('sender — affiche prix gross "Vous payez X €" pour OPEN', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          ThreadHeroCard(
            thread: _thread(status: NegotiationThreadStatus.open),
            statusVariant: ThreadStatusVariant.open,
            isTraveler: false,
          ),
        ),
      );
      await tester.pumpAndSettle();
      // Sender sees gross: 42 * 1.12 = 47.04
      expect(find.text('Vous payez 47,04\u00A0€'), findsOneWidget);
    });

    testWidgets('affiche alerte dernier round quand roundsRemaining == 0', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          ThreadHeroCard(
            thread: _thread(
              status: NegotiationThreadStatus.open,
              rounds: 5,
              roundsRemaining: 0,
            ),
            statusVariant: ThreadStatusVariant.open,
            isTraveler: true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('⚠ Dernier round : Accepter ou Refuser uniquement'),
        findsOneWidget,
      );
    });

    testWidgets('pas d\'alerte dernier round pour statut non-OPEN', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          ThreadHeroCard(
            thread: _thread(
              status: NegotiationThreadStatus.awaitingTrip,
              roundsRemaining: 0,
            ),
            statusVariant: ThreadStatusVariant.awaitingTrip,
            isTraveler: true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('⚠ Dernier round : Accepter ou Refuser uniquement'),
        findsNothing,
      );
    });

    testWidgets('label "ATT. TRAJET" pour AWAITING_TRIP', (tester) async {
      await tester.pumpWidget(
        wrap(
          ThreadHeroCard(
            thread: _thread(
              status: NegotiationThreadStatus.awaitingTrip,
              rounds: 3,
            ),
            statusVariant: ThreadStatusVariant.awaitingTrip,
            isTraveler: true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Att. trajet'), findsOneWidget);
      expect(find.text('Accord trouvé'), findsOneWidget);
      expect(find.text('Round 3/5'), findsOneWidget);
    });

    testWidgets('label "PAIEMENT" pour AWAITING_PAYMENT', (tester) async {
      await tester.pumpWidget(
        wrap(
          ThreadHeroCard(
            thread: _thread(status: NegotiationThreadStatus.awaitingPayment),
            statusVariant: ThreadStatusVariant.awaitingPayment,
            isTraveler: true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Paiement'), findsOneWidget);
      expect(find.text('À régler'), findsOneWidget);
    });

    testWidgets('label "ACCEPTÉE" pour ACCEPTED', (tester) async {
      await tester.pumpWidget(
        wrap(
          ThreadHeroCard(
            thread: _thread(status: NegotiationThreadStatus.accepted),
            statusVariant: ThreadStatusVariant.accepted,
            isTraveler: true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Acceptée'), findsOneWidget);
      expect(find.text('Demande acceptée'), findsOneWidget);
    });

    testWidgets('label "TERMINÉ" pour rejected', (tester) async {
      await tester.pumpWidget(
        wrap(
          ThreadHeroCard(
            thread: _thread(status: NegotiationThreadStatus.rejected),
            statusVariant: ThreadStatusVariant.terminal,
            isTraveler: true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Terminé'), findsOneWidget);
      expect(find.text('Prix final'), findsOneWidget);
    });
  });

  group('en anglais', () {
    testWidgets(
      'label "IN PROGRESS" + "CURRENT PRICE" + "Round 1/5" pour OPEN',
      (tester) async {
        useEnglish();
        await tester.pumpWidget(
          wrap(
            ThreadHeroCard(
              thread: _thread(status: NegotiationThreadStatus.open),
              statusVariant: ThreadStatusVariant.open,
              isTraveler: true,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('In progress'), findsOneWidget);
        expect(find.text('Current price'), findsOneWidget);
        expect(find.text('Round 1/5'), findsOneWidget);
      },
    );

    testWidgets('alerte dernier round traduite', (tester) async {
      useEnglish();
      await tester.pumpWidget(
        wrap(
          ThreadHeroCard(
            thread: _thread(
              status: NegotiationThreadStatus.open,
              rounds: 5,
              roundsRemaining: 0,
            ),
            statusVariant: ThreadStatusVariant.open,
            isTraveler: true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('⚠ Last round: Accept or Decline only'), findsOneWidget);
    });

    test('libellés Dépôt traduits', () {
      final l = lookupAppLocalizations(AppL10n.en);
      expect(ThreadStatusVariant.awaitingDeposit.badge(l), 'Deposit');
      expect(
        ThreadStatusVariant.awaitingDeposit.priceLabel(l),
        'Deposit in progress',
      );
    });
  });
}
