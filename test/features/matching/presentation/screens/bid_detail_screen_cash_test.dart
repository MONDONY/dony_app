import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/theme/app_theme.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_event.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/auth/data/models/user_model.dart';
import 'package:dony/features/cancellation/bloc/cancellation_bloc.dart';
import 'package:dony/features/cancellation/bloc/cancellation_event.dart';
import 'package:dony/features/cancellation/bloc/cancellation_state.dart';
import 'package:dony/features/matching/bloc/bid_acceptance_bloc.dart';
import 'package:dony/features/matching/bloc/bid_acceptance_event.dart';
import 'package:dony/features/matching/bloc/bid_acceptance_state.dart' as acs;
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/bloc/bid_state.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/commission_shortfall.dart';
import 'package:dony/features/matching/presentation/screens/bid_detail_screen.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/expediteur_contact_card.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/sender_detail_body.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/traveler_detail_body.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/voyageur_contact_card.dart';
import 'package:dony/features/matching/presentation/widgets/billet/colis_billet.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_bloc.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_event.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_state.dart';
import 'package:dony/features/payments/data/repositories/payment_repository.dart';
import 'package:dony/features/ratings/bloc/rating_bloc.dart';
import 'package:dony/features/ratings/bloc/rating_event.dart';
import 'package:dony/features/ratings/bloc/rating_state.dart';
import 'package:dony/features/tracking/bloc/tracking_bloc.dart';
import 'package:dony/features/tracking/bloc/tracking_event.dart';
import 'package:dony/features/tracking/bloc/tracking_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/l10n_test_helpers.dart';

// ── Mocks ──────────────────────────────────────────────────────────────────────

class _MockBidBloc extends MockBloc<BidEvent, BidState> implements BidBloc {}

class _MockCancellationBloc
    extends MockBloc<CancellationEvent, CancellationState>
    implements CancellationBloc {}

class _MockTrackingBloc extends MockBloc<TrackingEvent, TrackingState>
    implements TrackingBloc {}

class _MockConversationOpenBloc
    extends MockBloc<ConversationOpenEvent, ConversationOpenState>
    implements ConversationOpenBloc {}

class _MockRatingBloc extends MockBloc<RatingEvent, RatingState>
    implements RatingBloc {}

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

class _MockPaymentRepository extends Mock implements PaymentRepository {}

class _MockBidAcceptanceBloc
    extends MockBloc<BidAcceptanceEvent, acs.BidAcceptanceState>
    implements BidAcceptanceBloc {}

// ── Constants & fixtures ───────────────────────────────────────────────────────

const _kSenderId = 'sender-001';
const _kTravelerId = 'traveler-001';

BidModel _makeBid({
  BidPaymentMethod paymentMethod = BidPaymentMethod.cash,
  String status = 'ACCEPTED',
  DateTime? handoverDeadline,
  String? cancellationNoShowStatus,
}) => BidModel(
  id: 'bid-001',
  announcementId: 'ann-001',
  senderId: _kSenderId,
  weightKg: 3,
  status: status,
  createdAt: DateTime(2026, 5),
  updatedAt: DateTime(2026, 5),
  paymentMethod: paymentMethod,
  handoverDeadline: handoverDeadline,
  cancellationNoShowStatus: cancellationNoShowStatus,
);

UserModel _user(String id) => UserModel(
  id: id,
  roles: const ['SENDER'],
  kycStatus: 'VERIFIED',
  status: 'ACTIVE',
);

// ── Harness ───────────────────────────────────────────────────────────────────

Future<GoRouter> _pump(
  WidgetTester tester, {
  required BidModel bid,
  required _MockAuthBloc authBloc,
}) async {
  await initializeDateFormatting('fr_FR');
  tester.view.physicalSize = const Size(800, 3000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);

  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (ctx, _) => BlocProvider<AuthBloc>.value(
          value: authBloc,
          child: BidDetailScreen(bid: bid),
        ),
      ),
      GoRoute(
        path: '/home',
        builder: (_, _) => const Scaffold(body: Text('Home')),
      ),
      GoRoute(
        path: '/conversations/:id',
        builder: (_, _) => const Scaffold(body: Text('Conversation')),
      ),
    ],
  );

  await tester.pumpWidget(
    MaterialApp.router(routerConfig: router, theme: AppTheme.light()),
  );
  // Avance le temps pour que les animations flutter_animate (300ms fadeIn)
  // se terminent complètement, évitant les timers "pending" en fin de test.
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(); // microtasks de _loadPaymentStatus
  return router;
}

// ── Tests ──────────────────────────────────────────────────────────────────────

void main() {
  late _MockBidBloc bidBloc;
  late _MockBidAcceptanceBloc acceptanceBloc;
  late _MockCancellationBloc cancellationBloc;
  late _MockTrackingBloc trackingBloc;
  late _MockConversationOpenBloc conversationOpenBloc;
  late _MockRatingBloc ratingBloc;
  late _MockPaymentRepository paymentRepository;

  setUpAll(() {
    // Requis par mocktail pour verify(() => bidBloc.add(any(that: isA<...>())))
    // (finding I1) — un event concret de refetch suffit comme fallback.
    registerFallbackValue(BidDetailRequested('fallback'));
  });

  setUp(() {
    bidBloc = _MockBidBloc();
    acceptanceBloc = _MockBidAcceptanceBloc();
    cancellationBloc = _MockCancellationBloc();
    trackingBloc = _MockTrackingBloc();
    conversationOpenBloc = _MockConversationOpenBloc();
    ratingBloc = _MockRatingBloc();
    paymentRepository = _MockPaymentRepository();

    when(() => bidBloc.state).thenReturn(BidInitial());
    when(
      () => bidBloc.stream,
    ).thenAnswer((_) => const Stream<BidState>.empty());
    when(() => cancellationBloc.state).thenReturn(CancellationInitial());
    when(
      () => cancellationBloc.stream,
    ).thenAnswer((_) => const Stream<CancellationState>.empty());
    when(() => trackingBloc.state).thenReturn(TrackingInitial());
    when(
      () => trackingBloc.stream,
    ).thenAnswer((_) => const Stream<TrackingState>.empty());
    when(
      () => conversationOpenBloc.state,
    ).thenReturn(const ConversationOpenInitial());
    when(
      () => conversationOpenBloc.stream,
    ).thenAnswer((_) => const Stream<ConversationOpenState>.empty());
    when(() => ratingBloc.state).thenReturn(const RatingInitial());
    when(
      () => ratingBloc.stream,
    ).thenAnswer((_) => const Stream<RatingState>.empty());
    when(() => acceptanceBloc.state).thenReturn(acs.BidAcceptanceInitial());
    when(
      () => acceptanceBloc.stream,
    ).thenAnswer((_) => const Stream<acs.BidAcceptanceState>.empty());
    when(
      () => paymentRepository.getPaymentForBid(any()),
    ).thenAnswer((_) async => null);

    if (getIt.isRegistered<BidBloc>()) getIt.unregister<BidBloc>();
    if (getIt.isRegistered<BidAcceptanceBloc>()) {
      getIt.unregister<BidAcceptanceBloc>();
    }
    if (getIt.isRegistered<CancellationBloc>()) {
      getIt.unregister<CancellationBloc>();
    }
    if (getIt.isRegistered<TrackingBloc>()) getIt.unregister<TrackingBloc>();
    if (getIt.isRegistered<ConversationOpenBloc>()) {
      getIt.unregister<ConversationOpenBloc>();
    }
    if (getIt.isRegistered<RatingBloc>()) getIt.unregister<RatingBloc>();
    if (getIt.isRegistered<PaymentRepository>()) {
      getIt.unregister<PaymentRepository>();
    }

    getIt.registerFactory<BidBloc>(() => bidBloc);
    getIt.registerFactory<BidAcceptanceBloc>(() => acceptanceBloc);
    getIt.registerFactory<CancellationBloc>(() => cancellationBloc);
    getIt.registerFactory<TrackingBloc>(() => trackingBloc);
    getIt.registerFactory<ConversationOpenBloc>(() => conversationOpenBloc);
    getIt.registerFactory<RatingBloc>(() => ratingBloc);
    getIt.registerLazySingleton<PaymentRepository>(() => paymentRepository);
  });

  tearDown(() {
    if (getIt.isRegistered<BidBloc>()) getIt.unregister<BidBloc>();
    if (getIt.isRegistered<BidAcceptanceBloc>()) {
      getIt.unregister<BidAcceptanceBloc>();
    }
    if (getIt.isRegistered<CancellationBloc>()) {
      getIt.unregister<CancellationBloc>();
    }
    if (getIt.isRegistered<TrackingBloc>()) getIt.unregister<TrackingBloc>();
    if (getIt.isRegistered<ConversationOpenBloc>()) {
      getIt.unregister<ConversationOpenBloc>();
    }
    if (getIt.isRegistered<RatingBloc>()) getIt.unregister<RatingBloc>();
    if (getIt.isRegistered<PaymentRepository>()) {
      getIt.unregister<PaymentRepository>();
    }
  });

  // ── Task 4 : Badge CASH (redesign) ───────────────────────────────────────────
  // Dans le redesign voyageur, le paiement en espèces est affiché via
  // TravelerGainCard (label 'Espèces'), et non plus via un badge 'CASH' inline.

  group('Badge CASH', () {
    testWidgets('paymentMethod=cash → label ESPÈCES visible (TravelerGainCard)', (
      tester,
    ) async {
      final authBloc = _MockAuthBloc();
      when(
        () => authBloc.state,
      ).thenReturn(AuthAuthenticated(_user(_kTravelerId)));
      when(
        () => authBloc.stream,
      ).thenAnswer((_) => const Stream<AuthState>.empty());

      await _pump(tester, bid: _makeBid(), authBloc: authBloc);

      // Dans le redesign, TravelerGainCard affiche 'Espèces' pour les paiements cash.
      expect(find.text('Espèces'), findsOneWidget);
      expect(find.text('Vous encaissez'), findsOneWidget);
    });

    testWidgets('cash + colis refusé (REJECTED) → paiement annulé, pas '
        'd\'encaissement', (tester) async {
      final authBloc = _MockAuthBloc();
      when(
        () => authBloc.state,
      ).thenReturn(AuthAuthenticated(_user(_kTravelerId)));
      when(
        () => authBloc.stream,
      ).thenAnswer((_) => const Stream<AuthState>.empty());

      await _pump(
        tester,
        bid: _makeBid(status: 'REJECTED'),
        authBloc: authBloc,
      );

      expect(find.text('Espèces'), findsNothing);
      expect(find.text('Vous encaissez'), findsNothing);
      expect(find.text('Paiement annulé.'), findsOneWidget);
    });

    testWidgets('paymentMethod=stripe → label ESPÈCES absent', (tester) async {
      final authBloc = _MockAuthBloc();
      when(
        () => authBloc.state,
      ).thenReturn(AuthAuthenticated(_user(_kTravelerId)));
      when(
        () => authBloc.stream,
      ).thenAnswer((_) => const Stream<AuthState>.empty());

      await _pump(
        tester,
        bid: _makeBid(
          paymentMethod: BidPaymentMethod.stripe,
          status: 'REJECTED',
        ),
        authBloc: authBloc,
      );

      expect(find.text('Espèces'), findsNothing);
    });
  });

  // ── Task 4 : Bouton no-show voyageur ─────────────────────────────────────────
  // Dans le redesign, le bouton est dans TravelerHeroCard (_WindowExpiredHero).
  // Le texte a changé : "Signaler l'absence de l'expéditeur".

  group('Bouton no-show (voyageur, CASH, ACCEPTED, fenêtre passée)', () {
    testWidgets(
      'voyageur + cash + ACCEPTED + handoverDeadline passé → bouton visible',
      (tester) async {
        final authBloc = _MockAuthBloc();
        when(
          () => authBloc.state,
        ).thenReturn(AuthAuthenticated(_user(_kTravelerId)));
        when(
          () => authBloc.stream,
        ).thenAnswer((_) => const Stream<AuthState>.empty());

        await _pump(
          tester,
          bid: _makeBid(
            handoverDeadline: DateTime.now().subtract(const Duration(hours: 1)),
          ),
          authBloc: authBloc,
        );

        // Dans le redesign TravelerHeroCard, le bouton a ce libellé.
        expect(
          find.textContaining("Signaler l'absence de l'expéditeur"),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'voyageur + cash + ACCEPTED + handoverDeadline futur → bouton absent',
      (tester) async {
        final authBloc = _MockAuthBloc();
        when(
          () => authBloc.state,
        ).thenReturn(AuthAuthenticated(_user(_kTravelerId)));
        when(
          () => authBloc.stream,
        ).thenAnswer((_) => const Stream<AuthState>.empty());

        await _pump(
          tester,
          bid: _makeBid(
            handoverDeadline: DateTime.now().add(const Duration(hours: 2)),
          ),
          authBloc: authBloc,
        );

        expect(
          find.textContaining("Signaler l'absence de l'expéditeur"),
          findsNothing,
        );
      },
    );

    // Régression : le flux no-show est désormais bidirectionnel (CASH + Stripe).
    // Le voyageur peut signaler l'absence de l'expéditeur même en Stripe.
    testWidgets(
      'voyageur + STRIPE + ACCEPTED + handoverDeadline passé → bouton visible',
      (tester) async {
        final authBloc = _MockAuthBloc();
        when(
          () => authBloc.state,
        ).thenReturn(AuthAuthenticated(_user(_kTravelerId)));
        when(
          () => authBloc.stream,
        ).thenAnswer((_) => const Stream<AuthState>.empty());

        await _pump(
          tester,
          bid: _makeBid(
            paymentMethod: BidPaymentMethod.stripe,
            handoverDeadline: DateTime.now().subtract(const Duration(hours: 1)),
          ),
          authBloc: authBloc,
        );

        expect(
          find.textContaining("Signaler l'absence de l'expéditeur"),
          findsOneWidget,
        );
      },
    );
  });

  // ── Task 12 : Bouton "Voyageur absent" (expéditeur signale le voyageur) ───────

  group('Section no-show voyageur (expéditeur, CASH + Stripe, ACCEPTED)', () {
    const kTitle = "Le voyageur ne s'est pas présenté ?";

    testWidgets(
      'expéditeur + ACCEPTED + handoverDeadline passé → section visible',
      (tester) async {
        final authBloc = _MockAuthBloc();
        when(
          () => authBloc.state,
        ).thenReturn(AuthAuthenticated(_user(_kSenderId)));
        when(
          () => authBloc.stream,
        ).thenAnswer((_) => const Stream<AuthState>.empty());

        await _pump(
          tester,
          bid: _makeBid(
            paymentMethod: BidPaymentMethod.stripe,
            handoverDeadline: DateTime.now().subtract(const Duration(hours: 1)),
          ),
          authBloc: authBloc,
        );

        // Le hero "Fenêtre de remise dépassée" porte le bouton de signalement.
        expect(
          find.textContaining("Signaler l'absence du voyageur"),
          findsOneWidget,
        );
        // Le titre n'apparaît que dans la bottom sheet (pas encore ouverte).
        expect(find.text(kTitle), findsNothing);
      },
    );

    testWidgets(
      'expéditeur + HANDED_OVER → section absente (disparaît à la remise)',
      (tester) async {
        final authBloc = _MockAuthBloc();
        when(
          () => authBloc.state,
        ).thenReturn(AuthAuthenticated(_user(_kSenderId)));
        when(
          () => authBloc.stream,
        ).thenAnswer((_) => const Stream<AuthState>.empty());

        await _pump(
          tester,
          bid: _makeBid(
            status: 'HANDED_OVER',
            handoverDeadline: DateTime.now().subtract(const Duration(hours: 1)),
          ),
          authBloc: authBloc,
        );

        expect(
          find.textContaining("Signaler l'absence du voyageur"),
          findsNothing,
        );
      },
    );

    testWidgets(
      'expéditeur + ACCEPTED + handoverDeadline futur → section absente',
      (tester) async {
        final authBloc = _MockAuthBloc();
        when(
          () => authBloc.state,
        ).thenReturn(AuthAuthenticated(_user(_kSenderId)));
        when(
          () => authBloc.stream,
        ).thenAnswer((_) => const Stream<AuthState>.empty());

        await _pump(
          tester,
          bid: _makeBid(
            handoverDeadline: DateTime.now().add(const Duration(hours: 2)),
          ),
          authBloc: authBloc,
        );

        expect(
          find.textContaining("Signaler l'absence du voyageur"),
          findsNothing,
        );
      },
    );
  });

  // ── Task 5 : Bannière de contestation no-show ─────────────────────────────────

  group(
    'Bannière no-show contestation (expéditeur, CASH, PENDING_CONFIRMATION)',
    () {
      testWidgets(
        'expéditeur + cash + PENDING_CONFIRMATION → bannière avec boutons',
        (tester) async {
          final authBloc = _MockAuthBloc();
          when(
            () => authBloc.state,
          ).thenReturn(AuthAuthenticated(_user(_kSenderId)));
          when(
            () => authBloc.stream,
          ).thenAnswer((_) => const Stream<AuthState>.empty());

          await _pump(
            tester,
            bid: _makeBid(
              status: 'REJECTED',
              cancellationNoShowStatus: 'PENDING_CONFIRMATION',
            ),
            authBloc: authBloc,
          );

          expect(
            find.textContaining('Absence signalée par le voyageur'),
            findsOneWidget,
          );
          expect(find.text('Je conteste'), findsOneWidget);
          expect(find.text('Je confirme'), findsOneWidget);
        },
      );

      testWidgets('voyageur + cash + PENDING_CONFIRMATION → bannière absente', (
        tester,
      ) async {
        final authBloc = _MockAuthBloc();
        when(
          () => authBloc.state,
        ).thenReturn(AuthAuthenticated(_user(_kTravelerId)));
        when(
          () => authBloc.stream,
        ).thenAnswer((_) => const Stream<AuthState>.empty());

        await _pump(
          tester,
          bid: _makeBid(
            status: 'REJECTED',
            cancellationNoShowStatus: 'PENDING_CONFIRMATION',
          ),
          authBloc: authBloc,
        );

        expect(
          find.textContaining('Absence signalée par le voyageur'),
          findsNothing,
        );
      });

      testWidgets(
        'expéditeur + cash + pas de cancellationNoShowStatus → bannière absente',
        (tester) async {
          final authBloc = _MockAuthBloc();
          when(
            () => authBloc.state,
          ).thenReturn(AuthAuthenticated(_user(_kSenderId)));
          when(
            () => authBloc.stream,
          ).thenAnswer((_) => const Stream<AuthState>.empty());

          await _pump(
            tester,
            bid: _makeBid(status: 'REJECTED'),
            authBloc: authBloc,
          );

          expect(
            find.textContaining('Absence signalée par le voyageur'),
            findsNothing,
          );
        },
      );
    },
  );

  // ── Task 12 : Barres d'action voyageur ────────────────────────────────────────

  group("Barre d'action voyageur", () {
    testWidgets('voyageur + PENDING → Accepter / Refuser', (tester) async {
      final authBloc = _MockAuthBloc();
      when(
        () => authBloc.state,
      ).thenReturn(AuthAuthenticated(_user(_kTravelerId)));
      when(
        () => authBloc.stream,
      ).thenAnswer((_) => const Stream<AuthState>.empty());
      await _pump(
        tester,
        bid: _makeBid(status: 'PENDING'),
        authBloc: authBloc,
      );
      expect(find.text('Accepter'), findsOneWidget);
      expect(find.text('Refuser'), findsOneWidget);
    });
  });

  // ── Task 7 : Intégration du billet de colis ───────────────────────────────────

  group('Billet de colis', () {
    testWidgets('ACCEPTED → ColisBillet affiché', (tester) async {
      final authBloc = _MockAuthBloc();
      when(
        () => authBloc.state,
      ).thenReturn(AuthAuthenticated(_user(_kSenderId)));
      when(
        () => authBloc.stream,
      ).thenAnswer((_) => const Stream<AuthState>.empty());
      await _pump(tester, bid: _makeBid(), authBloc: authBloc);
      expect(find.byType(ColisBillet), findsOneWidget);
    });
  });

  // ── Task 10 : ConfirmPresenceBar (fenêtre de remise depuis l'annonce) ──────────

  group('ConfirmPresenceBar (handoverDeadline depuis annonce)', () {
    testWidgets(
      'voyageur + ACCEPTED + dans la fenêtre de remise → Confirmer ma présence visible',
      (tester) async {
        final authBloc = _MockAuthBloc();
        when(
          () => authBloc.state,
        ).thenReturn(AuthAuthenticated(_user(_kTravelerId)));
        when(
          () => authBloc.stream,
        ).thenAnswer((_) => const Stream<AuthState>.empty());

        // Fenêtre qui commence dans 1 h (< 4 h → condition satisfaite) et
        // se termine dans 2 h (dans le futur → DateTime.now().isBefore()).
        final now = DateTime.now();
        final bid = BidModel(
          id: 'bid-window',
          announcementId: 'ann-window',
          senderId: _kSenderId,
          weightKg: 3,
          status: 'ACCEPTED',
          createdAt: now,
          updatedAt: now,
          handoverDeadline: now.add(const Duration(hours: 2)),
        );

        await _pump(tester, bid: bid, authBloc: authBloc);

        expect(find.text('Confirmer ma présence'), findsOneWidget);
      },
    );

    testWidgets(
      'voyageur + ACCEPTED + handoverDeadline null + handoverDeadline futur → Confirmer ma présence visible',
      (tester) async {
        // Dans le redesign, TravelerStickyBar utilise uniquement handoverDeadline
        // pour décider d'afficher ConfirmPresenceBar. handoverDeadline null
        // n'empêche plus l'affichage si la fenêtre de fin est dans le futur.
        final authBloc = _MockAuthBloc();
        when(
          () => authBloc.state,
        ).thenReturn(AuthAuthenticated(_user(_kTravelerId)));
        when(
          () => authBloc.stream,
        ).thenAnswer((_) => const Stream<AuthState>.empty());

        await _pump(
          tester,
          bid: _makeBid(
            paymentMethod: BidPaymentMethod.stripe,
            handoverDeadline: DateTime.now().add(const Duration(hours: 2)),
          ),
          authBloc: authBloc,
        );

        expect(find.text('Confirmer ma présence'), findsOneWidget);
      },
    );
  });

  // ── Finding I1 (revue finale) : écoute DeliveryNoShow* sur le CancellationBloc ─
  // DeliveryNoShowReported/DeliveryNoShowContested (ajoutés par feature/delivery-
  // noshow) n'étaient pas écoutés par le BlocListener<CancellationBloc> de cet
  // écran : ni snackbar ni refetch de _bid, laissant DeliveryNoShowCtaCell
  // cliquable jusqu'au prochain poll (10s). Aucun test ne couvrait déjà ce
  // BlocListener pour les branches voisines (NoShowReported, NoShowConfirmed,
  // etc.) dans ce fichier — ce groupe couvre donc à la fois la régression et
  // établit le pattern pour les branches sœurs.
  group('BlocListener<CancellationBloc> — DeliveryNoShow*', () {
    testWidgets(
      'NoShowReported → snackbar avec le délai serveur de 24 h + refetch',
      (tester) async {
        final authBloc = _MockAuthBloc();
        when(
          () => authBloc.state,
        ).thenReturn(AuthAuthenticated(_user(_kTravelerId)));
        when(
          () => authBloc.stream,
        ).thenAnswer((_) => const Stream<AuthState>.empty());

        whenListen(
          cancellationBloc,
          Stream<CancellationState>.fromIterable([NoShowReported()]),
          initialState: CancellationInitial(),
        );

        await _pump(tester, bid: _makeBid(), authBloc: authBloc);
        await tester.pumpAndSettle();

        expect(
          find.textContaining(
            "Absence signalée. L'expéditeur a 24 h pour contester.",
          ),
          findsOneWidget,
        );
        verify(
          () => bidBloc.add(any(that: isA<BidDetailRequested>())),
        ).called(2);
      },
    );

    testWidgets(
      'TravelerNoShowReported → snackbar d\'annulation, sans délai de '
      'contestation (FLUTTER-E3) + refetch',
      (tester) async {
        final authBloc = _MockAuthBloc();
        when(
          () => authBloc.state,
        ).thenReturn(AuthAuthenticated(_user(_kSenderId)));
        when(
          () => authBloc.stream,
        ).thenAnswer((_) => const Stream<AuthState>.empty());

        whenListen(
          cancellationBloc,
          Stream<CancellationState>.fromIterable([TravelerNoShowReported()]),
          initialState: CancellationInitial(),
        );

        await _pump(tester, bid: _makeBid(), authBloc: authBloc);
        await tester.pumpAndSettle();

        expect(
          find.text('Absence du voyageur signalée : votre envoi est annulé.'),
          findsOneWidget,
        );
        expect(find.textContaining('pour contester'), findsNothing);
        verify(
          () => bidBloc.add(any(that: isA<BidDetailRequested>())),
        ).called(2);
      },
    );

    testWidgets(
      'DeliveryNoShowReported → snackbar info + refetch BidDetailRequested',
      (tester) async {
        final authBloc = _MockAuthBloc();
        when(
          () => authBloc.state,
        ).thenReturn(AuthAuthenticated(_user(_kSenderId)));
        when(
          () => authBloc.stream,
        ).thenAnswer((_) => const Stream<AuthState>.empty());

        whenListen(
          cancellationBloc,
          Stream<CancellationState>.fromIterable([DeliveryNoShowReported()]),
          initialState: CancellationInitial(),
        );

        await _pump(tester, bid: _makeBid(), authBloc: authBloc);
        await tester.pumpAndSettle();

        expect(
          find.textContaining(
            "Absence signalée. L'autre partie a 24 h pour contester.",
          ),
          findsOneWidget,
        );
        // 1 appel dans initState + 1 refetch déclenché par le listener.
        verify(
          () => bidBloc.add(any(that: isA<BidDetailRequested>())),
        ).called(2);
      },
    );

    testWidgets(
      'DeliveryNoShowContested → snackbar succès + refetch BidDetailRequested',
      (tester) async {
        final authBloc = _MockAuthBloc();
        when(
          () => authBloc.state,
        ).thenReturn(AuthAuthenticated(_user(_kTravelerId)));
        when(
          () => authBloc.stream,
        ).thenAnswer((_) => const Stream<AuthState>.empty());

        whenListen(
          cancellationBloc,
          Stream<CancellationState>.fromIterable([DeliveryNoShowContested()]),
          initialState: CancellationInitial(),
        );

        await _pump(tester, bid: _makeBid(), authBloc: authBloc);
        await tester.pumpAndSettle();

        expect(
          find.textContaining(
            'Contestation envoyée. Notre équipe va examiner votre demande.',
          ),
          findsOneWidget,
        );
        verify(
          () => bidBloc.add(any(that: isA<BidDetailRequested>())),
        ).called(2);
      },
    );
  });

  // ── Régression : résolution du rôle après mise à jour de profil ──────────────
  // Bug : isSender ne testait que AuthAuthenticated. Après édition profil / upload
  // photo (état AuthProfileUpdated), l'expéditeur basculait sur la vue voyageur
  // (carte EXPÉDITEUR au lieu de VOYAGEUR, mauvaise sticky bar/menu).
  group('Résolution du rôle (AuthProfileUpdated)', () {
    testWidgets(
      'expéditeur + AuthProfileUpdated → vue expéditeur (carte VOYAGEUR)',
      (tester) async {
        final authBloc = _MockAuthBloc();
        when(
          () => authBloc.state,
        ).thenReturn(AuthProfileUpdated(_user(_kSenderId)));
        when(
          () => authBloc.stream,
        ).thenAnswer((_) => const Stream<AuthState>.empty());

        await _pump(tester, bid: _makeBid(), authBloc: authBloc);

        // « Voyageur » est à la fois l'étiquette de rôle et le nom de repli
        // (voyageur sans nom) : on vérifie la carte elle-même.
        expect(find.byType(VoyageurContactCard), findsOneWidget);
        expect(find.byType(ExpediteurContactCard), findsNothing);
        expect(find.text('Expéditeur'), findsNothing);
      },
    );
  });

  // ── Régression ARRIVED : le polling doit rester actif ────────────────────────
  // Le colis arrivé attend son retrait : son statut peut passer à COMPLETED à
  // tout moment. Avant le fix, ARRIVED n'armait aucun timer et l'écran restait
  // figé jusqu'à un retour manuel. Tick de 30 s (10 s avant le 05/10).
  group('Polling 30 s', () {
    testWidgets('bid ARRIVED → refetch périodique déclenché', (tester) async {
      final authBloc = _MockAuthBloc();
      when(
        () => authBloc.state,
      ).thenReturn(AuthAuthenticated(_user(_kSenderId)));
      when(
        () => authBloc.stream,
      ).thenAnswer((_) => const Stream<AuthState>.empty());

      await _pump(
        tester,
        bid: _makeBid(status: 'ARRIVED'),
        authBloc: authBloc,
      );
      // 1er add à l'initState, puis un par tick de 30 s.
      await tester.pump(const Duration(seconds: 30));
      await tester.pump(const Duration(seconds: 30));

      verify(
        () => bidBloc.add(any(that: isA<BidDetailRequested>())),
      ).called(greaterThanOrEqualTo(3));
    });

    testWidgets('bid COMPLETED → aucun refetch périodique', (tester) async {
      final authBloc = _MockAuthBloc();
      when(
        () => authBloc.state,
      ).thenReturn(AuthAuthenticated(_user(_kSenderId)));
      when(
        () => authBloc.stream,
      ).thenAnswer((_) => const Stream<AuthState>.empty());

      await _pump(
        tester,
        bid: _makeBid(status: 'COMPLETED'),
        authBloc: authBloc,
      );
      await tester.pump(const Duration(seconds: 30));
      await tester.pump(const Duration(seconds: 30));

      verify(() => bidBloc.add(any(that: isA<BidDetailRequested>()))).called(1);
    });
  });

  // ── Sheet « Solde insuffisant » (BidWalletInsufficient) ─────────────────────

  group('Sheet « Solde insuffisant » (BidWalletInsufficient)', () {
    testWidgets('sans breakdown → textes historiques', (tester) async {
      final authBloc = _MockAuthBloc();
      when(
        () => authBloc.state,
      ).thenReturn(AuthAuthenticated(_user(_kTravelerId)));
      when(
        () => authBloc.stream,
      ).thenAnswer((_) => const Stream<AuthState>.empty());

      final controller = StreamController<acs.BidAcceptanceState>();
      addTearDown(controller.close);
      whenListen(
        acceptanceBloc,
        controller.stream,
        initialState: acs.BidAcceptanceInitial(),
      );

      await _pump(tester, bid: _makeBid(), authBloc: authBloc);

      controller.add(
        acs.BidWalletInsufficient(
          availableBalance: 1.33,
          requiredCommission: 1.60,
          hasCard: true,
          bidId: 'bid-001',
          currency: 'EUR',
        ),
      );
      await tester.pump();

      expect(find.text('Solde insuffisant'), findsOneWidget);
      expect(find.textContaining('Frais de service requis'), findsOneWidget);
      expect(find.textContaining('Solde du portefeuille'), findsOneWidget);
    });

    testWidgets('avec breakdown → détail portefeuille par portefeuille', (
      tester,
    ) async {
      final authBloc = _MockAuthBloc();
      when(
        () => authBloc.state,
      ).thenReturn(AuthAuthenticated(_user(_kTravelerId)));
      when(
        () => authBloc.stream,
      ).thenAnswer((_) => const Stream<AuthState>.empty());

      final controller = StreamController<acs.BidAcceptanceState>();
      addTearDown(controller.close);
      whenListen(
        acceptanceBloc,
        controller.stream,
        initialState: acs.BidAcceptanceInitial(),
      );

      await _pump(tester, bid: _makeBid(), authBloc: authBloc);

      controller.add(
        acs.BidWalletInsufficient(
          availableBalance: 1.33,
          requiredCommission: 1.60,
          hasCard: true,
          bidId: 'bid-001',
          currency: 'EUR',
          breakdown: const CommissionShortfall(
            bidCurrency: 'XOF',
            commission: 1050,
            coveredByBidWallet: 600,
            remainingBid: 450,
            remainingInActive: 0.69,
            activeCurrency: 'EUR',
            activeBalance: 1.33,
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Solde insuffisant'), findsOneWidget);
      expect(find.textContaining('en couvre'), findsOneWidget);
    });
  });

  group('Anglais', () {
    testWidgets(
      'expéditeur, tap ⋮ → sheet Options en anglais (Report this trip)',
      (tester) async {
        useEnglish();
        final authBloc = _MockAuthBloc();
        when(
          () => authBloc.state,
        ).thenReturn(AuthAuthenticated(_user(_kSenderId)));
        when(
          () => authBloc.stream,
        ).thenAnswer((_) => const Stream<AuthState>.empty());

        await _pump(tester, bid: _makeBid(), authBloc: authBloc);

        await tester.tap(
          find.byWidgetPredicate(
            (w) => w is DonyIcon && w.name == 'ellipsis-vertical',
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Options'), findsOneWidget);
        expect(find.text('Report this trip'), findsOneWidget);
      },
    );

    testWidgets(
      'DeliveryNoShowContested → snackbar "Contest sent" (glossaire D1 : contest)',
      (tester) async {
        useEnglish();
        final authBloc = _MockAuthBloc();
        when(
          () => authBloc.state,
        ).thenReturn(AuthAuthenticated(_user(_kTravelerId)));
        when(
          () => authBloc.stream,
        ).thenAnswer((_) => const Stream<AuthState>.empty());

        whenListen(
          cancellationBloc,
          Stream<CancellationState>.fromIterable([DeliveryNoShowContested()]),
          initialState: CancellationInitial(),
        );

        await _pump(tester, bid: _makeBid(), authBloc: authBloc);
        await tester.pumpAndSettle();

        expect(
          find.textContaining(
            'Contest sent. Our team will review your request.',
          ),
          findsOneWidget,
        );
      },
    );
  });

  // ── Relecture périodique du détail ─────────────────────────────────────────
  // Un colis ACCEPTED/HANDED_OVER/IN_TRANSIT/ARRIVED reste ouvert des jours :
  // la relecture toutes les 10 s, y compris sous un autre écran, faisait de
  // GET /bids/{id} le 4e appel le plus fréquent de l'API.

  group('Relecture périodique', () {
    _MockAuthBloc traveler() {
      final authBloc = _MockAuthBloc();
      when(
        () => authBloc.state,
      ).thenReturn(AuthAuthenticated(_user(_kTravelerId)));
      when(
        () => authBloc.stream,
      ).thenAnswer((_) => const Stream<AuthState>.empty());
      return authBloc;
    }

    testWidgets('colis en cours : relu toutes les 30 s, plus toutes les 10 s', (
      tester,
    ) async {
      await _pump(tester, bid: _makeBid(), authBloc: traveler());
      clearInteractions(bidBloc);

      await tester.pump(const Duration(seconds: 10));
      verifyNever(() => bidBloc.add(any(that: isA<BidDetailRequested>())));

      await tester.pump(const Duration(seconds: 20));
      verify(() => bidBloc.add(any(that: isA<BidDetailRequested>()))).called(1);
    });

    testWidgets('écran recouvert par un autre : pas de relecture', (
      tester,
    ) async {
      final router = await _pump(tester, bid: _makeBid(), authBloc: traveler());
      unawaited(router.push('/home'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      clearInteractions(bidBloc);

      await tester.pump(const Duration(seconds: 30));

      verifyNever(() => bidBloc.add(any(that: isA<BidDetailRequested>())));
    });
  });

  // ── FLUTTER-E5 : vue expéditeur stable pendant les états transitoires ──────
  // L'AuthBloc passe par AuthLoading / AuthError pendant une action annexe
  // (rafraîchissement du profil, ajout d'e-mail…) : l'expéditeur ne doit pas
  // basculer sur la vue voyageur, ni voir le bouton « Accepter ».

  group('Résolution de l\'utilisateur courant (FLUTTER-E5)', () {
    BidModel escrowed() => _makeBid(
      paymentMethod: BidPaymentMethod.stripe,
      status: 'PAYMENT_ESCROWED',
    );

    /// AuthBloc piloté à la main : les états sont poussés après le montage,
    /// une fois l'écran abonné (un flux émis d'avance serait perdu).
    _MockAuthBloc controlled(
      AuthState initial,
      StreamController<AuthState> controller,
    ) {
      final authBloc = _MockAuthBloc();
      var current = initial;
      when(() => authBloc.state).thenAnswer((_) => current);
      when(
        () => authBloc.stream,
      ).thenAnswer((_) => controller.stream.map((s) => current = s));
      return authBloc;
    }

    for (final transient in <AuthState>[
      const AuthLoading(),
      const AuthError(NetworkException('boom')),
    ]) {
      testWidgets(
        'expéditeur puis ${transient.runtimeType} → reste en vue expéditeur',
        (tester) async {
          final controller = StreamController<AuthState>.broadcast();
          addTearDown(controller.close);
          final authBloc = controlled(
            AuthAuthenticated(_user(_kSenderId)),
            controller,
          );

          // Relecture du colis (relevé périodique) pendant l'état
          // transitoire : c'est elle qui reconstruisait l'écran en vue
          // voyageur.
          final bidController = StreamController<BidState>.broadcast();
          addTearDown(bidController.close);
          when(() => bidBloc.stream).thenAnswer((_) => bidController.stream);

          await _pump(tester, bid: escrowed(), authBloc: authBloc);
          expect(find.byType(SenderDetailBody), findsOneWidget);

          controller.add(transient);
          await tester.pump();
          bidController.add(BidDetailLoaded(escrowed()));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));

          expect(authBloc.state, transient);

          expect(find.byType(SenderDetailBody), findsOneWidget);
          expect(find.byType(TravelerDetailBody), findsNothing);
          expect(find.text('Accepter'), findsNothing);
        },
      );
    }

    testWidgets(
      'écran ouvert pendant un état transitoire puis profil reçu → vue expéditeur',
      (tester) async {
        final controller = StreamController<AuthState>.broadcast();
        addTearDown(controller.close);
        final authBloc = controlled(const AuthLoading(), controller);

        await _pump(tester, bid: escrowed(), authBloc: authBloc);
        expect(find.byType(SenderDetailBody), findsNothing);

        controller.add(AuthProfileUpdated(_user(_kSenderId)));
        await tester.pump();
        // Laisse finir les animations d'entrée (flutter_animate, 300 ms).
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.byType(SenderDetailBody), findsOneWidget);
      },
    );

    testWidgets(
      'déconnexion (AuthInitial) → le dernier utilisateur est oublié',
      (tester) async {
        final controller = StreamController<AuthState>.broadcast();
        addTearDown(controller.close);
        final authBloc = controlled(
          AuthAuthenticated(_user(_kSenderId)),
          controller,
        );

        await _pump(tester, bid: escrowed(), authBloc: authBloc);
        expect(find.byType(SenderDetailBody), findsOneWidget);

        controller.add(const AuthInitial());
        await tester.pump();
        controller.add(const AuthLoading());
        await tester.pump();
        // Laisse finir les animations d'entrée de la vue voyageur.
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.byType(SenderDetailBody), findsNothing);
      },
    );
  });

  group('Lecture du paiement (GET /payments/bid)', () {
    testWidgets('colis espèces en attente : jamais lu (toujours 404)', (
      tester,
    ) async {
      final authBloc = _MockAuthBloc();
      when(
        () => authBloc.state,
      ).thenReturn(AuthAuthenticated(_user(_kTravelerId)));
      when(
        () => authBloc.stream,
      ).thenAnswer((_) => const Stream<AuthState>.empty());

      await _pump(
        tester,
        bid: _makeBid(status: 'PENDING'),
        authBloc: authBloc,
      );

      verifyNever(() => paymentRepository.getPaymentForBid(any()));
    });

    testWidgets(
      'colis carte en attente, expéditeur : lu une seule fois à l\'ouverture',
      (tester) async {
        final authBloc = _MockAuthBloc();
        when(
          () => authBloc.state,
        ).thenReturn(AuthAuthenticated(_user(_kSenderId)));
        when(
          () => authBloc.stream,
        ).thenAnswer((_) => const Stream<AuthState>.empty());

        await _pump(
          tester,
          bid: _makeBid(
            paymentMethod: BidPaymentMethod.stripe,
            status: 'PENDING',
          ),
          authBloc: authBloc,
        );

        verify(() => paymentRepository.getPaymentForBid('bid-001')).called(1);
      },
    );

    testWidgets('colis carte en attente, voyageur : jamais lu', (tester) async {
      final authBloc = _MockAuthBloc();
      when(
        () => authBloc.state,
      ).thenReturn(AuthAuthenticated(_user(_kTravelerId)));
      when(
        () => authBloc.stream,
      ).thenAnswer((_) => const Stream<AuthState>.empty());

      await _pump(
        tester,
        bid: _makeBid(
          paymentMethod: BidPaymentMethod.stripe,
          status: 'PENDING',
        ),
        authBloc: authBloc,
      );

      verifyNever(() => paymentRepository.getPaymentForBid(any()));
    });
  });
}
