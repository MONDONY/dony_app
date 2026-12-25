// Fiche d'un achat en ligne sur un seul écran (`ShoppingParcelBody`) : colis
// des maquettes D1 et D3, et l'écran qui la porte (BLoCs, langue, taille,
// thème, taille de texte, pied).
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
import 'package:dony/features/matching/data/models/address_data.dart';
import 'package:dony/features/matching/data/models/bid_amendment.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/bid_supplement.dart';
import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/matching/presentation/screens/bid_detail_screen.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/sender_sticky_bar.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_bloc.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_event.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_state.dart';
import 'package:dony/features/payments/data/models/payment_model.dart';
import 'package:dony/features/payments/data/models/payment_status.dart';
import 'package:dony/features/payments/data/repositories/payment_repository.dart';
import 'package:dony/features/ratings/bloc/rating_bloc.dart';
import 'package:dony/features/ratings/bloc/rating_event.dart';
import 'package:dony/features/ratings/bloc/rating_state.dart';
import 'package:dony/features/shopping/bloc/shopping_next_trip_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_order_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_parcel_tab_cubit.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_tabs.dart';
import 'package:dony/features/shopping/presentation/parcel/shopping_parcel_body.dart';
import 'package:dony/features/tracking/bloc/tracking_bloc.dart';
import 'package:dony/features/tracking/bloc/tracking_event.dart';
import 'package:dony/features/tracking/bloc/tracking_state.dart';
import 'package:dony/features/tracking/data/models/traveler_tracking_model.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import 'shopping_fiche_test_helpers.dart';

class MockParcelBidBloc extends MockBloc<BidEvent, BidState>
    implements BidBloc {}

class _MockTrackingBloc extends MockBloc<TrackingEvent, TrackingState>
    implements TrackingBloc {}

class _MockCancellationBloc
    extends MockBloc<CancellationEvent, CancellationState>
    implements CancellationBloc {}

class _MockConversationOpenBloc
    extends MockBloc<ConversationOpenEvent, ConversationOpenState>
    implements ConversationOpenBloc {}

class _MockRatingBloc extends MockBloc<RatingEvent, RatingState>
    implements RatingBloc {}

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

class _MockAcceptanceBloc
    extends MockBloc<BidAcceptanceEvent, acs.BidAcceptanceState>
    implements BidAcceptanceBloc {}

class _MockPaymentRepository extends Mock implements PaymentRepository {}

class MockParcelBidRepository extends Mock implements BidRepository {}

class MockParcelShoppingRepository extends Mock implements ShoppingRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

/// Une mesure envoyée : son nom et ses propriétés.
typedef LoggedEvent = (String, Map<String, Object>?);

/// Adresse des maquettes, avec le numéro donné pour le livreur.
const parcelAddress = ShoppingReceptionAddress(
  street: '12 rue des Lilas',
  extra: 'Bâtiment B',
  postalCode: '75012',
  city: 'Paris',
  country: 'FR',
  recipientName: 'Moussa Diop',
  phone: '+33 6 00 00 00 57',
);

/// La même, sans numéro ni complément.
const parcelAddressBare = ShoppingReceptionAddress(
  street: '12 rue des Lilas',
  postalCode: '75012',
  city: 'Paris',
  country: 'FR',
  recipientName: 'Moussa Diop',
);

final parcelItems = [
  shoppingTestItem(name: 'Robe longue plissée', priceAmount: 45.95),
  shoppingTestItem(
    id: 'item-2',
    position: 1,
    name: 'Baskets en toile',
    priceAmount: 29.95,
  ),
];

/// Commande des maquettes : sans numéro, passée le 24 décembre.
ShoppingOrder parcelOrder({
  String id = 'order-1',
  String number = '',
  double amount = 75.9,
  String? trackingUrl,
}) => shoppingTestOrder(
  id: id,
  orderNumber: number,
  amount: amount,
  trackingUrl: trackingUrl,
  orderedAt: DateTime(2037, 12, 24, 18),
);

/// Bloc `shopping` des maquettes. Loin dans l'avenir, mêmes jours de semaine
/// qu'en 2026 : un départ proche changerait le titre.
ShoppingView parcelView({
  ShoppingState state = ShoppingState.consented,
  List<ShoppingOrder> orders = const [],
  ShoppingReceptionAddress? address = parcelAddress,
  String merchantName = 'Zara',
  String? merchantCode = 'zara',
  List<ShoppingItem>? items,
  ShoppingReception? reception,
  ShoppingNextTrip? nextTrip,
  DateTime? orderBefore,
  DateTime? expectedDeliveryDate,
}) => shoppingTestView(
  state: state,
  orders: orders,
  receptionAddress: address,
  merchantName: merchantName,
  merchantCode: merchantCode,
  items: items ?? parcelItems,
  reception: reception,
  nextTrip: nextTrip,
  orderBefore: orderBefore ?? DateTime(2037, 12, 27),
  expectedDeliveryDate: expectedDeliveryDate ?? DateTime(2037, 12, 31),
);

/// Colis des maquettes, « à commander » par défaut (D1).
BidModel parcelBid({
  String status = 'ACCEPTED',
  ShoppingView? shopping,
  bool withShopping = true,
  String parcelKind = 'SHOPPING',
  String? travelerName = 'Moussa Diop',
  String? recipientName = 'Fatou Sow',
  String? recipientPhone = '+2250700000000',
  String? recipientAppStatus,
  bool recipientDesignatedByUsername = false,
  bool recipientIsSender = false,
  BidPaymentMethod paymentMethod = BidPaymentMethod.stripe,
  double? totalSenderAmount = 40,
  String? trackingToken,
  String? confirmationCode,
  bool pickupCodeRenewalNeeded = false,
  bool travelerPhoneAvailable = true,
  DateTime? departureDate,
  DateTime? arrivalDate,
  bool withArrival = true,
  double? parcelValue = 75.9,
  bool senderHasRated = false,
  String? arrivalInstructions,
  BidSupplement? supplement,
  List<BidAmendment> amendments = const [],
  TravelerTrackingModel? travelerTracking,
  AddressData? deliveryAddress,
}) => BidModel(
  id: 'bid-shop-1',
  announcementId: 'ann-1',
  senderId: 'sender-1',
  senderName: 'Awa Diop',
  travelerId: 'traveler-1',
  travelerName: travelerName,
  travelerPhoneAvailable: travelerPhoneAvailable,
  recipientName: recipientName,
  recipientPhone: recipientPhone,
  recipientAppStatus: recipientAppStatus,
  recipientDesignatedByUsername: recipientDesignatedByUsername,
  recipientIsSender: recipientIsSender,
  status: status,
  paymentMethod: paymentMethod,
  totalSenderAmountEur: totalSenderAmount,
  weightKg: 1.5,
  departureCity: 'Paris',
  arrivalCity: 'Abidjan',
  departureDate: departureDate ?? DateTime(2038, 1, 5),
  arrivalDate: withArrival ? arrivalDate ?? DateTime(2038, 1, 6) : null,
  trackingNumber: 'DON-K4P8TR2M',
  trackingToken: trackingToken,
  confirmationCode: confirmationCode,
  pickupCodeRenewalNeeded: pickupCodeRenewalNeeded,
  parcelValue: parcelValue,
  parcelValueCurrency: 'EUR',
  senderHasRated: senderHasRated,
  arrivalInstructions: arrivalInstructions,
  supplement: supplement,
  amendments: amendments,
  travelerTracking: travelerTracking,
  deliveryAddress: deliveryAddress,
  parcelKind: parcelKind,
  shopping: withShopping ? shopping ?? parcelView() : null,
  createdAt: DateTime(2026, 12),
  updatedAt: DateTime(2026, 12),
);

/// Colis commandé des maquettes (D3).
BidModel orderedParcelBid({List<ShoppingOrder>? orders}) =>
    parcelBid(shopping: parcelView(orders: orders ?? [parcelOrder()]));

PaymentModel parcelPayment([PaymentStatus status = PaymentStatus.escrow]) =>
    PaymentModel(
      id: 'pay-1',
      bidId: 'bid-shop-1',
      amount: 40,
      commissionAmount: 5,
      status: status,
    );

/// Enregistre dans [getIt] ce que lisent la fiche et ses feuilles, et rend la
/// liste, complétée au fil du test, des mesures envoyées.
Future<List<LoggedEvent>> registerParcelServices({
  BidRepository? bids,
  ShoppingRepository? shopping,
}) async {
  await getIt.reset();
  final events = <LoggedEvent>[];
  final analytics = _MockAnalytics();
  when(
    () => analytics.logEvent(any(), properties: any(named: 'properties')),
  ).thenAnswer((call) async {
    events.add((
      call.positionalArguments.first as String,
      call.namedArguments[#properties] as Map<String, Object>?,
    ));
  });
  final repository = shopping ?? MockParcelShoppingRepository();
  getIt
    ..registerSingleton<AnalyticsService>(analytics)
    ..registerFactory<ContactRevealBloc>(
      () => ContactRevealBloc(bids ?? MockParcelBidRepository()),
    )
    ..registerFactory<ShoppingOrderCubit>(() => ShoppingOrderCubit(repository))
    ..registerFactory<ShoppingNextTripCubit>(
      () => ShoppingNextTripCubit(repository, analytics),
    );
  return events;
}

/// `BidBloc` de l'écran, qui garde les événements reçus et rejoue [states].
MockParcelBidBloc parcelBidBloc([Stream<BidState>? states]) {
  final bloc = MockParcelBidBloc();
  whenListen(
    bloc,
    states ?? const Stream<BidState>.empty(),
    initialState: BidInitial(),
  );
  return bloc;
}

/// Monte la fiche dans un écran de [size], barres du système comprises.
/// [tabs] : hauteur réservée sous la barre du haut pour les deux onglets.
Future<void> pumpParcelBody(
  WidgetTester tester,
  BidModel bid, {
  Locale locale = AppL10n.fr,
  Size size = const Size(390, 1600),
  bool dark = false,
  double textScale = 1,
  bool footer = false,
  double tabs = 0,
  EdgeInsets insets = EdgeInsets.zero,
  bool focusSupplement = false,
  bool focusAmendment = false,
  PaymentModel? payment,
  bool paymentLoaded = true,
  BidBloc? bidBloc,
}) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  tester.view.padding = FakeViewPadding(
    top: insets.top * 3,
    bottom: insets.bottom * 3,
  );
  tester.view.viewPadding = tester.view.padding;
  addTearDown(tester.view.reset);
  final tracking = _MockTrackingBloc();
  whenListen(
    tracking,
    const Stream<TrackingState>.empty(),
    initialState: TrackingInitial(),
  );
  final cancellation = _MockCancellationBloc();
  whenListen(
    cancellation,
    const Stream<CancellationState>.empty(),
    initialState: CancellationInitial(),
  );
  final conversation = _MockConversationOpenBloc();
  whenListen(
    conversation,
    const Stream<ConversationOpenState>.empty(),
    initialState: const ConversationOpenInitial(),
  );
  final paid = payment ?? parcelPayment();
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: dark ? AppTheme.dark() : AppTheme.light(),
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: MultiBlocProvider(
        providers: [
          BlocProvider<TrackingBloc>.value(value: tracking),
          BlocProvider<BidBloc>.value(value: bidBloc ?? parcelBidBloc()),
          BlocProvider<CancellationBloc>.value(value: cancellation),
          BlocProvider<ConversationOpenBloc>.value(value: conversation),
        ],
        child: Scaffold(
          appBar: DonyAppBar(
            title: 'Colis Zara',
            bottom: tabs == 0
                ? null
                : PreferredSize(
                    preferredSize: Size.fromHeight(tabs),
                    child: SizedBox(height: tabs),
                  ),
          ),
          body: ShoppingParcelBody(
            bid: bid,
            focusSupplement: focusSupplement,
            focusAmendment: focusAmendment,
            existingPayment: paid,
            paymentLoaded: paymentLoaded,
          ),
          bottomNavigationBar: footer
              ? SenderStickyBar(
                  bid: bid,
                  isLoading: false,
                  existingPayment: paid,
                  paymentLoaded: true,
                )
              : null,
        ),
      ),
    ),
  );
  for (var i = 0; i < 3; i++) {
    await tester.pump(const Duration(milliseconds: 400));
  }
}

/// Monte l'écran entier du colis [bid], lu par son expéditeur (ou par le
/// voyageur), puis le charge. À appeler après [registerParcelServices] ; à
/// démonter à la fin du test (relevé périodique).
Future<void> pumpParcelScreen(
  WidgetTester tester,
  BidModel bid, {
  bool asTraveler = false,
  PaymentModel? payment,
}) async {
  tester.view.physicalSize = const Size(390, 1600) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final states = StreamController<BidState>.broadcast();
  addTearDown(states.close);
  final bids = parcelBidBloc(states.stream);
  final tracking = _MockTrackingBloc();
  when(() => tracking.state).thenReturn(TrackingInitial());
  final cancellation = _MockCancellationBloc();
  when(() => cancellation.state).thenReturn(CancellationInitial());
  final conversation = _MockConversationOpenBloc();
  when(() => conversation.state).thenReturn(const ConversationOpenInitial());
  final rating = _MockRatingBloc();
  when(() => rating.state).thenReturn(const RatingInitial());
  final acceptance = _MockAcceptanceBloc();
  when(() => acceptance.state).thenReturn(acs.BidAcceptanceInitial());
  final payments = _MockPaymentRepository();
  when(
    () => payments.getPaymentForBid(any()),
  ).thenAnswer((_) async => payment ?? parcelPayment());
  getIt
    ..registerFactory<BidBloc>(() => bids)
    ..registerFactory<BidAcceptanceBloc>(() => acceptance)
    ..registerFactory<CancellationBloc>(() => cancellation)
    ..registerFactory<TrackingBloc>(() => tracking)
    ..registerFactory<ConversationOpenBloc>(() => conversation)
    ..registerFactory<RatingBloc>(() => rating)
    ..registerFactoryParam<ShoppingParcelTabCubit, ShoppingParcelTab, void>(
      (initial, _) =>
          ShoppingParcelTabCubit(getIt<AnalyticsService>(), initial: initial),
    )
    ..registerLazySingleton<PaymentRepository>(() => payments);
  final auth = _MockAuthBloc();
  when(() => auth.state).thenReturn(
    AuthAuthenticated(
      UserModel(
        id: asTraveler ? 'traveler-1' : 'sender-1',
        roles: const ['SENDER', 'TRAVELER'],
        kycStatus: 'VERIFIED',
        status: 'ACTIVE',
      ),
    ),
  );
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => BlocProvider<AuthBloc>.value(
          value: auth,
          child: BidDetailScreen(bid: BidModel.skeleton(bid.id)),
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
  states.add(BidDetailLoaded(bid));
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 400));
  }
}

/// Ligne de la fiche, par son nom technique.
Finder parcelLine(String name) => find.byKey(Key('shopping-parcel-$name'));

/// [text] à l'intérieur de la ligne [name].
Finder inParcelLine(String name, String text) =>
    find.descendant(of: parcelLine(name), matching: findPlainText(text));

/// Texte [text], ses espaces insécables (montants, dates) lus comme des
/// espaces.
Finder findPlainText(String text) => find.byWidgetPredicate(
  (widget) =>
      widget is Text &&
      widget.data?.replaceAll(RegExp('[\\u00a0\\u202f]'), ' ') == text,
  description: '« $text »',
);
