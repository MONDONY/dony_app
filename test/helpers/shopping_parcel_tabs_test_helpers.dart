// Fiche du colis d'un achat en ligne, avec ses deux onglets : blocs simulés de
// la fiche et de sa conversation, et montage de `BidDetailScreen`.
import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/services/block_events_service.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_event.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/auth/data/models/user_model.dart';
import 'package:dony/features/cancellation/bloc/cancellation_bloc.dart';
import 'package:dony/features/cancellation/bloc/cancellation_event.dart';
import 'package:dony/features/cancellation/bloc/cancellation_state.dart';
import 'package:dony/features/cancellation/bloc/delivery_noshow_procedure/delivery_noshow_procedure_cubit.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_state.dart';
import 'package:dony/features/matching/bloc/bid_state.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/bid_negotiation.dart';
import 'package:dony/features/matching/presentation/screens/bid_detail_screen.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_bloc.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_event.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_state.dart';
import 'package:dony/features/messaging/data/models/conversation_model.dart';
import 'package:dony/features/payments/data/repositories/payment_repository.dart';
import 'package:dony/features/ratings/bloc/rating_bloc.dart';
import 'package:dony/features/ratings/bloc/rating_event.dart';
import 'package:dony/features/ratings/bloc/rating_state.dart';
import 'package:dony/features/shopping/bloc/shopping_parcel_tab_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_parcel_unread_cubit.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_tabs.dart';
import 'package:dony/features/tracking/bloc/tracking_bloc.dart';
import 'package:dony/features/tracking/bloc/tracking_event.dart';
import 'package:dony/features/tracking/bloc/tracking_state.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import 'shopping_deal_test_helpers.dart';
import 'shopping_request_test_helpers.dart';

class _MockCancellation extends MockBloc<CancellationEvent, CancellationState>
    implements CancellationBloc {}

class _MockTracking extends MockBloc<TrackingEvent, TrackingState>
    implements TrackingBloc {}

class _MockRating extends MockBloc<RatingEvent, RatingState>
    implements RatingBloc {}

class _MockProcedure extends MockCubit<DeliveryNoShowProcedureState>
    implements DeliveryNoShowProcedureCubit {}

class _MockAuth extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class _MockPayments extends Mock implements PaymentRepository {}

class _MockUnread extends MockCubit<int> implements ShoppingParcelUnreadCubit {}

/// Demande acceptée à 40 € après une contre-offre, vue par le client
/// ([role] `SENDER`) ou par le voyageur.
BidNegotiation parcelRequest({String role = 'SENDER', String? status}) =>
    requestThread(
      status: status ?? 'ACCEPTED',
      role: role,
      gross: 40,
      net: 36,
      messages: [requestProposal, requestCounter('t-1', 40), requestAccept],
    );

class ShoppingParcelFakes {
  final deal = ShoppingDealFakes();

  /// Celui de la fiche : il ouvre l'écran d'une conversation.
  final screenOpening = MockConversationOpenBloc();
  final blocks = BlockEventsService();

  /// Lectures de la conversation par l'onglet.
  final openings = StreamController<ConversationOpenState>.broadcast();
  final bidStates = StreamController<BidState>.broadcast();
  final unread = StreamController<int>.broadcast();
  final watched = <String>[];
  final screenOpened = <ConversationOpenEvent>[];

  static void registerFallbacks() {
    ShoppingDealFakes.registerFallbacks();
    registerFallbackValue(BidDetailRequested('x'));
  }

  void register({
    ConversationOpenState? conversation,
    BidNegotiationState? request,
    int unreadCount = 0,
  }) {
    deal.register();
    whenListen(
      deal.opening,
      openings.stream,
      initialState:
          conversation ??
          ConversationOpenSuccess(
            dealConversation(call: true, voice: true, status: 'ACCEPTED'),
          ),
    );
    whenListen(
      deal.negotiation,
      const Stream<BidNegotiationState>.empty(),
      initialState: request ?? BidNegotiationLoaded(parcelRequest()),
    );
    whenListen(deal.bids, bidStates.stream, initialState: BidInitial());
    whenListen(
      screenOpening,
      const Stream<ConversationOpenState>.empty(),
      initialState: const ConversationOpenInitial(),
    );
    when(() => screenOpening.add(any())).thenAnswer(
      (i) => screenOpened.add(
        i.positionalArguments.first as ConversationOpenEvent,
      ),
    );
    final cancellation = _MockCancellation();
    whenListen(
      cancellation,
      const Stream<CancellationState>.empty(),
      initialState: CancellationInitial(),
    );
    final tracking = _MockTracking();
    whenListen(
      tracking,
      const Stream<TrackingState>.empty(),
      initialState: TrackingInitial(),
    );
    final rating = _MockRating();
    whenListen(
      rating,
      const Stream<RatingState>.empty(),
      initialState: const RatingInitial(),
    );
    final procedure = _MockProcedure();
    whenListen(
      procedure,
      const Stream<DeliveryNoShowProcedureState>.empty(),
      initialState: const DeliveryNoShowProcedureUnavailable(),
    );
    when(() => procedure.load(any())).thenAnswer((_) async {});
    final payments = _MockPayments();
    when(() => payments.getPaymentForBid(any())).thenAnswer((_) async => null);

    // La fiche crée le sien en premier ; la discussion a l'autre.
    getIt.unregister<ConversationOpenBloc>();
    var screenServed = false;
    getIt
      ..registerFactory<ConversationOpenBloc>(() {
        if (screenServed) return deal.opening;
        screenServed = true;
        return screenOpening;
      })
      ..registerFactory<CancellationBloc>(() => cancellation)
      ..registerFactory<TrackingBloc>(() => tracking)
      ..registerFactory<RatingBloc>(() => rating)
      ..registerFactory<DeliveryNoShowProcedureCubit>(() => procedure)
      ..registerLazySingleton<PaymentRepository>(() => payments)
      ..registerSingleton<BlockEventsService>(blocks)
      ..registerFactoryParam<ShoppingParcelTabCubit, ShoppingParcelTab, void>(
        (initial, _) =>
            ShoppingParcelTabCubit(getIt<AnalyticsService>(), initial: initial),
      )
      ..registerFactory<ShoppingParcelUnreadCubit>(() {
        final cubit = _MockUnread();
        whenListen(cubit, unread.stream, initialState: unreadCount);
        when(
          () => cubit.watch(any()),
        ).thenAnswer((i) => watched.add(i.positionalArguments.first as String));
        return cubit;
      });
  }

  Future<void> dispose() async {
    await openings.close();
    await bidStates.close();
    await unread.close();
    await getIt.reset();
  }
}

/// Monte la fiche de [bid] par la route `/bids/:bidId`, posée sur une liste.
Future<GoRouter> pumpShoppingParcel(
  WidgetTester tester,
  ShoppingParcelFakes fakes, {
  required BidModel bid,
  bool traveler = false,
  ShoppingParcelTab initialTab = ShoppingParcelTab.parcel,
  Locale locale = AppL10n.fr,
  Size size = const Size(390, 844),
  double textScale = 1,
  bool dark = false,
  List<String>? pushed,
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = size * 3;
  addTearDown(tester.view.reset);
  final auth = _MockAuth();
  whenListen(
    auth,
    const Stream<AuthState>.empty(),
    initialState: AuthAuthenticated(
      UserModel(
        id: traveler ? 'traveler-1' : 'sender-1',
        roles: const ['SENDER', 'TRAVELER'],
        kycStatus: 'VERIFIED',
        status: 'ACTIVE',
      ),
    ),
  );
  when(() => auth.isClosed).thenReturn(false);
  GoRoute screen(String path) => GoRoute(
    path: path,
    builder: (_, state) {
      if (pushed?.lastOrNull != state.uri.path) pushed?.add(state.uri.path);
      return Scaffold(body: Text('écran $path'));
    },
  );
  final router = GoRouter(
    initialLocation: '/bids/${bid.id}',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: Text('liste')),
        routes: [
          GoRoute(
            path: 'bids/:bidId',
            builder: (_, _) =>
                BidDetailScreen(bid: bid, initialTab: initialTab),
          ),
        ],
      ),
      screen('/home'),
      screen('/messages'),
      screen('/conversations/:id'),
      screen('/profile/public'),
      screen('/calls/pending'),
      screen('/settings/report-incident'),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    BlocProvider<AuthBloc>.value(
      value: auth,
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        theme: dark ? AppTheme.dark() : AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
      ),
    ),
  );
  await settleParcel(tester);
  return router;
}

/// Laisse finir les entrées animées, sans attendre les relevés périodiques.
Future<void> settleParcel(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 400));
  }
}

/// Démonte l'écran avant la fin du test : le relevé du colis s'arrête.
Future<void> closeParcel(WidgetTester tester) =>
    tester.pumpWidget(const SizedBox());

/// Conversation du colis d'essai, avec ses droits après le paiement.
ConversationModel parcelConversation({
  bool call = true,
  bool fromTraveler = false,
}) => dealConversation(
  call: call,
  voice: true,
  status: 'ACCEPTED',
  fromTraveler: fromTraveler,
);
