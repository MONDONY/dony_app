import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/analytics_service.dart';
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
import 'package:dony/features/matching/bloc/contact_reveal/contact_reveal_bloc.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/matching/presentation/screens/bid_detail_screen.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_bloc.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_event.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_state.dart';
import 'package:dony/features/payments/data/repositories/payment_repository.dart';
import 'package:dony/features/ratings/bloc/rating_bloc.dart';
import 'package:dony/features/ratings/bloc/rating_event.dart';
import 'package:dony/features/ratings/bloc/rating_state.dart';
import 'package:dony/features/shopping/bloc/shopping_parcel_tab_cubit.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_tabs.dart';
import 'package:dony/features/shopping/presentation/shopping_sender_footer.dart';
import 'package:dony/features/tracking/bloc/tracking_bloc.dart';
import 'package:dony/features/tracking/bloc/tracking_event.dart';
import 'package:dony/features/tracking/bloc/tracking_state.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/shopping_fiche_test_helpers.dart';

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

class _MockBidAcceptanceBloc
    extends MockBloc<BidAcceptanceEvent, acs.BidAcceptanceState>
    implements BidAcceptanceBloc {}

class _MockPaymentRepository extends Mock implements PaymentRepository {}

class _MockBidRepository extends Mock implements BidRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

/// Mise en avant du bouton « Commander chez [marchand] », visible tant que
/// l'anneau est posé (une ombre pleine autour du bouton).
final _highlight = find.byWidgetPredicate(
  (w) =>
      w is DecoratedBox &&
      w.key == const Key('shopping-footer-ring') &&
      ((w.decoration as BoxDecoration).boxShadow?.isNotEmpty ?? false),
);

/// Achat en ligne accepté, sans commande, payé en mobile money (aucune
/// lecture de paiement carte ne retient le pied).
BidModel _accepted({String id = 'bid-shop-1'}) =>
    shoppingTestBid(id: id, paymentMethod: BidPaymentMethod.mobileMoney);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr');
    registerFallbackValue(BidDetailRequested('fallback'));
  });

  group('pied du colis : mise en avant une seule fois', () {
    Future<void> pumpFooter(
      WidgetTester tester,
      BidModel bid,
      ShoppingOrderFocus? focus, {
      Key? key,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          locale: AppL10n.fr,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            bottomNavigationBar: ShoppingSenderFooter(
              key: key,
              bid: bid,
              focus: focus,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
    }

    testWidgets('« Commander chez Zara » est mis en avant, puis l’anneau '
        's’efface', (tester) async {
      final focus = ShoppingOrderFocus(pending: true);
      await pumpFooter(tester, _accepted(), focus);

      expect(_highlight, findsOneWidget);
      expect(
        find.descendant(
          of: _highlight,
          matching: find.text('Commander chez Zara'),
        ),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 4));
      expect(_highlight, findsNothing);
    });

    testWidgets('relevé ou pied reconstruit : jamais rejouée', (tester) async {
      final focus = ShoppingOrderFocus(pending: true);
      await pumpFooter(tester, _accepted(), focus);
      await tester.pump(const Duration(seconds: 4));

      // Même pied, colis relu.
      await pumpFooter(tester, _accepted(), focus);
      expect(_highlight, findsNothing);
      // Pied recréé (il a disparu puis reparu).
      await pumpFooter(tester, _accepted(), focus, key: const Key('autre'));
      expect(_highlight, findsNothing);
    });

    testWidgets('sans le paramètre : aucune mise en avant', (tester) async {
      await pumpFooter(tester, _accepted(), ShoppingOrderFocus(pending: false));
      expect(_highlight, findsNothing);
      await pumpFooter(tester, _accepted(), null);
      expect(_highlight, findsNothing);
    });

    testWidgets('sans site à ouvrir : « C’est commandé » mis en avant', (
      tester,
    ) async {
      await pumpFooter(
        tester,
        shoppingTestBid(
          paymentMethod: BidPaymentMethod.mobileMoney,
          shopping: shoppingTestView(
            merchantCode: null,
            merchantName: 'Decathlon',
          ),
        ),
        ShoppingOrderFocus(pending: true),
      );
      expect(
        find.descendant(of: _highlight, matching: find.text("C'est commandé")),
        findsOneWidget,
      );
    });

    test('premier colis chargé sans bouton à mettre en avant : abandonnée', () {
      final focus = ShoppingOrderFocus(pending: true)
        ..settle(
          shoppingTestBid(
            shopping: shoppingTestView(orders: [shoppingTestOrder()]),
          ),
        )
        // Les colis suivants ne la rallument pas.
        ..settle(_accepted());
      expect(focus.take(), isFalse);

      final kept = ShoppingOrderFocus(pending: true)..settle(_accepted());
      expect(kept.take(), isTrue);
      expect(kept.take(), isFalse);
    });
  });

  group('fiche ouverte par la notification d’acceptation', () {
    late _MockBidBloc bidBloc;
    late StreamController<BidState> bidStates;

    setUp(() async {
      await getIt.reset();
      bidBloc = _MockBidBloc();
      bidStates = StreamController<BidState>.broadcast();
      when(() => bidBloc.state).thenReturn(BidInitial());
      when(() => bidBloc.stream).thenAnswer((_) => bidStates.stream);

      final cancellation = _MockCancellationBloc();
      whenListen(
        cancellation,
        const Stream<CancellationState>.empty(),
        initialState: CancellationInitial(),
      );
      final tracking = _MockTrackingBloc();
      whenListen(
        tracking,
        const Stream<TrackingState>.empty(),
        initialState: TrackingInitial(),
      );
      final conversation = _MockConversationOpenBloc();
      whenListen(
        conversation,
        const Stream<ConversationOpenState>.empty(),
        initialState: const ConversationOpenInitial(),
      );
      final rating = _MockRatingBloc();
      whenListen(
        rating,
        const Stream<RatingState>.empty(),
        initialState: const RatingInitial(),
      );
      final acceptance = _MockBidAcceptanceBloc();
      whenListen(
        acceptance,
        const Stream<acs.BidAcceptanceState>.empty(),
        initialState: acs.BidAcceptanceInitial(),
      );
      final payments = _MockPaymentRepository();
      when(
        () => payments.getPaymentForBid(any()),
      ).thenAnswer((_) async => null);

      getIt
        ..registerFactory<BidBloc>(() => bidBloc)
        ..registerFactory<BidAcceptanceBloc>(() => acceptance)
        ..registerFactory<CancellationBloc>(() => cancellation)
        ..registerFactory<TrackingBloc>(() => tracking)
        ..registerFactory<ConversationOpenBloc>(() => conversation)
        ..registerFactory<RatingBloc>(() => rating)
        ..registerFactoryParam<ShoppingParcelTabCubit, ShoppingParcelTab, void>(
          (initial, _) =>
              ShoppingParcelTabCubit(_MockAnalytics(), initial: initial),
        )
        ..registerFactory<ContactRevealBloc>(
          () => ContactRevealBloc(_MockBidRepository()),
        )
        ..registerLazySingleton<PaymentRepository>(() => payments);
    });

    tearDown(() async {
      await bidStates.close();
      await getIt.reset();
    });

    Future<void> pumpScreen(
      WidgetTester tester, {
      required bool focusShoppingOrder,
    }) async {
      tester.view.physicalSize = const Size(1200, 2600) * 1.0;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final auth = _MockAuthBloc();
      when(() => auth.state).thenReturn(
        const AuthAuthenticated(
          UserModel(
            id: 'sender-1',
            roles: ['SENDER'],
            kycStatus: 'VERIFIED',
            status: 'ACTIVE',
          ),
        ),
      );
      when(() => auth.stream).thenAnswer((_) => const Stream.empty());
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => BlocProvider<AuthBloc>.value(
              value: auth,
              child: BidDetailScreen(
                bid: BidModel.skeleton('bid-shop-1'),
                focusShoppingOrder: focusShoppingOrder,
              ),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(
          theme: AppTheme.light(),
          locale: AppL10n.fr,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      );
      await tester.pump();
    }

    Future<void> load(WidgetTester tester, BidModel bid) async {
      bidStates.add(BidDetailLoaded(bid));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    testWidgets('le bouton principal est mis en avant, une seule fois', (
      tester,
    ) async {
      await pumpScreen(tester, focusShoppingOrder: true);
      await load(tester, _accepted());

      expect(find.text('Commander chez Zara'), findsOneWidget);
      expect(_highlight, findsOneWidget);

      await tester.pump(const Duration(seconds: 4));
      expect(_highlight, findsNothing);

      // Relevé du colis (rebuild) : la mise en avant ne revient pas.
      await load(tester, _accepted());
      expect(find.text('Commander chez Zara'), findsOneWidget);
      expect(_highlight, findsNothing);

      // L'écran se démonte avant la fin du test (relevé périodique).
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('sans le paramètre : pas de mise en avant', (tester) async {
      await pumpScreen(tester, focusShoppingOrder: false);
      await load(tester, _accepted());
      expect(find.text('Commander chez Zara'), findsOneWidget);
      expect(_highlight, findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('commande déjà enregistrée : rien, même si elle est retirée '
        'ensuite', (tester) async {
      await pumpScreen(tester, focusShoppingOrder: true);
      await load(
        tester,
        shoppingTestBid(
          paymentMethod: BidPaymentMethod.mobileMoney,
          shopping: shoppingTestView(orders: [shoppingTestOrder()]),
        ),
      );
      expect(_highlight, findsNothing);

      await load(tester, _accepted());
      expect(find.text('Commander chez Zara'), findsOneWidget);
      expect(_highlight, findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });
}
