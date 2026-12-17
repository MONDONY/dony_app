import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/matching/bloc/bid_acceptance_bloc.dart';
import 'package:dony/features/matching/bloc/bid_acceptance_event.dart' as ace;
import 'package:dony/features/matching/bloc/bid_acceptance_state.dart' as acs;
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/bloc/bid_state.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/messaging/presentation/widgets/chat_bid_decision_bar.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/l10n_test_helpers.dart';

class _MockBidBloc extends MockBloc<BidEvent, BidState> implements BidBloc {}

class _MockAcceptanceBloc
    extends MockBloc<ace.BidAcceptanceEvent, acs.BidAcceptanceState>
    implements BidAcceptanceBloc {}

BidModel _bid(String status, {BidPaymentMethod? method}) => BidModel(
  id: 'bid-001',
  announcementId: 'ann-001',
  senderId: 'sender-001',
  weightKg: 5,
  status: status,
  paymentMethod: method ?? BidPaymentMethod.stripe,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

void main() {
  setUpAll(() {
    registerFallbackValue(BidDetailRequested('x'));
    registerFallbackValue(BidAcceptRequested('x'));
    registerFallbackValue(BidRejectRequested('x'));
    registerFallbackValue(ace.BidAcceptRequested('x'));
  });

  late _MockBidBloc bidBloc;
  late _MockAcceptanceBloc accBloc;
  late StreamController<BidState> bidStates;
  late StreamController<acs.BidAcceptanceState> accStates;
  late GoRouter router;
  var afterAcceptCalls = 0;
  var decidedCalls = 0;

  setUp(() {
    DonySnackbar.clearDedup();
    afterAcceptCalls = 0;
    decidedCalls = 0;
    bidBloc = _MockBidBloc();
    accBloc = _MockAcceptanceBloc();
    bidStates = StreamController<BidState>.broadcast();
    accStates = StreamController<acs.BidAcceptanceState>.broadcast();
  });

  tearDown(() async {
    await bidStates.close();
    await accStates.close();
  });

  Future<void> pump(
    WidgetTester tester, {
    BidState? initial,
    Locale locale = const Locale('fr'),
  }) async {
    tester.view.physicalSize = const Size(360 * 3, 800 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    whenListen(
      bidBloc,
      bidStates.stream,
      initialState: initial ?? BidDetailLoaded(_bid('PENDING')),
    );
    whenListen(
      accBloc,
      accStates.stream,
      initialState: acs.BidAcceptanceInitial(),
    );
    router = GoRouter(
      initialLocation: '/chat',
      routes: [
        GoRoute(
          path: '/chat',
          builder: (_, _) => Scaffold(
            body: const SizedBox.expand(),
            bottomNavigationBar: ChatBidDecisionBar(
              bidId: 'bid-001',
              createBidBloc: () => bidBloc,
              createAcceptanceBloc: () => accBloc,
              afterAccept: (_) => afterAcceptCalls++,
              onDecided: () => decidedCalls++,
            ),
          ),
        ),
        GoRoute(
          path: '/bids/:bidId',
          builder: (_, state) =>
              Scaffold(body: Text('detail ${state.pathParameters['bidId']}')),
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp.router(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
    await tester.pump();
  }

  group('ChatBidDecisionBar', () {
    testWidgets('charge le colis par son identifiant', (tester) async {
      await pump(tester, initial: BidInitial());

      verify(
        () => bidBloc.add(
          any(
            that: isA<BidDetailRequested>().having(
              (e) => e.bidId,
              'bidId',
              'bid-001',
            ),
          ),
        ),
      ).called(1);
    });

    testWidgets('demande en attente : Refuser et Accepter, sans '
        '« Poser une question »', (tester) async {
      await pump(tester);

      expect(find.widgetWithText(DonyButton, 'Refuser'), findsOneWidget);
      expect(find.widgetWithText(DonyButton, 'Accepter'), findsOneWidget);
      expect(find.text('Poser une question'), findsNothing);
    });

    testWidgets('paiement carte autorisé en attente de réponse : visible', (
      tester,
    ) async {
      await pump(tester, initial: BidDetailLoaded(_bid('PAYMENT_ESCROWED')));

      expect(find.widgetWithText(DonyButton, 'Accepter'), findsOneWidget);
    });

    testWidgets('rien avant le chargement, ni sur une demande déjà acceptée', (
      tester,
    ) async {
      await pump(tester, initial: BidLoading());
      expect(find.byType(DonyButton), findsNothing);

      bidStates.add(BidDetailLoaded(_bid('ACCEPTED')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(DonyButton), findsNothing);
    });

    testWidgets('Accepter dispatche l\'acceptation du moyen de paiement', (
      tester,
    ) async {
      await pump(tester);

      await tester.tap(find.widgetWithText(DonyButton, 'Accepter'));
      await tester.pump();

      verify(() => bidBloc.add(any(that: isA<BidAcceptRequested>()))).called(1);
    });

    testWidgets('acceptation réussie : message, consentement de suivi, '
        'colis relu et barre retirée', (tester) async {
      await pump(tester);

      accStates.add(acs.BidAccepted());
      await tester.pump(const Duration(milliseconds: 300));
      bidStates.add(BidDetailLoaded(_bid('ACCEPTED')));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Demande acceptée !'), findsOneWidget);
      expect(afterAcceptCalls, 1);
      expect(decidedCalls, 1, reason: 'le chat relit sa conversation');
      expect(decidedCalls, 1, reason: 'le chat relit sa conversation');
      expect(find.byType(DonyButton), findsNothing);
      verify(
        () => bidBloc.add(any(that: isA<BidDetailRequested>())),
      ).called(greaterThanOrEqualTo(2));
    });

    testWidgets('acceptation par carte réussie (BidBloc) : message et barre '
        'retirée', (tester) async {
      await pump(tester);

      bidStates.add(BidAccepted(_bid('ACCEPTED')));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Demande acceptée !'), findsOneWidget);
      expect(afterAcceptCalls, 1);
      expect(decidedCalls, 1, reason: 'le chat relit sa conversation');
      expect(find.byType(DonyButton), findsNothing);
    });

    testWidgets('refus réussi : message, barre retirée, le voyageur reste '
        'dans le chat', (tester) async {
      await pump(tester);

      bidStates.add(BidRejected(_bid('REJECTED')));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Demande refusée.'), findsOneWidget);
      expect(decidedCalls, 1, reason: 'le chat devient lecture seule');
      expect(find.byType(DonyButton), findsNothing);
      expect(router.routerDelegate.currentConfiguration.uri.path, '/chat');
    });

    testWidgets('solde insuffisant : la fiche de la demande prend le relais', (
      tester,
    ) async {
      await pump(tester);

      accStates.add(
        acs.BidWalletInsufficient(
          availableBalance: 1,
          requiredCommission: 5,
          hasCard: true,
          bidId: 'bid-001',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('detail bid-001'), findsOneWidget);
    });

    testWidgets('échec d\'acceptation : message d\'erreur, barre conservée', (
      tester,
    ) async {
      await pump(tester);

      accStates.add(
        acs.BidFailed(
          serverMessage: 'Trajet complet',
          reason: acs.BidFailureReason.refused,
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Trajet complet'), findsOneWidget);
      expect(decidedCalls, 0);
      expect(find.widgetWithText(DonyButton, 'Accepter'), findsOneWidget);
    });

    testWidgets('conflit (demande déjà expirée ou annulée) : erreur puis '
        'colis relu', (tester) async {
      await pump(tester);
      clearInteractions(bidBloc);

      bidStates.add(BidError(const ConflictException('Statut invalide')));
      await tester.pump(const Duration(milliseconds: 300));

      verify(() => bidBloc.add(any(that: isA<BidDetailRequested>()))).called(1);
    });

    testWidgets('autre erreur : aucune relecture en boucle', (tester) async {
      await pump(tester);
      clearInteractions(bidBloc);

      bidStates.add(BidError(const NetworkException('réseau')));
      await tester.pump(const Duration(milliseconds: 300));

      verifyNever(() => bidBloc.add(any(that: isA<BidDetailRequested>())));
    });

    testWidgets('anglais : boutons Decline et Accept, pas de débordement à '
        '360 dp', (tester) async {
      enableEnglish();
      await pump(tester, locale: const Locale('en'));

      expect(find.widgetWithText(DonyButton, 'Decline'), findsOneWidget);
      expect(find.widgetWithText(DonyButton, 'Accept'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
