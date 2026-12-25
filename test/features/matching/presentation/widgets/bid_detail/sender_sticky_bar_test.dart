import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/bloc/bid_state.dart';
import 'package:dony/features/matching/bloc/bid_supplement/supplement_payment_cubit.dart';
import 'package:dony/features/matching/data/models/address_data.dart';
import 'package:dony/features/matching/data/models/bid_amendment.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/bid_money_breakdown.dart';
import 'package:dony/features/matching/data/models/bid_supplement.dart';
import 'package:dony/features/matching/data/repositories/bid_supplement_repository.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/sender_sticky_bar.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/supplement_pay_button.dart';
import 'package:dony/features/payments/data/models/payment_model.dart';
import 'package:dony/features/payments/data/models/payment_status.dart';
import 'package:dony/features/ratings/bloc/rating_bloc.dart';
import 'package:dony/features/ratings/bloc/rating_entry_cubit.dart';
import 'package:dony/features/ratings/bloc/rating_event.dart';
import 'package:dony/features/ratings/bloc/rating_state.dart';
import 'package:dony/features/ratings/data/rating_entry_resolver.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/tracking/bloc/tracking_bloc.dart';
import 'package:dony/features/tracking/bloc/tracking_event.dart';
import 'package:dony/features/tracking/bloc/tracking_state.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../../helpers/app_fonts.dart';
import '../../../../../helpers/l10n_test_helpers.dart';
import '../../../../../helpers/shopping_fiche_test_helpers.dart';

// ── Mock ──────────────────────────────────────────────────────────────────────

class _MockSupplementRepository extends Mock
    implements BidSupplementRepository {}

class _MockAnalyticsService extends Mock implements AnalyticsService {}

class _MockBidBloc extends MockBloc<BidEvent, BidState> implements BidBloc {}

class _MockTrackingBloc extends MockBloc<TrackingEvent, TrackingState>
    implements TrackingBloc {}

class _MockRatingBloc extends MockBloc<RatingEvent, RatingState>
    implements RatingBloc {}

class _MockResolver extends Mock implements RatingEntryResolver {}

// ── Fixture helper ────────────────────────────────────────────────────────────

BidModel _bid({
  String status = 'PENDING',
  BidPaymentMethod paymentMethod = BidPaymentMethod.stripe,
  bool senderHasRated = false,
  String? cancellationNoShowStatus,
  BidMoneyBreakdown? moneyBreakdown,
  List<BidAmendment> amendments = const [],
  AddressData? handoverAddress,
  AddressData? deliveryAddress,
}) {
  return BidModel(
    handoverAddress: handoverAddress,
    deliveryAddress: deliveryAddress,
    moneyBreakdown: moneyBreakdown,
    amendments: amendments,
    id: 'bid-test-1',
    announcementId: 'ann-1',
    senderId: 'sender-1',
    status: status,
    paymentMethod: paymentMethod,
    senderHasRated: senderHasRated,
    cancellationNoShowStatus: cancellationNoShowStatus,
    createdAt: DateTime(2025),
    updatedAt: DateTime(2025),
  );
}

// ── Host widget ───────────────────────────────────────────────────────────────

Widget _host(
  _MockBidBloc bloc,
  BidModel bid, {
  bool paymentLoaded = false,
  PaymentModel? existingPayment,
  _MockRatingBloc? ratingBloc,
}) {
  Widget child = Scaffold(
    bottomNavigationBar: SenderStickyBar(
      bid: bid,
      isLoading: false,
      paymentLoaded: paymentLoaded,
      existingPayment: existingPayment,
    ),
  );

  // Wrap with RatingBloc provider when needed (e.g. for RatingBottomSheet.show).
  if (ratingBloc != null) {
    child = BlocProvider<RatingBloc>.value(value: ratingBloc, child: child);
  }

  return MaterialApp(
    theme: AppTheme.light(),
    home: BlocProvider<BidBloc>.value(value: bloc, child: child),
  );
}

// ── Payment fixture ───────────────────────────────────────────────────────────

PaymentModel _payment({
  PaymentStatus status = PaymentStatus.escrow,
  double amount = 182.0,
}) {
  return PaymentModel(
    id: 'pay-test-1',
    bidId: 'bid-test-1',
    amount: amount,
    commissionAmount: 21.84,
    status: status,
  );
}

// ── Tests ─────────────────────────────────────────────────────────────────────

void main() {
  setUpAll(() {
    registerFallbackValue(BidDeleteRequested('bid-test-1'));
    registerFallbackValue(
      BidCancelBeforePaymentRequested('bid-test-1', paymentMethod: 'stripe'),
    );
  });

  // Test 1: PENDING stripe non payé → 'Payer mon envoi'
  testWidgets(
    '1. PENDING stripe paymentLoaded=true existingPayment=null → "Payer mon envoi"',
    (tester) async {
      final bloc = _MockBidBloc();
      whenListen<BidState>(
        bloc,
        const Stream.empty(),
        initialState: BidInitial(),
      );

      await tester.pumpWidget(_host(bloc, _bid(), paymentLoaded: true));
      await tester.pumpAndSettle();

      expect(find.text('Payer mon envoi'), findsOneWidget);
    },
  );

  testWidgets('modification à payer en mobile money → bouton « Payer » de la '
      'modification, avant l\'action du colis', (tester) async {
    final bloc = _MockBidBloc();
    whenListen<BidState>(
      bloc,
      const Stream.empty(),
      initialState: BidInitial(),
    );
    final bid = _bid(
      amendments: const [
        BidAmendment(
          id: 'am-1',
          status: BidAmendmentStatus.paymentPending,
          rail: BidAmendment.railPawapay,
          grossAmount: 26.8,
        ),
      ],
    );

    await tester.pumpWidget(_host(bloc, bid, paymentLoaded: true));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('amendment-pay-btn')), findsOneWidget);
    expect(find.text('Payer mon envoi'), findsNothing);
  });

  // Test 2: PENDING cash → pas de 'Payer mon envoi'
  testWidgets('2. PENDING cash → pas de "Payer mon envoi"', (tester) async {
    final bloc = _MockBidBloc();
    whenListen<BidState>(
      bloc,
      const Stream.empty(),
      initialState: BidInitial(),
    );

    await tester.pumpWidget(
      _host(
        bloc,
        _bid(paymentMethod: BidPaymentMethod.cash),
        paymentLoaded: true,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Payer mon envoi'), findsNothing);
  });

  // Test 3: ACCEPTED cash → 'Afficher le QR de remise'
  testWidgets('3. ACCEPTED cash → "Afficher le QR de remise"', (tester) async {
    final bloc = _MockBidBloc();
    whenListen<BidState>(
      bloc,
      const Stream.empty(),
      initialState: BidInitial(),
    );

    await tester.pumpWidget(
      _host(
        bloc,
        _bid(status: 'ACCEPTED', paymentMethod: BidPaymentMethod.cash),
        paymentLoaded: true,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Afficher le QR de remise'), findsOneWidget);
  });

  // Test 4: IN_TRANSIT → 'Suivi du colis'
  testWidgets('4. IN_TRANSIT → "Suivi du colis"', (tester) async {
    final bloc = _MockBidBloc();
    whenListen<BidState>(
      bloc,
      const Stream.empty(),
      initialState: BidInitial(),
    );

    await tester.pumpWidget(
      _host(bloc, _bid(status: 'IN_TRANSIT'), paymentLoaded: true),
    );
    await tester.pumpAndSettle();

    expect(find.text('Suivi du colis'), findsOneWidget);
  });

  // Test 5: COMPLETED non noté → 'Noter le voyageur'
  testWidgets('5. COMPLETED senderHasRated=false → "Noter le voyageur"', (
    tester,
  ) async {
    final bloc = _MockBidBloc();
    whenListen<BidState>(
      bloc,
      const Stream.empty(),
      initialState: BidInitial(),
    );

    await tester.pumpWidget(
      _host(bloc, _bid(status: 'COMPLETED'), paymentLoaded: true),
    );
    await tester.pumpAndSettle();

    expect(find.text('Noter le voyageur'), findsOneWidget);
  });

  // Test 6: COMPLETED noté → aucun DonyButton
  testWidgets('6. COMPLETED senderHasRated=true → aucun bouton visible', (
    tester,
  ) async {
    final bloc = _MockBidBloc();
    whenListen<BidState>(
      bloc,
      const Stream.empty(),
      initialState: BidInitial(),
    );

    await tester.pumpWidget(
      _host(
        bloc,
        _bid(status: 'COMPLETED', senderHasRated: true),
        paymentLoaded: true,
      ),
    );
    await tester.pumpAndSettle();

    // No action button text should be present
    expect(find.text('Payer mon envoi'), findsNothing);
    expect(find.text('Afficher le QR de remise'), findsNothing);
    expect(find.text('Suivi du colis'), findsNothing);
    expect(find.text('Noter le voyageur'), findsNothing);
    expect(find.text('Supprimer cette demande'), findsNothing);
  });

  // Test 8: PENDING stripe paymentLoaded=false → « Payer mon envoi » désactivé
  // en chargement (même hauteur que le bouton réel : aucun saut de mise en page)
  testWidgets(
    '8. PENDING stripe paymentLoaded=false → DonyButton désactivé en chargement, 54 px',
    (tester) async {
      final bloc = _MockBidBloc();
      whenListen<BidState>(
        bloc,
        const Stream.empty(),
        initialState: BidInitial(),
      );

      await tester.pumpWidget(_host(bloc, _bid()));
      // pump() : le spinner du bouton anime en boucle.
      await tester.pump();

      final button = tester.widget<DonyButton>(find.byType(DonyButton));
      expect(button.label, 'Payer mon envoi');
      expect(button.isLoading, isTrue);
      expect(button.onPressed, isNull);
      expect(tester.getSize(find.byType(DonyButton)).height, 54);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // Aucun autre bouton d'action
      expect(find.text('Afficher le QR de remise'), findsNothing);
      expect(find.text('Suivi du colis'), findsNothing);
      expect(find.text('Noter le voyageur'), findsNothing);
      expect(find.text('Supprimer cette demande'), findsNothing);
    },
  );

  // Test 7 : « Supprimer cette demande » a quitté le footer (entrée du menu ⋮)
  for (final status in [
    'REJECTED',
    'CANCELLED',
    'NO_SHOW',
    'EXPIRED',
    'PARCEL_REFUSED',
  ]) {
    testWidgets(
      '7. $status → aucun footer, aucun bouton « Supprimer cette demande »',
      (tester) async {
        final bloc = _MockBidBloc();
        whenListen<BidState>(
          bloc,
          const Stream.empty(),
          initialState: BidInitial(),
        );

        await tester.pumpWidget(
          _host(bloc, _bid(status: status), paymentLoaded: true),
        );
        await tester.pumpAndSettle();

        expect(SenderStickyBar.hasAction(_bid(status: status)), isFalse);
        expect(find.text('Supprimer cette demande'), findsNothing);
        expect(find.byType(DonyButton), findsNothing);
        expect(tester.getSize(find.byType(SenderStickyBar)).height, 0);
      },
    );
  }

  // Test 9: ACCEPTED + stripe + payé → pas de badge, bouton QR seul
  testWidgets(
    '9. ACCEPTED stripe paymentLoaded=true existingPayment≠null → pas de badge, "Afficher le QR de remise"',
    (tester) async {
      final bloc = _MockBidBloc();
      whenListen<BidState>(
        bloc,
        const Stream.empty(),
        initialState: BidInitial(),
      );

      await tester.pumpWidget(
        _host(
          bloc,
          _bid(status: 'ACCEPTED'),
          paymentLoaded: true,
          existingPayment: _payment(),
        ),
      );
      await tester.pumpAndSettle();

      // Le badge « Paiement sécurisé » a quitté le footer (la carte Paiement du
      // corps dit déjà l'état) : seul le bouton reste.
      expect(find.textContaining('Paiement sécurisé'), findsNothing);
      expect(find.text('Afficher le QR de remise'), findsOneWidget);
      expect(find.byType(DonyButton), findsOneWidget);
    },
  );

  // Test 10: PENDING + stripe + payé → rien à faire : aucun badge, aucun footer
  testWidgets(
    '10. PENDING stripe paymentLoaded=true existingPayment≠null → aucun footer',
    (tester) async {
      final bloc = _MockBidBloc();
      whenListen<BidState>(
        bloc,
        const Stream.empty(),
        initialState: BidInitial(),
      );

      await tester.pumpWidget(
        _host(bloc, _bid(), paymentLoaded: true, existingPayment: _payment()),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Paiement sécurisé'), findsNothing);
      expect(find.byType(DonyButton), findsNothing);
      expect(tester.getSize(find.byType(SenderStickyBar)).height, 0);
    },
  );

  // ── Tests hasAction() static method ──────────────────────────────────────────

  group('hasAction() static', () {
    test('modification acceptée à payer en mobile money → true', () {
      final bid = _bid(
        status: 'COMPLETED',
        senderHasRated: true,
        amendments: const [
          BidAmendment(
            id: 'am-1',
            status: BidAmendmentStatus.paymentPending,
            rail: BidAmendment.railPawapay,
            grossAmount: 26.8,
          ),
        ],
      );
      expect(SenderStickyBar.hasAction(bid), isTrue);
    });

    test('modification en espèces ou close → pas d\'action de paiement', () {
      final bid = _bid(
        status: 'COMPLETED',
        senderHasRated: true,
        amendments: const [
          BidAmendment(
            id: 'am-1',
            status: BidAmendmentStatus.paymentPending,
            rail: BidAmendment.railCash,
            grossAmount: 26.8,
          ),
        ],
      );
      expect(SenderStickyBar.hasAction(bid), isFalse);
    });

    test('PENDING_CONFIRMATION → false (hero handles it)', () {
      final bid = _bid(
        status: 'ACCEPTED',
        cancellationNoShowStatus: 'PENDING_CONFIRMATION',
      );
      expect(SenderStickyBar.hasAction(bid), isFalse);
    });

    test('PENDING stripe → true', () {
      final bid = _bid();
      expect(SenderStickyBar.hasAction(bid), isTrue);
    });

    test('PENDING cash → false', () {
      final bid = _bid(paymentMethod: BidPaymentMethod.cash);
      expect(SenderStickyBar.hasAction(bid), isFalse);
    });

    // PENDING reste inchangé pour le mobile money : une offre mobile money
    // en attente d'acceptation n'a pas d'action, comme les espèces (arbitrage
    // task 11 — seul AWAITING_PAYMENT gagne le mobile money).
    test('PENDING mobile money → false', () {
      final bid = _bid(paymentMethod: BidPaymentMethod.mobileMoney);
      expect(SenderStickyBar.hasAction(bid), isFalse);
    });

    test('ACCEPTED → true', () {
      expect(SenderStickyBar.hasAction(_bid(status: 'ACCEPTED')), isTrue);
    });

    test('HANDED_OVER → true', () {
      expect(SenderStickyBar.hasAction(_bid(status: 'HANDED_OVER')), isTrue);
    });

    test('IN_TRANSIT → true', () {
      expect(SenderStickyBar.hasAction(_bid(status: 'IN_TRANSIT')), isTrue);
    });

    test('COMPLETED senderHasRated=false → true', () {
      expect(SenderStickyBar.hasAction(_bid(status: 'COMPLETED')), isTrue);
    });

    test('COMPLETED senderHasRated=true → false', () {
      expect(
        SenderStickyBar.hasAction(
          _bid(status: 'COMPLETED', senderHasRated: true),
        ),
        isFalse,
      );
    });

    test('DELIVERED senderHasRated=false → true', () {
      expect(SenderStickyBar.hasAction(_bid(status: 'DELIVERED')), isTrue);
    });

    // « Supprimer cette demande » vit dans le menu ⋮ : plus de footer.
    for (final status in [
      'REJECTED',
      'CANCELLED',
      'NO_SHOW',
      'EXPIRED',
      'PARCEL_REFUSED',
    ]) {
      test('$status → false (suppression dans le menu ⋮)', () {
        expect(SenderStickyBar.hasAction(_bid(status: status)), isFalse);
      });
    }

    test('PAYMENT_ESCROWED → false (not in any branch)', () {
      expect(
        SenderStickyBar.hasAction(_bid(status: 'PAYMENT_ESCROWED')),
        isFalse,
      );
    });

    test('AWAITING_PAYMENT stripe → true', () {
      expect(
        SenderStickyBar.hasAction(_bid(status: 'AWAITING_PAYMENT')),
        isTrue,
      );
    });

    test('AWAITING_PAYMENT cash → false', () {
      expect(
        SenderStickyBar.hasAction(
          _bid(
            status: 'AWAITING_PAYMENT',
            paymentMethod: BidPaymentMethod.cash,
          ),
        ),
        isFalse,
      );
    });

    test('AWAITING_PAYMENT mobile money → true', () {
      expect(
        SenderStickyBar.hasAction(
          _bid(
            status: 'AWAITING_PAYMENT',
            paymentMethod: BidPaymentMethod.mobileMoney,
          ),
        ),
        isTrue,
      );
    });
  });

  // ── PENDING_CONFIRMATION → SizedBox.shrink (no action) ───────────────────────

  testWidgets('11. PENDING_CONFIRMATION → SizedBox.shrink (bar invisible)', (
    tester,
  ) async {
    final bloc = _MockBidBloc();
    whenListen<BidState>(
      bloc,
      const Stream.empty(),
      initialState: BidInitial(),
    );

    await tester.pumpWidget(
      _host(
        bloc,
        _bid(
          status: 'ACCEPTED',
          cancellationNoShowStatus: 'PENDING_CONFIRMATION',
        ),
        paymentLoaded: true,
      ),
    );
    await tester.pumpAndSettle();

    // Bar must render nothing (SizedBox.shrink)
    expect(find.text('Payer mon envoi'), findsNothing);
    expect(find.text('Afficher le QR de remise'), findsNothing);
    expect(find.text('Suivi du colis'), findsNothing);
    expect(find.text('Supprimer cette demande'), findsNothing);
  });

  // ── HANDED_OVER → "Suivi du colis" ────────────────────────────────────────────

  testWidgets('12. HANDED_OVER → "Suivi du colis"', (tester) async {
    final bloc = _MockBidBloc();
    whenListen<BidState>(
      bloc,
      const Stream.empty(),
      initialState: BidInitial(),
    );

    await tester.pumpWidget(
      _host(bloc, _bid(status: 'HANDED_OVER'), paymentLoaded: true),
    );
    await tester.pumpAndSettle();

    expect(find.text('Suivi du colis'), findsOneWidget);
  });

  // ── DELIVERED non noté → 'Noter le voyageur' ──────────────────────────────────

  testWidgets('13. DELIVERED senderHasRated=false → "Noter le voyageur"', (
    tester,
  ) async {
    final bloc = _MockBidBloc();
    whenListen<BidState>(
      bloc,
      const Stream.empty(),
      initialState: BidInitial(),
    );

    await tester.pumpWidget(
      _host(bloc, _bid(status: 'DELIVERED'), paymentLoaded: true),
    );
    await tester.pumpAndSettle();

    expect(find.text('Noter le voyageur'), findsOneWidget);
  });

  // Test 20: AWAITING_PAYMENT stripe → "Payer mon envoi" (reprise paiement)
  testWidgets('20. AWAITING_PAYMENT stripe → "Payer mon envoi"', (
    tester,
  ) async {
    final bloc = _MockBidBloc();
    whenListen<BidState>(
      bloc,
      const Stream.empty(),
      initialState: BidInitial(),
    );

    await tester.pumpWidget(
      _host(bloc, _bid(status: 'AWAITING_PAYMENT'), paymentLoaded: true),
    );
    await tester.pumpAndSettle();

    expect(find.text('Payer mon envoi'), findsOneWidget);
    expect(
      find.byKey(const Key('sender-cancel-before-payment')),
      findsOneWidget,
    );
    expect(find.text('Annuler'), findsOneWidget);
  });

  // Test 21: AWAITING_PAYMENT stripe + paiement PENDING obsolète → bouton présent
  // (ne gate pas sur existingPayment ; pas de badge car badge = PENDING/ACCEPTED)
  testWidgets(
    '21. AWAITING_PAYMENT stripe existingPayment(PENDING) → "Payer mon envoi", pas de badge',
    (tester) async {
      final bloc = _MockBidBloc();
      whenListen<BidState>(
        bloc,
        const Stream.empty(),
        initialState: BidInitial(),
      );

      await tester.pumpWidget(
        _host(
          bloc,
          _bid(status: 'AWAITING_PAYMENT'),
          paymentLoaded: true,
          existingPayment: _payment(status: PaymentStatus.pending),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Payer mon envoi'), findsOneWidget);
      expect(find.textContaining('Paiement sécurisé'), findsNothing);
    },
  );

  // Test 22: AWAITING_PAYMENT cash → pas de "Payer mon envoi" (barre vide)
  testWidgets('22. AWAITING_PAYMENT cash → pas de "Payer mon envoi"', (
    tester,
  ) async {
    final bloc = _MockBidBloc();
    whenListen<BidState>(
      bloc,
      const Stream.empty(),
      initialState: BidInitial(),
    );

    await tester.pumpWidget(
      _host(
        bloc,
        _bid(status: 'AWAITING_PAYMENT', paymentMethod: BidPaymentMethod.cash),
        paymentLoaded: true,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Payer mon envoi'), findsNothing);
  });

  // Test 23: AWAITING_PAYMENT stripe → « Annuler la demande » → feuille de
  // confirmation → « Oui, annuler la demande » → vraie annulation (jamais le
  // masquage BidDeleteRequested, qui reste le repli du BLoC).
  testWidgets(
    '23. AWAITING_PAYMENT stripe → feuille → confirmer → BidCancelBeforePaymentRequested',
    (tester) async {
      final bloc = _MockBidBloc();
      whenListen<BidState>(
        bloc,
        const Stream.empty(),
        initialState: BidInitial(),
      );

      await tester.pumpWidget(
        _host(bloc, _bid(status: 'AWAITING_PAYMENT'), paymentLoaded: true),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('sender-cancel-before-payment')));
      await tester.pumpAndSettle();

      expect(find.text('Annuler la demande ?'), findsOneWidget);
      expect(
        find.text(
          'La carte ne sera pas débitée. Si le voyageur avait vu votre demande, il sera prévenu.',
        ),
        findsOneWidget,
      );
      expect(
        find.text('Votre conversation avec le voyageur reste disponible.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Oui, annuler la demande'));
      await tester.pumpAndSettle();

      final captured = verify(
        () =>
            bloc.add(captureAny(that: isA<BidCancelBeforePaymentRequested>())),
      ).captured;
      expect(captured, hasLength(1));
      final event = captured.single as BidCancelBeforePaymentRequested;
      expect(event.bidId, 'bid-test-1');
      expect(event.paymentMethod, 'stripe');
      verifyNever(() => bloc.add(any(that: isA<BidDeleteRequested>())));
      expect(find.text('Annuler la demande ?'), findsNothing);
    },
  );

  testWidgets('23 bis. feuille → « Garder la demande » → aucun événement', (
    tester,
  ) async {
    final bloc = _MockBidBloc();
    whenListen<BidState>(
      bloc,
      const Stream.empty(),
      initialState: BidInitial(),
    );

    await tester.pumpWidget(
      _host(bloc, _bid(status: 'AWAITING_PAYMENT'), paymentLoaded: true),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('sender-cancel-before-payment')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Garder la demande'));
    await tester.pumpAndSettle();

    verifyNever(() => bloc.add(any()));
    expect(find.text('Annuler la demande ?'), findsNothing);
  });

  testWidgets(
    '23 ter. AWAITING_PAYMENT mobile money → conséquence mobile money, rail mobile_money',
    (tester) async {
      final bloc = _MockBidBloc();
      whenListen<BidState>(
        bloc,
        const Stream.empty(),
        initialState: BidInitial(),
      );

      await tester.pumpWidget(
        _host(
          bloc,
          _bid(
            status: 'AWAITING_PAYMENT',
            paymentMethod: BidPaymentMethod.mobileMoney,
          ),
          paymentLoaded: true,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('sender-cancel-before-payment')));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Aucun paiement ne sera prélevé, le voyageur sera prévenu et ses kilos libérés.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Oui, annuler la demande'));
      await tester.pumpAndSettle();

      final event =
          verify(
                () => bloc.add(
                  captureAny(that: isA<BidCancelBeforePaymentRequested>()),
                ),
              ).captured.single
              as BidCancelBeforePaymentRequested;
      expect(event.paymentMethod, 'mobile_money');
    },
  );

  // Test 24: AWAITING_PAYMENT mobile money → boutons "Payer par mobile
  // money" et "Annuler" (jamais le bloc stripe en parallèle)
  testWidgets('24. AWAITING_PAYMENT mobile money → "Payer par mobile money" et '
      '"Annuler"', (tester) async {
    final bloc = _MockBidBloc();
    whenListen<BidState>(
      bloc,
      const Stream.empty(),
      initialState: BidInitial(),
    );

    await tester.pumpWidget(
      _host(
        bloc,
        _bid(
          status: 'AWAITING_PAYMENT',
          paymentMethod: BidPaymentMethod.mobileMoney,
        ),
        paymentLoaded: true,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Payer par mobile money'), findsOneWidget);
    expect(
      find.byKey(const Key('sender-cancel-before-payment')),
      findsOneWidget,
    );
    expect(find.text('Annuler'), findsOneWidget);
    expect(find.text('Payer mon envoi'), findsNothing);
  });

  // ── Tap tests that open bottom sheets (requires GetIt mocks) ─────────────────
  //
  // These tests tap buttons whose onPressed closures open bottom sheets that
  // resolve blocs via GetIt. We register mock instances before each test and
  // unregister them after to keep the suite isolated.

  group('onPressed tap coverage (opens bottom sheets)', () {
    late _MockTrackingBloc mockTrackingBloc;
    late _MockRatingBloc mockRatingBloc;

    setUp(() {
      mockTrackingBloc = _MockTrackingBloc();
      mockRatingBloc = _MockRatingBloc();
      whenListen<TrackingState>(
        mockTrackingBloc,
        const Stream.empty(),
        initialState: TrackingInitial(),
      );
      whenListen<RatingState>(
        mockRatingBloc,
        const Stream.empty(),
        initialState: const RatingInitial(),
      );

      // Register mocks in GetIt so the sheets can resolve them.
      if (!getIt.isRegistered<TrackingBloc>()) {
        getIt.registerFactory<TrackingBloc>(() => mockTrackingBloc);
      }
      if (!getIt.isRegistered<RatingBloc>()) {
        getIt.registerFactory<RatingBloc>(() => mockRatingBloc);
      }
    });

    tearDown(() async {
      if (getIt.isRegistered<TrackingBloc>()) {
        await getIt.unregister<TrackingBloc>();
      }
      if (getIt.isRegistered<RatingBloc>()) {
        await getIt.unregister<RatingBloc>();
      }
    });

    // ── ACCEPTED → tap "Afficher le QR de remise" → onPressed called (lines 181-183)

    testWidgets(
      '17. ACCEPTED cash → tap "Afficher le QR de remise" → onPressed executed',
      (tester) async {
        final bloc = _MockBidBloc();
        whenListen<BidState>(
          bloc,
          const Stream.empty(),
          initialState: BidInitial(),
        );

        await tester.pumpWidget(
          _host(
            bloc,
            _bid(status: 'ACCEPTED', paymentMethod: BidPaymentMethod.cash),
            paymentLoaded: true,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Afficher le QR de remise'), findsOneWidget);
        await tester.tap(find.text('Afficher le QR de remise'));
        await tester.pump();
      },
    );

    // ── HANDED_OVER → tap "Suivi du colis" → onPressed called (lines 196-200)

    testWidgets('18. HANDED_OVER → tap "Suivi du colis" → onPressed executed', (
      tester,
    ) async {
      final bloc = _MockBidBloc();
      whenListen<BidState>(
        bloc,
        const Stream.empty(),
        initialState: BidInitial(),
      );

      await tester.pumpWidget(
        _host(bloc, _bid(status: 'HANDED_OVER'), paymentLoaded: true),
      );
      await tester.pumpAndSettle();

      expect(find.text('Suivi du colis'), findsOneWidget);
      await tester.tap(find.text('Suivi du colis'));
      await tester.pump();
    });

    // Le bouton du bas fait le même geste que la tuile « Suivi » de « Votre
    // envoi » : la fenêtre du suivi, pas la frise seule.
    testWidgets(
      '18 bis. HANDED_OVER avec adresses → "Suivi du colis" ouvre la fenêtre '
      '« Suivi » (comme la tuile)',
      (tester) async {
        final bloc = _MockBidBloc();
        whenListen<BidState>(
          bloc,
          const Stream.empty(),
          initialState: BidInitial(),
        );

        await tester.pumpWidget(
          _host(
            bloc,
            _bid(
              status: 'HANDED_OVER',
              handoverAddress: const AddressData(
                label: '22 Rue du Séminaire, 94550 Chevilly-Larue, France',
                lat: 48.7667,
                lng: 2.3508,
              ),
              deliveryAddress: const AddressData(
                label: 'ACI 2000, Bamako, Mali',
                lat: 12.6362,
                lng: -8.0121,
              ),
            ),
            paymentLoaded: true,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Suivi du colis'));
        await tester.pumpAndSettle();

        // Contenu propre à la fenêtre : son bouton de pied et ses adresses.
        expect(find.text('Voir toutes les étapes et photos'), findsOneWidget);
        expect(find.textContaining('Chevilly-Larue'), findsWidgets);
      },
    );

    // ── COMPLETED non noté → tap "Noter le voyageur" → onPressed called (lines 214-218)

    testWidgets(
      '19. COMPLETED senderHasRated=false → tap "Noter le voyageur" → onPressed executed',
      (tester) async {
        final bloc = _MockBidBloc();
        whenListen<BidState>(
          bloc,
          const Stream.empty(),
          initialState: BidInitial(),
        );

        await tester.pumpWidget(
          _host(
            bloc,
            _bid(status: 'COMPLETED'),
            paymentLoaded: true,
            // Provide RatingBloc in the widget tree so RatingBottomSheet.show
            // can resolve it via context.read<RatingBloc>().
            ratingBloc: mockRatingBloc,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Noter le voyageur'), findsOneWidget);
        await tester.tap(find.text('Noter le voyageur'));
        await tester.pump();
      },
    );

    // ── Régression ARRIVED ────────────────────────────────────────────────────
    // Avant le fix, ARRIVED n'était pas listé : hasAction retombait sur
    // kEnvoisPasses (false) et le CTA « Suivi du colis » disparaissait.

    testWidgets('20. ARRIVED → hasAction true et CTA "Suivi du colis"', (
      tester,
    ) async {
      final bid = _bid(status: 'ARRIVED');
      expect(SenderStickyBar.hasAction(bid), isTrue);

      final bloc = _MockBidBloc();
      whenListen<BidState>(
        bloc,
        const Stream.empty(),
        initialState: BidInitial(),
      );

      await tester.pumpWidget(_host(bloc, bid, paymentLoaded: true));
      await tester.pumpAndSettle();

      expect(find.text('Suivi du colis'), findsOneWidget);
    });

    testWidgets('anglais — ACCEPTED : "Show the drop-off QR" traduit', (
      tester,
    ) async {
      final bid = _bid(
        status: 'ACCEPTED',
        paymentMethod: BidPaymentMethod.cash,
      );
      final bloc = _MockBidBloc();
      whenListen<BidState>(
        bloc,
        const Stream.empty(),
        initialState: BidInitial(),
      );

      useEnglish();
      await tester.pumpWidget(_host(bloc, bid, paymentLoaded: true));
      await tester.pumpAndSettle();

      expect(find.text('Show the drop-off QR'), findsOneWidget);
    });
  });

  // ── Supplément de prix à payer par carte (PR A2) ────────────────────────────

  group('supplément de prix', () {
    BidModel withSupplement({
      String status = 'ACCEPTED',
      String rail = 'STRIPE',
      BidSupplementStatus supplementStatus = BidSupplementStatus.proposed,
      BidPaymentMethod paymentMethod = BidPaymentMethod.stripe,
    }) => BidModel(
      id: 'bid-test-1',
      announcementId: 'ann-1',
      senderId: 'sender-1',
      status: status,
      paymentMethod: paymentMethod,
      supplement: BidSupplement(
        id: 'sup-1',
        status: supplementStatus,
        rail: rail,
        grossAmount: 16.8,
      ),
      createdAt: DateTime(2025),
      updatedAt: DateTime(2025),
    );

    setUp(() {
      getIt.registerFactory<SupplementPaymentCubit>(
        () => SupplementPaymentCubit(
          _MockSupplementRepository(),
          _MockAnalyticsService(),
        ),
      );
    });

    tearDown(() async => getIt.unregister<SupplementPaymentCubit>());

    test('hasAction vrai pour un supplément carte, mobile money ou espèces, '
        'même hors statut habituel (espèces : PR A4)', () {
      expect(
        SenderStickyBar.hasAction(withSupplement(status: 'PAYMENT_ESCROWED')),
        isTrue,
      );
      expect(
        SenderStickyBar.hasAction(
          withSupplement(
            status: 'PAYMENT_ESCROWED',
            rail: 'PAWAPAY',
            paymentMethod: BidPaymentMethod.mobileMoney,
          ),
        ),
        isTrue,
      );
      expect(
        SenderStickyBar.hasAction(
          withSupplement(
            status: 'PAYMENT_ESCROWED',
            rail: 'CASH',
            paymentMethod: BidPaymentMethod.cash,
          ),
        ),
        isTrue,
      );
    });

    testWidgets('carte, supplément en attente : « Payer » remplace le QR', (
      tester,
    ) async {
      final bloc = _MockBidBloc();
      whenListen<BidState>(
        bloc,
        const Stream.empty(),
        initialState: BidInitial(),
      );

      await tester.pumpWidget(
        _host(bloc, withSupplement(), paymentLoaded: true),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SupplementPayButton), findsOneWidget);
      expect(find.text('Afficher le QR de remise'), findsNothing);
    });

    testWidgets('carte, paiement interrompu (PAYMENT_PENDING) : « Payer » '
        'reste', (tester) async {
      final bloc = _MockBidBloc();
      whenListen<BidState>(
        bloc,
        const Stream.empty(),
        initialState: BidInitial(),
      );

      await tester.pumpWidget(
        _host(
          bloc,
          withSupplement(supplementStatus: BidSupplementStatus.paymentPending),
          paymentLoaded: true,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SupplementPayButton), findsOneWidget);
    });

    testWidgets('mobile money : « Payer » remplace le QR (PR A3)', (
      tester,
    ) async {
      final bloc = _MockBidBloc();
      whenListen<BidState>(
        bloc,
        const Stream.empty(),
        initialState: BidInitial(),
      );

      await tester.pumpWidget(
        _host(
          bloc,
          withSupplement(
            rail: 'PAWAPAY',
            paymentMethod: BidPaymentMethod.mobileMoney,
          ),
          paymentLoaded: true,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SupplementPayButton), findsOneWidget);
      expect(find.text('Afficher le QR de remise'), findsNothing);
    });

    testWidgets('supplément payé : retour à l\'action du statut', (
      tester,
    ) async {
      final bloc = _MockBidBloc();
      whenListen<BidState>(
        bloc,
        const Stream.empty(),
        initialState: BidInitial(),
      );

      await tester.pumpWidget(
        _host(
          bloc,
          withSupplement(supplementStatus: BidSupplementStatus.paid),
          paymentLoaded: true,
          existingPayment: _payment(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SupplementPayButton), findsNothing);
    });
  });

  // Décision du propriétaire : colis ACCEPTED, le QR du colis reste au talon
  // quand le footer ne propose pas « Afficher le QR de remise » (paiement
  // carte introuvable, déclaration d'absence en attente). Partout ailleurs,
  // pas de QR au talon avant la remise. Déclaration contestée ou confirmée :
  // le QR n'est proposé nulle part, le back refuserait le scan.
  group('leavesQrToTalon', () {
    const methods = BidPaymentMethod.values;
    const absences = <String?>[
      null,
      'PENDING_CONFIRMATION',
      'CONTESTED',
      'CONFIRMED',
      'RESOLVED',
    ];
    // (paiement lu, paiement trouvé)
    const payments = <(bool, bool)>[
      (false, false),
      (true, false),
      (true, true),
    ];

    for (final method in methods) {
      for (final absence in absences) {
        for (final (loaded, found) in payments) {
          final blocked = absence == 'CONTESTED' || absence == 'CONFIRMED';
          final expected =
              !blocked &&
              (absence == 'PENDING_CONFIRMATION' ||
                  (method == BidPaymentMethod.stripe && loaded && !found));
          testWidgets(
            'ACCEPTED ${method.name}, absence ${absence ?? 'aucune'}, '
            'paiement ${loaded ? (found ? 'trouvé' : 'introuvable') : 'en lecture'}'
            ' → ${expected ? 'QR au talon' : 'pas de QR au talon'}',
            (tester) async {
              final bid = _bid(
                status: 'ACCEPTED',
                paymentMethod: method,
                cancellationNoShowStatus: absence,
              );
              final payment = found ? _payment() : null;
              expect(
                SenderStickyBar.leavesQrToTalon(
                  bid,
                  paymentLoaded: loaded,
                  existingPayment: payment,
                ),
                expected,
              );

              // Le footer et le talon ne proposent jamais le QR tous les deux,
              // et l'un des deux le propose dès que le paiement est lu.
              final bloc = _MockBidBloc();
              whenListen<BidState>(
                bloc,
                const Stream.empty(),
                initialState: BidInitial(),
              );
              await tester.pumpWidget(
                _host(
                  bloc,
                  bid,
                  paymentLoaded: loaded,
                  existingPayment: payment,
                ),
              );
              await tester.pump();
              final footerQr = find
                  .text('Afficher le QR de remise')
                  .evaluate()
                  .isNotEmpty;
              expect(footerQr && expected, isFalse);
              if (blocked) {
                expect(footerQr, isFalse);
              } else if (loaded) {
                expect(footerQr || expected, isTrue);
              }
            },
          );
        }
      }
    }

    test('supplément ou modification à payer : pas de QR au talon', () {
      final supplement = BidModel(
        id: 'bid-test-1',
        announcementId: 'ann-1',
        senderId: 'sender-1',
        status: 'ACCEPTED',
        supplement: const BidSupplement(
          id: 'sup-1',
          status: BidSupplementStatus.proposed,
          rail: 'STRIPE',
          grossAmount: 16.8,
        ),
        createdAt: DateTime(2025),
        updatedAt: DateTime(2025),
      );
      expect(SupplementPayButton.canPay(supplement), isTrue);
      expect(
        SenderStickyBar.leavesQrToTalon(
          supplement,
          paymentLoaded: true,
          existingPayment: _payment(),
        ),
        isFalse,
      );
    });

    // Modification acceptée à payer en mobile money : « Payer » prend le
    // footer, le QR ne revient pas au talon (le voyageur attend le dépôt),
    // que le paiement du colis soit trouvé ou non.
    for (final found in [true, false]) {
      testWidgets('modification à payer, paiement '
          '${found ? 'trouvé' : 'introuvable'} : « Payer » au footer, pas de '
          'QR au talon', (tester) async {
        final bloc = _MockBidBloc();
        whenListen<BidState>(
          bloc,
          const Stream.empty(),
          initialState: BidInitial(),
        );
        final bid = _bid(
          status: 'ACCEPTED',
          amendments: const [
            BidAmendment(
              id: 'am-1',
              status: BidAmendmentStatus.paymentPending,
              rail: BidAmendment.railPawapay,
              grossAmount: 26.8,
            ),
          ],
        );
        final payment = found ? _payment() : null;
        expect(
          SenderStickyBar.leavesQrToTalon(
            bid,
            paymentLoaded: true,
            existingPayment: payment,
          ),
          isFalse,
        );

        await tester.pumpWidget(
          _host(bloc, bid, paymentLoaded: true, existingPayment: payment),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('amendment-pay-btn')), findsOneWidget);
        expect(find.text('Afficher le QR de remise'), findsNothing);
        expect(find.text('Payer mon envoi'), findsNothing);
      });
    }

    for (final status in [
      'PENDING',
      'AWAITING_PAYMENT',
      'HANDED_OVER',
      'IN_TRANSIT',
      'ARRIVED',
      'DELIVERED',
      'COMPLETED',
      'CANCELLED',
    ]) {
      test('$status : jamais (le talon garde son comportement)', () {
        for (final absence in absences) {
          expect(
            SenderStickyBar.leavesQrToTalon(
              _bid(status: status, cancellationNoShowStatus: absence),
              paymentLoaded: true,
            ),
            isFalse,
            reason: absence,
          );
        }
      });
    }
  });

  // Colis ACCEPTED payé par carte, paiement lu : ce que montrent le footer et
  // le talon pour chaque état de la déclaration d'absence de l'expéditeur.
  // Contestée ou confirmée : ni QR ni bouton, aucun footer réservé ; la carte
  // d'information du corps dit que l'équipe examine la déclaration.
  group('déclaration d\'absence × paiement : footer et talon', () {
    const qr = 'Afficher le QR de remise';
    const pay = 'Payer mon envoi';
    // (déclaration, paiement trouvé, bouton du footer, QR au talon, footer)
    const table = <(String?, bool, String?, bool, bool)>[
      (null, true, qr, false, true),
      (null, false, pay, true, true),
      ('PENDING_CONFIRMATION', true, null, true, false),
      ('PENDING_CONFIRMATION', false, null, true, false),
      ('CONTESTED', true, null, false, false),
      ('CONTESTED', false, null, false, false),
      ('CONFIRMED', true, null, false, false),
      ('CONFIRMED', false, null, false, false),
      ('RESOLVED', true, qr, false, true),
      ('RESOLVED', false, pay, true, true),
    ];
    for (final (absence, found, button, talon, footer) in table) {
      testWidgets(
        '${absence ?? 'aucune'}, paiement ${found ? 'trouvé' : 'introuvable'}'
        ' → footer ${button ?? 'vide'}, ${talon ? 'QR au talon' : 'pas de QR au talon'}',
        (tester) async {
          final bid = _bid(
            status: 'ACCEPTED',
            cancellationNoShowStatus: absence,
          );
          final payment = found ? _payment() : null;
          expect(
            SenderStickyBar.leavesQrToTalon(
              bid,
              paymentLoaded: true,
              existingPayment: payment,
            ),
            talon,
          );
          expect(SenderStickyBar.hasAction(bid), footer);
          expect(
            SenderStickyBar.handoverBlockedByNoShow(bid),
            absence == 'CONTESTED' || absence == 'CONFIRMED',
          );

          final bloc = _MockBidBloc();
          whenListen<BidState>(
            bloc,
            const Stream.empty(),
            initialState: BidInitial(),
          );
          await tester.pumpWidget(
            _host(bloc, bid, paymentLoaded: true, existingPayment: payment),
          );
          await tester.pump();
          expect(find.text(qr), button == qr ? findsOneWidget : findsNothing);
          expect(find.text(pay), button == pay ? findsOneWidget : findsNothing);
          if (button == null) {
            expect(find.byType(DonyButton), findsNothing);
            expect(tester.getSize(find.byType(SenderStickyBar)).height, 0);
          }
        },
      );
    }

    test('hors ACCEPTED, une déclaration tranchée ne bloque rien', () {
      for (final status in ['HANDED_OVER', 'CANCELLED', 'NO_SHOW']) {
        expect(
          SenderStickyBar.handoverBlockedByNoShow(
            _bid(status: status, cancellationNoShowStatus: 'CONFIRMED'),
          ),
          isFalse,
          reason: status,
        );
      }
    });
  });

  // ── « Noter le voyageur » : la file des avis, sinon l'ancienne feuille ──────

  group('Noter le voyageur et la file des avis', () {
    late _MockResolver resolver;
    late _MockRatingBloc ratingBloc;

    setUp(() {
      resolver = _MockResolver();
      ratingBloc = _MockRatingBloc();
      whenListen<RatingState>(
        ratingBloc,
        const Stream.empty(),
        initialState: const RatingInitial(),
      );
      getIt
        ..registerSingleton<RatingEntryResolver>(resolver)
        ..registerSingleton<RatingEntryCubit>(RatingEntryCubit(resolver));
    });

    tearDown(() async {
      await getIt.unregister<RatingEntryCubit>();
      await getIt.unregister<RatingEntryResolver>();
    });

    Future<List<String>> pumpRouted(WidgetTester tester) async {
      final bloc = _MockBidBloc();
      whenListen<BidState>(
        bloc,
        const Stream.empty(),
        initialState: BidInitial(),
      );
      final pushed = <String>[];
      final router = GoRouter(
        initialLocation: '/bids/bid-test-1',
        routes: [
          GoRoute(
            path: '/bids/:id',
            builder: (_, _) => BlocProvider<BidBloc>.value(
              value: bloc,
              child: BlocProvider<RatingBloc>.value(
                value: ratingBloc,
                child: Scaffold(
                  bottomNavigationBar: SenderStickyBar(
                    bid: _bid(status: 'COMPLETED'),
                    isLoading: false,
                    paymentLoaded: true,
                  ),
                ),
              ),
            ),
          ),
          GoRoute(
            path: '/ratings/pending',
            builder: (_, state) {
              pushed.add(state.uri.toString());
              return const Scaffold(body: Text('file-test'));
            },
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.light(), routerConfig: router),
      );
      await tester.pumpAndSettle();
      return pushed;
    }

    testWidgets('colis dans la file : la file, placée sur ce colis', (
      tester,
    ) async {
      when(
        () => resolver.forBid('bid-test-1'),
      ).thenAnswer((_) async => RatingEntry.queue);
      final pushed = await pumpRouted(tester);

      await tester.tap(find.text('Noter le voyageur'));
      await tester.pumpAndSettle();

      expect(pushed, ['/ratings/pending?focus=bid-test-1&source=button']);
    });

    testWidgets('double appui pendant la lecture : bouton en chargement, '
        'file ouverte une seule fois', (tester) async {
      final gate = Completer<RatingEntry>();
      when(() => resolver.forBid('bid-test-1')).thenAnswer((_) => gate.future);
      final pushed = await pumpRouted(tester);

      await tester.tap(find.text('Noter le voyageur'));
      await tester.pump();
      final button = tester.widget<DonyButton>(find.byType(DonyButton).last);
      expect(button.isLoading, isTrue);
      await tester.tap(find.byType(DonyButton).last, warnIfMissed: false);
      await tester.pump();

      gate.complete(RatingEntry.queue);
      await tester.pumpAndSettle();

      expect(pushed, ['/ratings/pending?focus=bid-test-1&source=button']);
      verify(() => resolver.forBid('bid-test-1')).called(1);
    });

    testWidgets('colis hors de la file : l\'ancienne feuille de note', (
      tester,
    ) async {
      when(
        () => resolver.forBid('bid-test-1'),
      ).thenAnswer((_) async => RatingEntry.legacy);
      final pushed = await pumpRouted(tester);

      await tester.tap(find.text('Noter le voyageur'));
      await tester.pumpAndSettle();

      expect(pushed, isEmpty);
      expect(find.textContaining('Évaluer'), findsOneWidget);
    });
  });

  group('achat en ligne', () {
    Future<void> pumpShopping(WidgetTester tester, BidModel bid) async {
      final bloc = _MockBidBloc();
      whenListen<BidState>(
        bloc,
        const Stream.empty(),
        initialState: BidInitial(),
      );
      await tester.pumpWidget(
        _host(bloc, bid, paymentLoaded: true, existingPayment: _payment()),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('accepté sans commande, boutique connue : « Commander chez '
        'Zara », puis « C\'est commandé » dessous, jamais le QR', (
      tester,
    ) async {
      // Largeur d'un téléphone : les deux libellés n'y tiennent pas côte à
      // côte.
      tester.view.physicalSize = const Size(390, 844) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await pumpShopping(tester, shoppingTestBid());
      expect(find.text('Commander chez Zara'), findsOneWidget);
      expect(find.text("C'est commandé"), findsOneWidget);
      expect(find.byType(DonyButton), findsNWidgets(2));
      expect(
        tester.getTopLeft(find.text('Commander chez Zara')).dy,
        lessThan(tester.getTopLeft(find.text("C'est commandé")).dy),
      );
      expect(find.text('Afficher le QR de remise'), findsNothing);
    });

    testWidgets('voyageur parti sans l’achat, rien de commandé : jamais '
        '« Commander », la fiche propose d’attendre ou d’annuler', (
      tester,
    ) async {
      await pumpShopping(
        tester,
        shoppingTestBid(
          shopping: shoppingTestView(state: ShoppingState.deferred),
        ),
      );
      expect(find.byType(DonyButton), findsNothing);
    });

    testWidgets('boutique inconnue sans lien : « C\'est commandé » seul', (
      tester,
    ) async {
      await pumpShopping(
        tester,
        shoppingTestBid(
          shopping: shoppingTestView(
            merchantCode: null,
            merchantName: 'Decathlon',
          ),
        ),
      );
      expect(find.text("C'est commandé"), findsOneWidget);
      expect(find.textContaining('Commander chez'), findsNothing);
      expect(find.text('Afficher le QR de remise'), findsNothing);
    });

    testWidgets('commande enregistrée : pied vide, jamais le QR', (
      tester,
    ) async {
      await pumpShopping(
        tester,
        shoppingTestBid(
          shopping: shoppingTestView(orders: [shoppingTestOrder()]),
        ),
      );
      expect(find.byType(DonyButton), findsNothing);
      expect(find.text('Afficher le QR de remise'), findsNothing);
    });

    testWidgets('achat en ligne sans bloc shopping : aucun plantage, pas de '
        'QR', (tester) async {
      await pumpShopping(tester, shoppingTestBid(withShopping: false));
      expect(tester.takeException(), isNull);
      expect(find.text('Afficher le QR de remise'), findsNothing);
    });

    test('le QR n\'est jamais laissé au talon d\'un achat en ligne', () {
      for (final (loaded, payment) in [
        (false, null),
        (true, null),
        (true, _payment()),
      ]) {
        expect(
          SenderStickyBar.leavesQrToTalon(
            shoppingTestBid(),
            paymentLoaded: loaded,
            existingPayment: payment,
          ),
          isFalse,
        );
      }
    });

    testWidgets('carte pas encore payée : « Payer mon envoi » d\'abord', (
      tester,
    ) async {
      final bloc = _MockBidBloc();
      whenListen<BidState>(
        bloc,
        const Stream.empty(),
        initialState: BidInitial(),
      );
      await tester.pumpWidget(
        _host(bloc, shoppingTestBid(), paymentLoaded: true),
      );
      await tester.pumpAndSettle();
      expect(find.text('Payer mon envoi'), findsOneWidget);
      expect(find.text("C'est commandé"), findsNothing);
    });

    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets(
        '360 dp ${locale.languageCode} : « Commander chez … » sur une '
        'ligne, jamais rapetissé',
        (tester) async {
          await loadAppFonts();
          tester.view.physicalSize = const Size(360, 780) * 3;
          tester.view.devicePixelRatio = 3;
          addTearDown(tester.view.reset);
          final bloc = _MockBidBloc();
          whenListen<BidState>(
            bloc,
            const Stream.empty(),
            initialState: BidInitial(),
          );
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.light(),
              locale: locale,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: BlocProvider<BidBloc>.value(
                value: bloc,
                child: Scaffold(
                  bottomNavigationBar: SenderStickyBar(
                    bid: shoppingTestBid(
                      shopping: shoppingTestView(
                        merchantCode: 'zalando',
                        merchantName: 'Zalando Lounge Privé Outlet',
                      ),
                    ),
                    isLoading: false,
                    paymentLoaded: true,
                    existingPayment: _payment(),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          // « Commander chez … », puis « C'est commandé ».
          final buttons = find.byType(DonyButton);
          expect(buttons, findsNWidgets(2));
          // Aucun libellé rapetissé par le FittedBox du bouton : le texte,
          // mesuré à sa taille normale, tient dans la place qu'il reçoit.
          for (final button in tester.widgetList<DonyButton>(buttons)) {
            final label = find.descendant(
              of: find.byWidget(button),
              matching: find.text(button.label),
            );
            final fitted = find.ancestor(
              of: label,
              matching: find.byType(FittedBox),
            );
            expect(
              tester.getSize(label).width,
              lessThanOrEqualTo(tester.getSize(fitted.first).width + 0.5),
              reason: button.label,
            );
          }
        },
      );
    }
  });
}
