import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/matching/bloc/bid_acceptance_bloc.dart';
import 'package:dony/features/matching/bloc/bid_acceptance_event.dart' as ace;
import 'package:dony/features/matching/bloc/bid_acceptance_state.dart' as acs;
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/bloc/bid_state.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/presentation/widgets/bid_accept_dispatch.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/shopping_consent_test_helpers.dart';

class MockBidBloc extends MockBloc<BidEvent, BidState> implements BidBloc {}

class MockBidAcceptanceBloc
    extends MockBloc<ace.BidAcceptanceEvent, acs.BidAcceptanceState>
    implements BidAcceptanceBloc {}

BidModel _makeBid(BidPaymentMethod method) => BidModel(
  id: 'bid-001',
  announcementId: 'ann-001',
  senderId: 'sender-001',
  weightKg: 5,
  status: 'PENDING',
  paymentMethod: method,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

void main() {
  setUpAll(() {
    registerFallbackValue(BidAcceptRequested('fallback'));
    registerFallbackValue(BidAcceptMobileMoneyRequested('fallback'));
    registerFallbackValue(ace.BidAcceptRequested('fallback'));
  });

  late MockBidBloc bidBloc;
  late MockBidAcceptanceBloc accBloc;
  late BuildContext capturedContext;

  setUp(() {
    bidBloc = MockBidBloc();
    accBloc = MockBidAcceptanceBloc();
    when(() => bidBloc.state).thenReturn(BidInitial());
    when(() => accBloc.state).thenReturn(acs.BidAcceptanceInitial());
  });

  tearDown(() {
    bidBloc.close();
    accBloc.close();
  });

  // Fournit BidBloc et BidAcceptanceBloc puis capture un BuildContext
  // descendant, pour appeler dispatchBidAccept directement (fonction pure
  // de branchement, pas besoin de passer par un bouton/tap).
  Future<void> pumpProviders(WidgetTester tester) => tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider<BidBloc>.value(value: bidBloc),
        BlocProvider<BidAcceptanceBloc>.value(value: accBloc),
      ],
      child: MaterialApp(
        home: Builder(
          builder: (context) {
            capturedContext = context;
            return const SizedBox.shrink();
          },
        ),
      ),
    ),
  );

  group('dispatchBidAccept', () {
    testWidgets(
      'espèces : BidAcceptRequested sur BidAcceptanceBloc, jamais sur BidBloc',
      (tester) async {
        await pumpProviders(tester);

        dispatchBidAccept(capturedContext, _makeBid(BidPaymentMethod.cash));

        verify(
          () => accBloc.add(any(that: isA<ace.BidAcceptRequested>())),
        ).called(1);
        verifyNever(() => bidBloc.add(any()));
      },
    );

    testWidgets(
      'mobile money : BidAcceptMobileMoneyRequested sur BidBloc, jamais sur '
      'BidAcceptanceBloc',
      (tester) async {
        await pumpProviders(tester);

        dispatchBidAccept(
          capturedContext,
          _makeBid(BidPaymentMethod.mobileMoney),
        );

        verify(
          () => bidBloc.add(any(that: isA<BidAcceptMobileMoneyRequested>())),
        ).called(1);
        verifyNever(() => accBloc.add(any()));
      },
    );

    testWidgets(
      'stripe (et tout autre mode) : BidAcceptRequested sur BidBloc, jamais '
      'sur BidAcceptanceBloc',
      (tester) async {
        await pumpProviders(tester);

        dispatchBidAccept(capturedContext, _makeBid(BidPaymentMethod.stripe));

        verify(
          () => bidBloc.add(any(that: isA<BidAcceptRequested>())),
        ).called(1);
        verifyNever(() => accBloc.add(any()));
      },
    );

    testWidgets('blocs passés explicitement : ils priment sur ceux du '
        'contexte, pour chaque moyen de paiement', (tester) async {
      await pumpProviders(tester);
      final ownBids = MockBidBloc();
      final ownAcceptance = MockBidAcceptanceBloc();
      addTearDown(ownBids.close);
      addTearDown(ownAcceptance.close);

      for (final method in BidPaymentMethod.values) {
        dispatchBidAccept(
          capturedContext,
          _makeBid(method),
          bids: ownBids,
          acceptance: ownAcceptance,
        );
      }

      verify(
        () => ownAcceptance.add(any(that: isA<ace.BidAcceptRequested>())),
      ).called(1);
      verify(
        () => ownBids.add(any(that: isA<BidAcceptMobileMoneyRequested>())),
      ).called(1);
      verify(
        () => ownBids.add(any(that: isA<BidAcceptRequested>())),
      ).called(BidPaymentMethod.values.length - 2);
      verifyNever(() => bidBloc.add(any()));
      verifyNever(() => accBloc.add(any()));
    });
  });

  group('achat en ligne (accord de réception)', () {
    late MockShoppingRepository shopping;

    setUp(() async {
      await getIt.reset();
      shopping = registerShoppingConsentFakes();
    });

    tearDown(() => getIt.reset());

    BidModel shoppingBid({
      BidPaymentMethod method = BidPaymentMethod.stripe,
      bool consentGiven = false,
    }) => asShoppingBid(_makeBid(method), consentGiven: consentGiven);

    testWidgets('confirmBidAccept : colis ordinaire, vrai sans feuille', (
      tester,
    ) async {
      await pumpProviders(tester);
      late bool ok;
      unawaited(
        confirmBidAccept(
          capturedContext,
          _makeBid(BidPaymentMethod.stripe),
        ).then((v) => ok = v),
      );
      await tester.pumpAndSettle();

      expect(ok, isTrue);
      expect(consentSheetTitle, findsNothing);
    });

    testWidgets('confirmBidAccept : achat en ligne sans accord, la feuille '
        'd’abord ; fermée, faux', (tester) async {
      await pumpProviders(tester);
      bool? ok;
      unawaited(
        confirmBidAccept(capturedContext, shoppingBid()).then((v) => ok = v),
      );
      await tester.pumpAndSettle();

      expect(consentSheetTitle, findsOneWidget);
      expect(ok, isNull);

      await closeConsentSheet(tester);
      await tester.pumpAndSettle();
      expect(ok, isFalse);
      verifyNever(() => shopping.recordConsent(any(), any()));
    });

    testWidgets('confirmBidAccept : accord enregistré, vrai', (tester) async {
      await pumpProviders(tester);
      bool? ok;
      unawaited(
        confirmBidAccept(capturedContext, shoppingBid()).then((v) => ok = v),
      );
      await tester.pumpAndSettle();
      await completeConsentSheet(tester);
      await tester.pumpAndSettle();

      expect(ok, isTrue);
      verify(() => shopping.recordConsent('bid-001', any())).called(1);
    });

    testWidgets('confirmBidAccept : accord déjà donné, vrai sans feuille', (
      tester,
    ) async {
      await pumpProviders(tester);
      bool? ok;
      unawaited(
        confirmBidAccept(
          capturedContext,
          shoppingBid(consentGiven: true),
        ).then((v) => ok = v),
      );
      await tester.pumpAndSettle();

      expect(ok, isTrue);
      expect(consentSheetTitle, findsNothing);
    });

    testWidgets('course : 422 shopping-reception-consent-required sur '
        'l’acceptation, la feuille se rouvre', (tester) async {
      final states = StreamController<BidState>.broadcast();
      addTearDown(states.close);
      whenListen(bidBloc, states.stream, initialState: BidInitial());
      await pumpProviders(tester);

      dispatchBidAccept(capturedContext, shoppingBid(consentGiven: true));
      verify(() => bidBloc.add(any(that: isA<BidAcceptRequested>()))).called(1);

      states.add(BidLoading());
      states.add(
        BidError(
          const ValidationException(
            'consent',
            code: 'shopping-reception-consent-required',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(consentSheetTitle, findsOneWidget);
    });

    testWidgets('course côté espèces : BidFailed du même colis, la feuille '
        'se rouvre', (tester) async {
      final states = StreamController<acs.BidAcceptanceState>.broadcast();
      addTearDown(states.close);
      whenListen(
        accBloc,
        states.stream,
        initialState: acs.BidAcceptanceInitial(),
      );
      await pumpProviders(tester);

      dispatchBidAccept(
        capturedContext,
        shoppingBid(method: BidPaymentMethod.cash, consentGiven: true),
      );
      states.add(
        acs.BidFailed(
          reason: acs.BidFailureReason.refused,
          error: const ValidationException(
            'consent',
            code: 'shopping-reception-consent-required',
          ),
          bidId: 'bid-001',
        ),
      );
      await tester.pumpAndSettle();

      expect(consentSheetTitle, findsOneWidget);
    });

    testWidgets('autre refus ou succès : aucune feuille', (tester) async {
      final states = StreamController<BidState>.broadcast();
      addTearDown(states.close);
      whenListen(bidBloc, states.stream, initialState: BidInitial());
      await pumpProviders(tester);

      dispatchBidAccept(capturedContext, _makeBid(BidPaymentMethod.stripe));
      states.add(
        BidError(const ConflictException('x', code: 'capacity-insufficient')),
      );
      await tester.pumpAndSettle();
      // Un refus « accord requis » arrivé APRÈS la réponse suivie n'est pas
      // attribué à cette acceptation.
      states.add(
        BidError(
          const ValidationException(
            'consent',
            code: 'shopping-reception-consent-required',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(consentSheetTitle, findsNothing);
    });
  });
}
