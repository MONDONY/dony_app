import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/features/package_request/bloc/negotiation_bloc.dart';
import 'package:dony/features/package_request/data/models/linked_trip_summary.dart';
import 'package:dony/features/package_request/data/models/negotiation_message.dart';
import 'package:dony/features/package_request/data/models/negotiation_thread.dart';
import 'package:dony/features/package_request/data/models/payment_method.dart';
import 'package:dony/features/package_request/presentation/widgets/thread/thread_state_banner.dart';
import 'package:dony/features/package_request/presentation/widgets/thread/thread_state_cta_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../../helpers/commission_grid_test_doubles.dart';
import '../../../../../helpers/l10n_test_helpers.dart';

class _MockNegotiationBloc extends MockBloc<NegotiationEvent, NegotiationState>
    implements NegotiationBloc {}

const String _viewerSender = 'sender-viewer';
const String _viewerTraveler = 'traveler-1';

NegotiationThread _thread({
  required NegotiationThreadStatus status,
  bool lastFromViewer = false,
  String viewer = _viewerSender,
  bool canAccept = false,
  bool canCounter = true,
  PaymentMethod? paymentMethod,
  String? materializedBidId,
  bool canNudge = false,
  DateTime? depositExpiresAt,
  double price = 38,
  double? grossPriceEur,
  String? commissionGridId,
  double? travelerCashCommissionEur,
  DateTime? autoReminderSentAt,
  String? travelerName,
  String? senderName,
  LinkedTripSummary? linkedTrip,
}) {
  final messages = <NegotiationMessage>[
    NegotiationMessage(
      id: 'm1',
      threadId: 't1',
      fromUserId: lastFromViewer ? viewer : 'other-user',
      kind: NegotiationMessageKind.counter,
      proposedPriceEur: 38,
      createdAt: DateTime(2026, 5, 11, 10),
    ),
  ];
  return NegotiationThread(
    id: 't1',
    packageRequestId: 'pr1',
    travelerId: 'traveler-1',
    travelerTravelDate: DateTime(2026, 6, 15),
    travelerAvailableKg: 10,
    status: status,
    currentPriceEur: price,
    grossPriceEur: grossPriceEur,
    commissionGridId: commissionGridId,
    travelerCashCommissionEur: travelerCashCommissionEur,
    roundsCount: 1,
    canAccept: canAccept,
    canCounter: canCounter,
    lastActivityAt: DateTime(2026, 5, 11, 10),
    createdAt: DateTime(2026, 5, 11, 9),
    messages: messages,
    departureCity: linkedTrip == null ? null : 'Paris',
    arrivalCity: linkedTrip == null ? null : 'Thiès',
    linkedTrip: linkedTrip,
    paymentMethod: paymentMethod,
    materializedBidId: materializedBidId,
    canNudge: canNudge,
    depositExpiresAt: depositExpiresAt,
    autoReminderSentAt: autoReminderSentAt,
    travelerName: travelerName,
    senderName: senderName,
  );
}

void main() {
  // Épingle le taux de commission : ces tests assertent des montants
  // calculés à 12 % (indépendants du défaut kDonyCommissionRateDefault).
  setUpAll(() {
    setDonyCommissionRate(0.12);
    // `verifyNever(bloc.add(any()))` a besoin d'une valeur de repli typée.
    registerFallbackValue(const NegotiationFetchRequested('fallback'));
  });
  tearDownAll(() => setDonyCommissionRate(kDonyCommissionRateDefault));

  late _MockNegotiationBloc bloc;

  setUp(() {
    bloc = _MockNegotiationBloc();
    when(() => bloc.state).thenReturn(const NegotiationInitial());
    when(
      () => bloc.stream,
    ).thenAnswer((_) => const Stream<NegotiationState>.empty());
  });

  Widget wrap(NegotiationThread thread, String viewerUserId) => MaterialApp(
    theme: AppTheme.light(),
    home: BlocProvider<NegotiationBloc>.value(
      value: bloc,
      child: Scaffold(
        body: ThreadStateCtaBar(
          thread: thread,
          viewerUserId: viewerUserId,
          actionInProgress: false,
        ),
      ),
    ),
  );

  // Variante avec GoRouter pour vérifier la navigation vers /bids/:bidId et
  // vers les écrans mobile money. Chaque route poussée est consignée dans
  // `pushedLocations` ; le stub d'attente sait se fermer en `pop(true)`
  // (séquestré) ou `pop(false)` (expiré), comme le fait le vrai écran.
  String? lastPushedLocation;
  final pushedLocations = <String>[];
  Widget wrapRouter(NegotiationThread thread, String viewerUserId) {
    lastPushedLocation = null;
    pushedLocations.clear();
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => BlocProvider<NegotiationBloc>.value(
            value: bloc,
            child: Scaffold(
              body: ThreadStateCtaBar(
                thread: thread,
                viewerUserId: viewerUserId,
                actionInProgress: false,
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/bids/:bidId',
          builder: (context, state) {
            lastPushedLocation = state.uri.toString();
            return const Scaffold(body: Text('Bid detail'));
          },
        ),
        GoRoute(
          path: '/negotiations/:id/mobile-money/awaiting',
          builder: (ctx, state) {
            lastPushedLocation = state.uri.toString();
            pushedLocations.add(state.uri.toString());
            return Scaffold(
              body: Column(
                children: [
                  const Text('Awaiting stub'),
                  ElevatedButton(
                    key: const Key('deposit-ok'),
                    onPressed: () => ctx.pop(true),
                    child: const Text('séquestré'),
                  ),
                  ElevatedButton(
                    key: const Key('deposit-expired'),
                    onPressed: () => ctx.pop(false),
                    child: const Text('expiré'),
                  ),
                ],
              ),
            );
          },
        ),
        GoRoute(
          path: '/negotiations/:id/paid',
          builder: (_, state) {
            pushedLocations.add(state.uri.toString());
            return const Scaffold(body: Text('Paid stub'));
          },
        ),
      ],
    );
    return MaterialApp.router(theme: AppTheme.light(), routerConfig: router);
  }

  group('ThreadStateCtaBar matrix', () {
    for (final (viewer, notice) in [
      (
        _viewerSender,
        'Ce trajet arrive à Dakar, pas à Thiès. '
            'Votre colis sera livré à Dakar.',
      ),
      (_viewerTraveler, 'Vous livrez ce colis à Dakar, pas à Thiès.'),
    ]) {
      testWidgets('trajet proche : « Accepter » le redit à $viewer', (
        tester,
      ) async {
        await tester.pumpWidget(
          wrap(
            _thread(
              status: NegotiationThreadStatus.open,
              canAccept: true,
              linkedTrip: const LinkedTripSummary(
                announcementId: 'a-1',
                departureCity: 'Paris',
                arrivalCity: 'Dakar',
                availableKg: 10,
              ),
            ),
            viewer,
          ),
        );
        await tester.tap(find.textContaining('Accepter'));
        await tester.pumpAndSettle();
        expect(find.text(notice), findsOneWidget);
      });
    }

    testWidgets(
      'OPEN · sender · !lastFromMe → 3 boutons (Accepter — Vous payez / Contre / Rejeter)',
      (tester) async {
        await tester.pumpWidget(
          wrap(
            _thread(status: NegotiationThreadStatus.open, canAccept: true),
            _viewerSender,
          ),
        );
        // Sender sees gross exact: 38 * 1.12 = 42.56 → "42,56 €"
        expect(find.text('Accepter : Vous payez 42,56 €'), findsOneWidget);
        expect(find.text('Contre-offre'), findsOneWidget);
        expect(find.text('Rejeter'), findsOneWidget);
      },
    );

    testWidgets(
      'OPEN · traveler · !lastFromMe · canAccept=false → Rejeter + Contre uniquement',
      (tester) async {
        await tester.pumpWidget(
          wrap(_thread(status: NegotiationThreadStatus.open), _viewerTraveler),
        );
        expect(find.textContaining('Accepter : Vous recevez'), findsNothing);
        expect(find.text('Contre-offre'), findsOneWidget);
        expect(find.text('Rejeter'), findsOneWidget);
      },
    );

    testWidgets(
      'OPEN · traveler · !lastFromMe · canAccept=true → Accepter + Rejeter + Contre',
      (tester) async {
        await tester.pumpWidget(
          wrap(
            _thread(status: NegotiationThreadStatus.open, canAccept: true),
            _viewerTraveler,
          ),
        );
        // Traveler sees net: "Accepter — Vous recevez 38 €"
        expect(
          find.textContaining('Accepter : Vous recevez 38'),
          findsOneWidget,
        );
        expect(find.text('Contre-offre'), findsOneWidget);
        expect(find.text('Rejeter'), findsOneWidget);
      },
    );

    testWidgets(
      'OPEN · traveler · !lastFromMe · canCounter=false → Rejeter uniquement (dernier round)',
      (tester) async {
        await tester.pumpWidget(
          wrap(
            _thread(
              status: NegotiationThreadStatus.open,
              canAccept: true,
              canCounter: false,
            ),
            _viewerTraveler,
          ),
        );
        expect(
          find.textContaining('Accepter : Vous recevez 38'),
          findsOneWidget,
        );
        expect(find.text('Contre-offre'), findsNothing);
        expect(find.text('Rejeter'), findsOneWidget);
      },
    );

    testWidgets('OPEN · lastFromMe → banner "En attente de la réponse"', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          _thread(status: NegotiationThreadStatus.open, lastFromViewer: true),
          _viewerSender,
        ),
      );
      expect(find.byType(ThreadStateBanner), findsOneWidget);
      expect(find.text('En attente de la réponse'), findsOneWidget);
      expect(find.textContaining('Accepter'), findsNothing);
    });

    testWidgets(
      'AWAITING_TRIP · sender → banner "Le voyageur prépare son trajet"',
      (tester) async {
        await tester.pumpWidget(
          wrap(
            _thread(status: NegotiationThreadStatus.awaitingTrip),
            _viewerSender,
          ),
        );
        expect(find.byType(ThreadStateBanner), findsOneWidget);
        expect(find.text('Le voyageur prépare son trajet'), findsOneWidget);
      },
    );

    testWidgets(
      'AWAITING_TRIP · traveler → boutons "Lier un trajet" + "Créer un trajet dédié"',
      (tester) async {
        await tester.pumpWidget(
          wrap(
            _thread(status: NegotiationThreadStatus.awaitingTrip),
            _viewerTraveler,
          ),
        );
        expect(find.text('Lier un trajet à cette offre'), findsOneWidget);
        expect(find.text('Créer un trajet dédié'), findsOneWidget);
      },
    );

    testWidgets(
      'AWAITING_PAYMENT · sender → bouton "Compléter & payer X €" avec gross',
      (tester) async {
        await tester.pumpWidget(
          wrap(
            _thread(status: NegotiationThreadStatus.awaitingPayment),
            _viewerSender,
          ),
        );
        // Sender sees gross exact: 38 * 1.12 = 42.56 → "42,56 €"
        expect(find.text('Compléter & payer 42,56 €'), findsOneWidget);
      },
    );

    testWidgets(
      'AWAITING_PAYMENT · traveler → banner "En attente du paiement"',
      (tester) async {
        await tester.pumpWidget(
          wrap(
            _thread(status: NegotiationThreadStatus.awaitingPayment),
            _viewerTraveler,
          ),
        );
        expect(find.byType(ThreadStateBanner), findsOneWidget);
        expect(
          find.text('En attente du paiement de l\'expéditeur'),
          findsOneWidget,
        );
        // FLUTTER-F9 : « Retirer mon offre » visible mais désactivé, raison
        // affichée.
        final withdraw = tester.widget<DonyButton>(
          find.byKey(const Key('thread-withdraw-offer-locked-btn')),
        );
        expect(withdraw.onPressed, isNull);
        expect(
          find.text(
            'L\'expéditeur a accepté votre offre : vous ne pouvez plus la '
            'retirer pendant son délai de paiement.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'FLUTTER-F9 — AWAITING_DEPOSIT · traveler → retrait désactivé expliqué',
      (tester) async {
        await tester.pumpWidget(
          wrap(
            _thread(status: NegotiationThreadStatus.awaitingDeposit),
            _viewerTraveler,
          ),
        );
        final withdraw = tester.widget<DonyButton>(
          find.byKey(const Key('thread-withdraw-offer-locked-btn')),
        );
        expect(withdraw.onPressed, isNull);
        expect(
          find.byKey(const Key('thread-withdraw-offer-locked-explanation')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'FLUTTER-F9 — AWAITING_PAYMENT · sender → pas de bouton de retrait verrouillé',
      (tester) async {
        await tester.pumpWidget(
          wrap(
            _thread(status: NegotiationThreadStatus.awaitingPayment),
            _viewerSender,
          ),
        );
        expect(
          find.byKey(const Key('thread-withdraw-offer-locked-btn')),
          findsNothing,
        );
      },
    );

    testWidgets('ACCEPTED → banner "Demande acceptée et payée"', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(_thread(status: NegotiationThreadStatus.accepted), _viewerSender),
      );
      expect(find.byType(ThreadStateBanner), findsOneWidget);
      expect(find.text('Demande acceptée et payée'), findsOneWidget);
    });

    testWidgets(
      'ACCEPTED · mobileMoney → "Demande acceptée et payée" (réglé en ligne)',
      (tester) async {
        await tester.pumpWidget(
          wrap(
            _thread(
              status: NegotiationThreadStatus.accepted,
              paymentMethod: PaymentMethod.mobileMoney,
            ),
            _viewerSender,
          ),
        );
        expect(find.text('Demande acceptée et payée'), findsOneWidget);
        expect(
          find.text('Vous pouvez passer aux étapes suivantes du suivi.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'ACCEPTED · cash → "Demande acceptée" (pas "payée") + paiement à la remise',
      (tester) async {
        await tester.pumpWidget(
          wrap(
            _thread(
              status: NegotiationThreadStatus.accepted,
              paymentMethod: PaymentMethod.cash,
            ),
            _viewerSender,
          ),
        );
        expect(find.text('Demande acceptée'), findsOneWidget);
        expect(find.text('Demande acceptée et payée'), findsNothing);
        expect(
          find.text('Le paiement se fait en espèces à la remise du colis.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'ACCEPTED · materializedBidId présent → bouton "Voir mon envoi" visible',
      (tester) async {
        await tester.pumpWidget(
          wrap(
            _thread(
              status: NegotiationThreadStatus.accepted,
              materializedBidId: 'bid-123',
            ),
            _viewerSender,
          ),
        );
        expect(find.byType(ThreadStateBanner), findsOneWidget);
        expect(find.text('Voir mon envoi'), findsOneWidget);
      },
    );

    testWidgets(
      'ACCEPTED · materializedBidId absent → bouton "Voir mon envoi" caché',
      (tester) async {
        await tester.pumpWidget(
          wrap(
            _thread(status: NegotiationThreadStatus.accepted),
            _viewerSender,
          ),
        );
        expect(find.byType(ThreadStateBanner), findsOneWidget);
        expect(find.text('Voir mon envoi'), findsNothing);
      },
    );

    testWidgets('ACCEPTED · tap "Voir mon envoi" → navigue vers /bids/{id}', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapRouter(
          _thread(
            status: NegotiationThreadStatus.accepted,
            materializedBidId: 'bid-123',
          ),
          _viewerSender,
        ),
      );
      await tester.tap(find.text('Voir mon envoi'));
      await tester.pumpAndSettle();
      expect(lastPushedLocation, '/bids/bid-123');
      expect(find.text('Bid detail'), findsOneWidget);
    });

    testWidgets('REJECTED → rien (SizedBox.shrink)', (tester) async {
      await tester.pumpWidget(
        wrap(_thread(status: NegotiationThreadStatus.rejected), _viewerSender),
      );
      expect(find.byType(ThreadStateBanner), findsNothing);
      expect(find.textContaining('Accepter'), findsNothing);
      expect(find.text('Contre-offre'), findsNothing);
    });
  });

  group('AWAITING_DEPOSIT (dépôt mobile money en cours)', () {
    testWidgets(
      'sender · échéance future → banner + « Expire dans N min » + deux boutons',
      (tester) async {
        await tester.pumpWidget(
          wrap(
            _thread(
              status: NegotiationThreadStatus.awaitingDeposit,
              depositExpiresAt: DateTime.now().toUtc().add(
                const Duration(minutes: 20),
              ),
            ),
            _viewerSender,
          ),
        );
        expect(find.byType(ThreadStateBanner), findsOneWidget);
        expect(find.text('Dépôt mobile money en cours'), findsOneWidget);
        expect(find.textContaining('Expire dans'), findsOneWidget);
        expect(find.textContaining(' min.'), findsOneWidget);
        expect(find.text('Reprendre le paiement'), findsOneWidget);
        expect(find.text('Changer de moyen de paiement'), findsOneWidget);
        // Plus de bouton « payer » classique : le dépôt est déjà lancé.
        expect(find.textContaining('Compléter & payer'), findsNothing);
      },
    );

    testWidgets(
      'sender · échéance passée → sous-titre « délai écoulé », boutons présents',
      (tester) async {
        await tester.pumpWidget(
          wrap(
            _thread(
              status: NegotiationThreadStatus.awaitingDeposit,
              depositExpiresAt: DateTime.now().toUtc().subtract(
                const Duration(minutes: 2),
              ),
            ),
            _viewerSender,
          ),
        );
        expect(find.textContaining('Le délai est écoulé'), findsOneWidget);
        expect(find.textContaining('Expire dans'), findsNothing);
        expect(find.text('Reprendre le paiement'), findsOneWidget);
        expect(find.text('Changer de moyen de paiement'), findsOneWidget);
      },
    );

    testWidgets(
      'sender · échéance inconnue → sous-titre neutre, ni « délai écoulé » '
      'ni « Expire dans », boutons présents',
      (tester) async {
        await tester.pumpWidget(
          wrap(
            _thread(status: NegotiationThreadStatus.awaitingDeposit),
            _viewerSender,
          ),
        );
        expect(
          find.text('Validez le paiement sur votre téléphone.'),
          findsOneWidget,
        );
        expect(find.textContaining('Le délai est écoulé'), findsNothing);
        expect(find.textContaining('Expire dans'), findsNothing);
        expect(find.text('Reprendre le paiement'), findsOneWidget);
        expect(find.text('Changer de moyen de paiement'), findsOneWidget);
      },
    );

    testWidgets('sender · tap « Changer de moyen de paiement » → '
        'NegotiationCancelDepositRequested(thread.id)', (tester) async {
      await tester.pumpWidget(
        wrap(
          _thread(
            status: NegotiationThreadStatus.awaitingDeposit,
            depositExpiresAt: DateTime.now().toUtc().add(
              const Duration(minutes: 20),
            ),
          ),
          _viewerSender,
        ),
      );
      await tester.tap(find.text('Changer de moyen de paiement'));
      await tester.pump();
      verify(
        () => bloc.add(const NegotiationCancelDepositRequested('t1')),
      ).called(1);
    });

    testWidgets(
      'sender · tap « Reprendre le paiement » → pousse la route d\'attente '
      'mobile money du fil',
      (tester) async {
        await tester.pumpWidget(
          wrapRouter(
            _thread(
              status: NegotiationThreadStatus.awaitingDeposit,
              depositExpiresAt: DateTime.now().toUtc().add(
                const Duration(minutes: 20),
              ),
            ),
            _viewerSender,
          ),
        );
        await tester.tap(find.text('Reprendre le paiement'));
        await tester.pumpAndSettle();
        expect(lastPushedLocation, '/negotiations/t1/mobile-money/awaiting');
        expect(find.text('Awaiting stub'), findsOneWidget);
        // Tant que l'écran d'attente est ouvert, rien n'est rechargé.
        verifyNever(() => bloc.add(any()));
      },
    );

    testWidgets('sender · reprise → écran d\'attente rend true (séquestré) → '
        'NegotiationFetchRequested puis route /negotiations/{id}/paid', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapRouter(
          _thread(
            status: NegotiationThreadStatus.awaitingDeposit,
            depositExpiresAt: DateTime.now().toUtc().add(
              const Duration(minutes: 20),
            ),
          ),
          _viewerSender,
        ),
      );
      await tester.tap(find.text('Reprendre le paiement'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('deposit-ok')));
      await tester.pumpAndSettle();

      verify(() => bloc.add(const NegotiationFetchRequested('t1'))).called(1);
      expect(pushedLocations, [
        '/negotiations/t1/mobile-money/awaiting',
        '/negotiations/t1/paid',
      ]);
      expect(find.text('Paid stub'), findsOneWidget);
    });

    testWidgets('sender · reprise → écran d\'attente rend false (expiré) → '
        'NegotiationFetchRequested seul, aucune route /paid', (tester) async {
      await tester.pumpWidget(
        wrapRouter(
          _thread(
            status: NegotiationThreadStatus.awaitingDeposit,
            depositExpiresAt: DateTime.now().toUtc().add(
              const Duration(minutes: 20),
            ),
          ),
          _viewerSender,
        ),
      );
      await tester.tap(find.text('Reprendre le paiement'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('deposit-expired')));
      await tester.pumpAndSettle();

      verify(() => bloc.add(const NegotiationFetchRequested('t1'))).called(1);
      expect(pushedLocations, ['/negotiations/t1/mobile-money/awaiting']);
      expect(find.text('Paid stub'), findsNothing);
      // Retour sur le fil, la barre CTA est de nouveau visible.
      expect(find.text('Reprendre le paiement'), findsOneWidget);
    });

    testWidgets(
      'sender · actionInProgress → les deux boutons sont désactivés',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: BlocProvider<NegotiationBloc>.value(
              value: bloc,
              child: Scaffold(
                body: ThreadStateCtaBar(
                  thread: _thread(
                    status: NegotiationThreadStatus.awaitingDeposit,
                    depositExpiresAt: DateTime.now().toUtc().add(
                      const Duration(minutes: 20),
                    ),
                  ),
                  viewerUserId: _viewerSender,
                  actionInProgress: true,
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Changer de moyen de paiement'));
        await tester.pump();
        verifyNever(() => bloc.add(any()));
      },
    );

    testWidgets(
      'traveler → banner, seul bouton : retrait désactivé (FLUTTER-F9)',
      (tester) async {
        await tester.pumpWidget(
          wrap(
            _thread(
              status: NegotiationThreadStatus.awaitingDeposit,
              depositExpiresAt: DateTime.now().toUtc().add(
                const Duration(minutes: 20),
              ),
            ),
            _viewerTraveler,
          ),
        );
        expect(find.byType(ThreadStateBanner), findsOneWidget);
        expect(
          find.text("L'expéditeur règle par mobile money"),
          findsOneWidget,
        );
        expect(find.byType(DonyButton), findsOneWidget);
        expect(
          tester.widget<DonyButton>(find.byType(DonyButton)).onPressed,
          isNull,
        );
        expect(find.text('Reprendre le paiement'), findsNothing);
        expect(find.text('Changer de moyen de paiement'), findsNothing);
      },
    );
  });

  // ── FLUTTER-EQ : sortie visible pendant l'attente de l'autre ────────────
  group('Mettre fin à la négociation (état d\'attente)', () {
    final endButton = find.byKey(const Key('thread-end-negotiation-btn'));

    testWidgets('OPEN · mon dernier message → bouton secondaire visible', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          _thread(status: NegotiationThreadStatus.open, lastFromViewer: true),
          _viewerSender,
        ),
      );
      expect(find.text('En attente de la réponse'), findsOneWidget);
      final button = tester.widget<DonyButton>(endButton);
      expect(button.label, 'Mettre fin à la négociation');
      expect(button.variant, DonyButtonVariant.secondary);
    });

    testWidgets('AWAITING_TRIP · expéditeur → bouton visible', (tester) async {
      await tester.pumpWidget(
        wrap(
          _thread(status: NegotiationThreadStatus.awaitingTrip),
          _viewerSender,
        ),
      );
      expect(endButton, findsOneWidget);
    });

    testWidgets('absent quand c\'est à moi d\'agir ou après accord', (
      tester,
    ) async {
      for (final (status, viewer, lastFromMe) in [
        (NegotiationThreadStatus.open, _viewerSender, false),
        (NegotiationThreadStatus.awaitingTrip, _viewerTraveler, false),
        (NegotiationThreadStatus.awaitingPayment, _viewerTraveler, false),
        (NegotiationThreadStatus.accepted, _viewerSender, false),
      ]) {
        await tester.pumpWidget(
          wrap(
            _thread(status: status, viewer: viewer, lastFromViewer: lastFromMe),
            viewer,
          ),
        );
        expect(endButton, findsNothing, reason: '$status / $viewer');
      }
    });

    testWidgets('confirmer → NegotiationCancelRequested', (tester) async {
      await tester.pumpWidget(
        wrap(
          _thread(status: NegotiationThreadStatus.open, lastFromViewer: true),
          _viewerSender,
        ),
      );
      await tester.tap(endButton);
      await tester.pumpAndSettle();

      expect(find.text('Mettre fin à cette négociation ?'), findsOneWidget);
      await tester.tap(find.text('Mettre fin'));
      await tester.pumpAndSettle();

      verify(
        () => bloc.add(const NegotiationCancelRequested(threadId: 't1')),
      ).called(1);
    });

    testWidgets('annuler la confirmation → aucun événement', (tester) async {
      await tester.pumpWidget(
        wrap(
          _thread(status: NegotiationThreadStatus.open, lastFromViewer: true),
          _viewerSender,
        ),
      );
      await tester.tap(endButton);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Annuler'));
      await tester.pumpAndSettle();

      verifyNever(() => bloc.add(any()));
    });

    testWidgets('en anglais : libellé traduit', (tester) async {
      useEnglish();
      await tester.pumpWidget(
        wrap(
          _thread(status: NegotiationThreadStatus.open, lastFromViewer: true),
          _viewerSender,
        ),
      );
      expect(find.text('End the negotiation'), findsOneWidget);
    });
  });

  group('commission par paliers', () {
    testWidgets(
      'commission espèces du voyageur sous grille, net 5 € : 1,00 €',
      (tester) async {
        useTestCommissionGrid();
        await tester.pumpWidget(
          wrap(
            _thread(
              status: NegotiationThreadStatus.awaitingCommission,
              viewer: _viewerTraveler,
              price: 5,
              commissionGridId: kTestGridId,
            ),
            _viewerTraveler,
          ),
        );
        expect(find.textContaining('1,00\u00a0€'), findsOneWidget);
      },
    );

    testWidgets('commission espèces servie par le back (taux spécial, bon) : '
        'affichée telle quelle', (tester) async {
      useTestCommissionGrid();
      await tester.pumpWidget(
        wrap(
          _thread(
            status: NegotiationThreadStatus.awaitingCommission,
            viewer: _viewerTraveler,
            price: 20,
            commissionGridId: kTestGridId,
            travelerCashCommissionEur: 0.70,
          ),
          _viewerTraveler,
        ),
      );
      expect(find.textContaining('0,70\u00a0€'), findsOneWidget);
      expect(find.textContaining('1,40'), findsNothing);
      expect(find.textContaining('(minimum)'), findsNothing);
    });

    testWidgets('commission espèces servie au minimum : « (minimum) » gardé', (
      tester,
    ) async {
      useTestCommissionGrid();
      await tester.pumpWidget(
        wrap(
          _thread(
            status: NegotiationThreadStatus.awaitingCommission,
            viewer: _viewerTraveler,
            price: 5,
            commissionGridId: kTestGridId,
            travelerCashCommissionEur: 1.00,
          ),
          _viewerTraveler,
        ),
      );
      expect(find.textContaining('1,00\u00a0€'), findsOneWidget);
    });

    testWidgets('commission espèces d\'un fil sans grille figée : taux unique, '
        'sans minimum', (tester) async {
      useTestCommissionGrid();
      await tester.pumpWidget(
        wrap(
          _thread(
            status: NegotiationThreadStatus.awaitingCommission,
            viewer: _viewerTraveler,
            price: 5,
          ),
          _viewerTraveler,
        ),
      );
      // 5 € × 12 % (taux épinglé du fichier).
      expect(find.textContaining('0,60\u00a0€'), findsOneWidget);
      expect(find.textContaining('(minimum)'), findsNothing);
    });

    testWidgets(
      'OPEN · expéditeur, fil à grille sans brut servi : « Accepter » '
      'au prix de la grille',
      (tester) async {
        useTestCommissionGrid();
        await tester.pumpWidget(
          wrap(
            _thread(
              status: NegotiationThreadStatus.open,
              price: 20,
              commissionGridId: kTestGridId,
            ),
            _viewerSender,
          ),
        );
        expect(find.textContaining('21,40\u00a0€'), findsOneWidget);
      },
    );

    testWidgets('AWAITING_PAYMENT · expéditeur : le brut du serveur prime', (
      tester,
    ) async {
      useTestCommissionGrid();
      await tester.pumpWidget(
        wrap(
          _thread(
            status: NegotiationThreadStatus.awaitingPayment,
            price: 20,
            grossPriceEur: 21.10,
            commissionGridId: kTestGridId,
          ),
          _viewerSender,
        ),
      );
      expect(find.textContaining('21,10\u00a0€'), findsOneWidget);
      expect(find.textContaining('21,40'), findsNothing);
    });

    testWidgets(
      'AWAITING_PAYMENT · expéditeur sans brut servi : grille figée',
      (tester) async {
        useTestCommissionGrid();
        await tester.pumpWidget(
          wrap(
            _thread(
              status: NegotiationThreadStatus.awaitingPayment,
              price: 20,
              commissionGridId: kTestGridId,
            ),
            _viewerSender,
          ),
        );
        expect(find.textContaining('21,40\u00a0€'), findsOneWidget);
      },
    );
  });

  group('Bouton Relancer (nudge)', () {
    testWidgets('canNudge=false → bouton "Relancer" absent', (tester) async {
      await tester.pumpWidget(
        wrap(_thread(status: NegotiationThreadStatus.open), _viewerSender),
      );
      expect(find.text('Relancer'), findsNothing);
    });

    testWidgets('canNudge=true → bouton "Relancer" visible', (tester) async {
      await tester.pumpWidget(
        wrap(
          _thread(status: NegotiationThreadStatus.awaitingTrip, canNudge: true),
          _viewerSender,
        ),
      );
      expect(find.text('Relancer'), findsOneWidget);
    });

    testWidgets(
      'canNudge=true → tap "Relancer" dispatch NegotiationNudgeRequested(thread.id)',
      (tester) async {
        await tester.pumpWidget(
          wrap(
            _thread(
              status: NegotiationThreadStatus.awaitingTrip,
              canNudge: true,
            ),
            _viewerSender,
          ),
        );
        await tester.tap(find.text('Relancer'));
        await tester.pump();

        verify(() => bloc.add(const NegotiationNudgeRequested('t1'))).called(1);
      },
    );
  });

  group('Rappel automatique envoyé', () {
    final sentAt = DateTime.utc(2026, 10, 25, 17, 30);
    final banner = find.byKey(const Key('thread-auto-reminder-banner'));

    testWidgets('expéditeur en attente : « Rappel envoyé à {voyageur} » avec '
        'la date et l\'heure locales', (tester) async {
      await tester.pumpWidget(
        wrap(
          _thread(
            status: NegotiationThreadStatus.open,
            lastFromViewer: true,
            autoReminderSentAt: sentAt,
            travelerName: 'Awa D.',
            senderName: 'Ibrahima S.',
          ),
          _viewerSender,
        ),
      );

      final local = sentAt.toLocal();
      expect(banner, findsOneWidget);
      expect(find.text('Rappel envoyé à Awa D.'), findsOneWidget);
      expect(
        find.text(
          'Envoyé automatiquement le ${DateFormat.MMMd('fr').format(local)} '
          'à ${DateFormat.Hm('fr').format(local)}, faute de réponse.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('voyageur en attente : le nom affiché est celui de '
        'l\'expéditeur', (tester) async {
      await tester.pumpWidget(
        wrap(
          _thread(
            status: NegotiationThreadStatus.open,
            lastFromViewer: true,
            viewer: _viewerTraveler,
            autoReminderSentAt: sentAt,
            travelerName: 'Awa D.',
            senderName: 'Ibrahima S.',
          ),
          _viewerTraveler,
        ),
      );

      expect(find.text('Rappel envoyé à Ibrahima S.'), findsOneWidget);
    });

    testWidgets('nom inconnu : « Rappel envoyé » sans nom', (tester) async {
      await tester.pumpWidget(
        wrap(
          _thread(
            status: NegotiationThreadStatus.open,
            lastFromViewer: true,
            autoReminderSentAt: sentAt,
          ),
          _viewerSender,
        ),
      );

      expect(find.text('Rappel envoyé'), findsOneWidget);
    });

    testWidgets('côte à côte avec « Relancer » quand la relance manuelle est '
        'possible', (tester) async {
      await tester.pumpWidget(
        wrap(
          _thread(
            status: NegotiationThreadStatus.open,
            lastFromViewer: true,
            canNudge: true,
            autoReminderSentAt: sentAt,
            travelerName: 'Awa D.',
          ),
          _viewerSender,
        ),
      );

      expect(banner, findsOneWidget);
      expect(find.text('Relancer'), findsOneWidget);
    });

    testWidgets('c\'est à moi de répondre : pas de bandeau', (tester) async {
      await tester.pumpWidget(
        wrap(
          _thread(
            status: NegotiationThreadStatus.open,
            autoReminderSentAt: sentAt,
            travelerName: 'Awa D.',
          ),
          _viewerSender,
        ),
      );

      expect(banner, findsNothing);
    });

    testWidgets('aucun rappel : pas de bandeau', (tester) async {
      await tester.pumpWidget(
        wrap(
          _thread(status: NegotiationThreadStatus.open, lastFromViewer: true),
          _viewerSender,
        ),
      );

      expect(banner, findsNothing);
    });

    testWidgets('fil qui n\'est plus ouvert : pas de bandeau', (tester) async {
      await tester.pumpWidget(
        wrap(
          _thread(
            status: NegotiationThreadStatus.awaitingTrip,
            lastFromViewer: true,
            autoReminderSentAt: sentAt,
          ),
          _viewerSender,
        ),
      );

      expect(banner, findsNothing);
    });

    testWidgets('en anglais', (tester) async {
      useEnglish();
      await tester.pumpWidget(
        wrap(
          _thread(
            status: NegotiationThreadStatus.open,
            lastFromViewer: true,
            autoReminderSentAt: sentAt,
            travelerName: 'Awa D.',
          ),
          _viewerSender,
        ),
      );

      final local = sentAt.toLocal();
      expect(find.text('Reminder sent to Awa D.'), findsOneWidget);
      expect(
        find.text(
          'Sent automatically on ${DateFormat.MMMd('en').format(local)} '
          'at ${DateFormat.Hm('en').format(local)}, as there was no reply.',
        ),
        findsOneWidget,
      );
    });
  });

  group('en anglais — un état par rôle', () {
    testWidgets('OPEN · sender → "Accept: You pay X €" / "Counter-offer" / '
        '"Decline"', (tester) async {
      useEnglish();
      await tester.pumpWidget(
        wrap(
          _thread(status: NegotiationThreadStatus.open, canAccept: true),
          _viewerSender,
        ),
      );
      // Le montant reste formaté selon la devise (EUR → fr_FR), seul le
      // libellé se traduit : CurrencyFormatter.format ne dépend pas de la
      // langue de l'app.
      expect(find.text('Accept: You pay 42,56 €'), findsOneWidget);
      expect(find.text('Counter-offer'), findsOneWidget);
      expect(find.text('Decline'), findsOneWidget);
    });

    testWidgets('OPEN · traveler → "Accept: You receive X €"', (tester) async {
      useEnglish();
      await tester.pumpWidget(
        wrap(
          _thread(status: NegotiationThreadStatus.open, canAccept: true),
          _viewerTraveler,
        ),
      );
      expect(find.textContaining('Accept: You receive 38'), findsOneWidget);
    });

    testWidgets('AWAITING_TRIP · sender → bandeau traduit', (tester) async {
      useEnglish();
      await tester.pumpWidget(
        wrap(
          _thread(status: NegotiationThreadStatus.awaitingTrip),
          _viewerSender,
        ),
      );
      expect(find.text('The traveler is preparing their trip'), findsOneWidget);
    });

    testWidgets('AWAITING_TRIP · traveler → boutons traduits', (tester) async {
      useEnglish();
      await tester.pumpWidget(
        wrap(
          _thread(status: NegotiationThreadStatus.awaitingTrip),
          _viewerTraveler,
        ),
      );
      expect(find.text('Link a trip to this offer'), findsOneWidget);
      expect(find.text('Create a dedicated trip'), findsOneWidget);
    });

    testWidgets('ACCEPTED · sender → bandeau traduit', (tester) async {
      useEnglish();
      await tester.pumpWidget(
        wrap(_thread(status: NegotiationThreadStatus.accepted), _viewerSender),
      );
      expect(find.text('Request accepted and paid'), findsOneWidget);
    });

    testWidgets('bouton Relancer traduit', (tester) async {
      useEnglish();
      await tester.pumpWidget(
        wrap(
          _thread(status: NegotiationThreadStatus.awaitingTrip, canNudge: true),
          _viewerSender,
        ),
      );
      expect(find.text('Send a reminder'), findsOneWidget);
    });

    testWidgets('négociation terminée (rejected) → message traduit', (
      tester,
    ) async {
      useEnglish();
      await tester.pumpWidget(
        wrap(_thread(status: NegotiationThreadStatus.rejected), _viewerSender),
      );
      expect(find.text('This negotiation has ended'), findsOneWidget);
    });
  });
}
