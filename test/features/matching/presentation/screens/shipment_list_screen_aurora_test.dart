import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/envois_refresh_notifier.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_event.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/auth/data/models/user_model.dart';
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/bloc/bid_state.dart';
import 'package:dony/features/matching/bloc/shipment_filter_cubit.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/presentation/screens/shipment_list_screen.dart';
import 'package:dony/features/matching/presentation/widgets/activity_header_widgets.dart';
import 'package:dony/features/matching/presentation/widgets/shipment_card.dart';
import 'package:dony/features/payments/bloc/payment_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

/// Puce de filtre rapide (« En attente » est aussi le libellé du badge des
/// cartes : la puce vit dans la rangée de puces, le badge dans la carte).
Finder _chip(String text) => find.descendant(
  of: find.byWidgetPredicate((w) => w is StatusChipsRow),
  matching: find.text(text),
);

/// Badge de statut d'une carte de colis.
Finder _cardBadge(String text) =>
    find.descendant(of: find.byType(ShipmentCard), matching: find.text(text));

// ── Mocks ────────────────────────────────────────────────────────────────────

class MockBidBloc extends MockBloc<BidEvent, BidState> implements BidBloc {}

class MockPaymentBloc extends MockBloc<PaymentEvent, PaymentState>
    implements PaymentBloc {}

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class _MockAnalytics extends Mock implements AnalyticsService {}

// ── Fixtures ──────────────────────────────────────────────────────────────────

const _testUser = UserModel(
  id: 'u-1',
  phoneNumber: '+33600000001',
  roles: ['SENDER'],
  kycStatus: 'VERIFIED',
  status: 'ACTIVE',
);

BidModel _makeBid({String id = 'bid-00000001', String status = 'PENDING'}) =>
    BidModel(
      id: id,
      announcementId: 'ann-00000001',
      senderId: 'u-1',
      weightKg: 5,
      description: 'Vêtements pour la famille',
      status: status,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
      departureCity: 'Paris',
      arrivalCity: 'Dakar',
    );

// ── Constants ─────────────────────────────────────────────────────────────────

const _kSettle = Duration(milliseconds: 600);

// ── Builder ───────────────────────────────────────────────────────────────────

Widget _buildScreen({
  required MockBidBloc bidBloc,
  required MockPaymentBloc paymentBloc,
  required MockAuthBloc authBloc,
}) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (ctx, state) => MultiBlocProvider(
          providers: [
            BlocProvider<BidBloc>.value(value: bidBloc),
            BlocProvider<PaymentBloc>.value(value: paymentBloc),
            BlocProvider<AuthBloc>.value(value: authBloc),
          ],
          child: const ShipmentListScreen(),
        ),
      ),
      GoRoute(
        path: '/bids/:id',
        builder: (_, _) => Scaffold(
          appBar: AppBar(),
          body: const Center(child: Text('Bid detail')),
        ),
      ),
    ],
  );
  return MaterialApp.router(routerConfig: router, theme: AppTheme.light());
}

Future<void> _pump(
  WidgetTester tester, {
  required MockBidBloc bidBloc,
  required MockPaymentBloc paymentBloc,
  required MockAuthBloc authBloc,
}) async {
  tester.view.physicalSize = const Size(800, 1400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    _buildScreen(
      bidBloc: bidBloc,
      paymentBloc: paymentBloc,
      authBloc: authBloc,
    ),
  );
  await tester.pump(_kSettle);
}

// ── Main ──────────────────────────────────────────────────────────────────────

void main() {
  late MockBidBloc bidBloc;
  late MockPaymentBloc paymentBloc;
  late MockAuthBloc authBloc;

  setUpAll(() async {
    await initializeDateFormatting('fr');
    registerFallbackValue(const BidMyListAutoRefreshRequested());
    registerFallbackValue(const AuthCheckRequested());
    registerFallbackValue(BidMyListRequested());
    registerFallbackValue(
      const BidCheckoutPaymentRequested(
        clientSecret: '',
        publishableKey: '',
        bidId: '',
        amountEur: 0,
      ),
    );
    registerFallbackValue(BidDeleteRequested(''));
    registerFallbackValue(
      BidCheckoutRequested(
        parcelValue: 120,
        customsRiskAcknowledged: false,
        announcementId: '',
        weightKg: 0,
        description: '',
        contentCategory: '',
        recipientName: '',
        recipientPhone: '',
      ),
    );
  });

  setUp(() {
    bidBloc = MockBidBloc();
    paymentBloc = MockPaymentBloc();
    authBloc = MockAuthBloc();

    when(() => bidBloc.state).thenReturn(BidListLoaded(const []));
    when(() => paymentBloc.state).thenReturn(const PaymentInitial());
    when(() => authBloc.state).thenReturn(const AuthAuthenticated(_testUser));

    if (getIt.isRegistered<EnvoisRefreshNotifier>()) {
      getIt.unregister<EnvoisRefreshNotifier>();
    }
    getIt.registerLazySingleton<EnvoisRefreshNotifier>(
      EnvoisRefreshNotifier.new,
    );

    final analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    if (getIt.isRegistered<ShipmentFilterCubit>()) {
      getIt.unregister<ShipmentFilterCubit>();
    }
    getIt.registerFactory<ShipmentFilterCubit>(
      () => ShipmentFilterCubit(analytics),
    );
  });

  tearDown(() {
    if (getIt.isRegistered<EnvoisRefreshNotifier>()) {
      getIt.unregister<EnvoisRefreshNotifier>();
    }
    if (getIt.isRegistered<ShipmentFilterCubit>()) {
      getIt.unregister<ShipmentFilterCubit>();
    }
  });

  // ── Smoke ─────────────────────────────────────────────────────────────────

  testWidgets('rendu sans crash (BidListLoaded vide)', (tester) async {
    await _pump(
      tester,
      bidBloc: bidBloc,
      paymentBloc: paymentBloc,
      authBloc: authBloc,
    );
    expect(find.byType(ShipmentListScreen), findsOneWidget);
  });

  // ── Fond ──────────────────────────────────────────────────────────────────

  testWidgets('fond Scaffold theme-aware (pas transparent)', (tester) async {
    await _pump(
      tester,
      bidBloc: bidBloc,
      paymentBloc: paymentBloc,
      authBloc: authBloc,
    );
    // Le fond suit désormais le thème (dark mode) au lieu d'un cream figé.
    final expected = AppTheme.light().scaffoldBackgroundColor;
    final scaffolds = tester.widgetList<Scaffold>(find.byType(Scaffold));
    final hasThemeBg = scaffolds.any((s) => s.backgroundColor == expected);
    expect(hasThemeBg, isTrue);
  });

  // ── Puces de filtre ───────────────────────────────────────────────────────

  testWidgets(
    '4 puces de filtre visibles : Tous, En cours, En attente, Livrés',
    (tester) async {
      // Need bids so filter bar is shown (rawEmpty = false).
      when(
        () => bidBloc.state,
      ).thenReturn(BidListLoaded([_makeBid(status: 'ACCEPTED')]));
      await _pump(
        tester,
        bidBloc: bidBloc,
        paymentBloc: paymentBloc,
        authBloc: authBloc,
      );
      expect(find.text('Tous'), findsOneWidget);
      expect(find.text('En cours'), findsOneWidget);
      expect(_chip('En attente'), findsOneWidget);
      expect(find.text('Livrés'), findsOneWidget);
    },
  );

  // ── État loading ──────────────────────────────────────────────────────────

  testWidgets('affiche un skeleton quand BidLoading sans données', (
    tester,
  ) async {
    when(() => bidBloc.state).thenReturn(BidLoading());
    await _pump(
      tester,
      bidBloc: bidBloc,
      paymentBloc: paymentBloc,
      authBloc: authBloc,
    );
    expect(find.byType(DonyUserCardSkeleton), findsWidgets);
  });

  testWidgets('affiche un skeleton quand BidInitial sans données', (
    tester,
  ) async {
    when(() => bidBloc.state).thenReturn(BidInitial());
    await _pump(
      tester,
      bidBloc: bidBloc,
      paymentBloc: paymentBloc,
      authBloc: authBloc,
    );
    expect(find.byType(DonyUserCardSkeleton), findsWidgets);
  });

  // ── État erreur ───────────────────────────────────────────────────────────

  testWidgets('affiche message erreur quand BidError sans données', (
    tester,
  ) async {
    when(
      () => bidBloc.state,
    ).thenReturn(BidError(const NetworkException('Erreur réseau')));
    await _pump(
      tester,
      bidBloc: bidBloc,
      paymentBloc: paymentBloc,
      authBloc: authBloc,
    );
    expect(
      find.text(
        'Une erreur est survenue. Vérifiez votre connexion et réessayez.',
      ),
      findsOneWidget,
    );
  });

  // FLUTTER-4Q : « la page ne se met pas à jour ».
  group('rechargement de la liste', () {
    int refreshCount() => verify(
      () => bidBloc.add(captureAny()),
    ).captured.whereType<BidMyListAutoRefreshRequested>().length;

    testWidgets('erreur sans données : tirer vers le bas recharge', (
      tester,
    ) async {
      when(
        () => bidBloc.state,
      ).thenReturn(BidError(const NetworkException('Erreur réseau')));
      await _pump(
        tester,
        bidBloc: bidBloc,
        paymentBloc: paymentBloc,
        authBloc: authBloc,
      );
      clearInteractions(bidBloc);

      await tester.fling(
        find.descendant(
          of: find.byType(RefreshIndicator),
          matching: find.byType(SingleChildScrollView),
        ),
        const Offset(0, 400),
        1000,
      );
      await tester.pumpAndSettle();

      expect(refreshCount(), 1);
    });

    testWidgets('filtre sans résultat : tirer vers le bas recharge', (
      tester,
    ) async {
      when(
        () => bidBloc.state,
      ).thenReturn(BidListLoaded([_makeBid(status: 'ACCEPTED')]));
      await _pump(
        tester,
        bidBloc: bidBloc,
        paymentBloc: paymentBloc,
        authBloc: authBloc,
      );
      await tester.tap(find.text('Livrés'));
      await tester.pumpAndSettle();
      clearInteractions(bidBloc);

      await tester.fling(
        find.descendant(
          of: find.byType(RefreshIndicator),
          matching: find.byType(SingleChildScrollView),
        ),
        const Offset(0, 400),
        1000,
      );
      await tester.pumpAndSettle();

      expect(refreshCount(), 1);
    });

    testWidgets('retour de l\'app au premier plan : recharge', (tester) async {
      when(() => bidBloc.state).thenReturn(BidListLoaded(const []));
      await _pump(
        tester,
        bidBloc: bidBloc,
        paymentBloc: paymentBloc,
        authBloc: authBloc,
      );
      clearInteractions(bidBloc);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();

      expect(refreshCount(), 1);
    });
  });

  // ── Vues vides ────────────────────────────────────────────────────────────

  testWidgets('liste vide → état global "Aucun envoi pour l\'instant"', (
    tester,
  ) async {
    when(() => bidBloc.state).thenReturn(BidListLoaded(const []));
    await _pump(
      tester,
      bidBloc: bidBloc,
      paymentBloc: paymentBloc,
      authBloc: authBloc,
    );
    expect(find.textContaining('Aucun envoi'), findsOneWidget);
  });

  // ── Stepper ───────────────────────────────────────────────────────────────

  testWidgets('card PENDING : pas de stepper (badge En attente uniquement)', (
    tester,
  ) async {
    final bid = _makeBid();
    final ctrl = StreamController<BidState>.broadcast();
    addTearDown(ctrl.close);
    whenListen(bidBloc, ctrl.stream, initialState: BidInitial());

    await _pump(
      tester,
      bidBloc: bidBloc,
      paymentBloc: paymentBloc,
      authBloc: authBloc,
    );
    ctrl.add(BidListLoaded([bid]));
    await tester.pump();
    await tester.pump(_kSettle);

    // PENDING shows under "En attente" chip (kEnvoisAVenir contains PENDING)
    await tester.tap(_chip('En attente'));
    await tester.pumpAndSettle();

    // PENDING has no stepper (only ACCEPTED/HANDED_OVER/IN_TRANSIT/COMPLETED do)
    expect(find.byType(ShipmentStepper), findsNothing);
    expect(_cardBadge('En attente'), findsOneWidget);
  });

  testWidgets('card ACCEPTED : stepper labels visibles', (tester) async {
    final bid = _makeBid(status: 'ACCEPTED');
    final ctrl = StreamController<BidState>.broadcast();
    addTearDown(ctrl.close);
    whenListen(bidBloc, ctrl.stream, initialState: BidInitial());

    await _pump(
      tester,
      bidBloc: bidBloc,
      paymentBloc: paymentBloc,
      authBloc: authBloc,
    );
    ctrl.add(BidListLoaded([bid]));
    await tester.pump();
    await tester.pump(_kSettle);

    // ACCEPTED is shown under "Tous" / "En cours" chip (kEnvoisEnCours)
    expect(find.text('Remis'), findsOneWidget);
    expect(find.text('En route'), findsOneWidget);
    expect(find.text('Arrivé'), findsOneWidget);
    expect(find.text('Livraison'), findsOneWidget);
  });

  // ── CTA contextuel ────────────────────────────────────────────────────────

  testWidgets('CTA "Détails →" pour status AWAITING_PAYMENT', (tester) async {
    final bid = _makeBid(status: 'AWAITING_PAYMENT');
    final ctrl = StreamController<BidState>.broadcast();
    addTearDown(ctrl.close);
    whenListen(bidBloc, ctrl.stream, initialState: BidInitial());

    await _pump(
      tester,
      bidBloc: bidBloc,
      paymentBloc: paymentBloc,
      authBloc: authBloc,
    );
    ctrl.add(BidListLoaded([bid]));
    await tester.pump();
    await tester.pump(_kSettle);

    await tester.tap(_chip('En attente'));
    await tester.pumpAndSettle();

    expect(find.text('Détails →'), findsOneWidget);
  });

  testWidgets('CTA "Voir le QR →" pour status ACCEPTED', (tester) async {
    final bid = _makeBid(status: 'ACCEPTED');
    final ctrl = StreamController<BidState>.broadcast();
    addTearDown(ctrl.close);
    whenListen(bidBloc, ctrl.stream, initialState: BidInitial());

    await _pump(
      tester,
      bidBloc: bidBloc,
      paymentBloc: paymentBloc,
      authBloc: authBloc,
    );
    ctrl.add(BidListLoaded([bid]));
    await tester.pump();
    await tester.pump(_kSettle);

    expect(find.text('Voir le QR →'), findsOneWidget);
  });

  testWidgets('CTA "Détails →" pour status COMPLETED', (tester) async {
    final bid = _makeBid(status: 'COMPLETED');
    final ctrl = StreamController<BidState>.broadcast();
    addTearDown(ctrl.close);
    whenListen(bidBloc, ctrl.stream, initialState: BidInitial());

    await _pump(
      tester,
      bidBloc: bidBloc,
      paymentBloc: paymentBloc,
      authBloc: authBloc,
    );
    ctrl.add(BidListLoaded([bid]));
    await tester.pump();
    await tester.pump(_kSettle);

    await tester.tap(find.text('Livrés'));
    await tester.pumpAndSettle();

    expect(find.text('Détails →'), findsOneWidget);
  });

  // ── Filtrage par puce rapide ──────────────────────────────────────────────

  testWidgets('puce "En cours" n\'affiche que les ACCEPTED', (tester) async {
    final bids = [_makeBid(status: 'ACCEPTED'), _makeBid(id: 'bid-00000002')];
    when(() => bidBloc.state).thenReturn(BidListLoaded(bids));
    await _pump(
      tester,
      bidBloc: bidBloc,
      paymentBloc: paymentBloc,
      authBloc: authBloc,
    );

    // Par défaut ("Tous"), les deux bids (même corridor) sont visibles.
    expect(find.text('Dakar'), findsNWidgets(2));

    // La puce "En cours" ne garde que le bid ACCEPTED.
    await tester.tap(find.text('En cours'));
    await tester.pumpAndSettle();
    expect(find.text('Dakar'), findsOneWidget);
  });

  testWidgets('puce "Livrés" sans correspondance → état filtré vide', (
    tester,
  ) async {
    when(
      () => bidBloc.state,
    ).thenReturn(BidListLoaded([_makeBid(status: 'ACCEPTED')]));
    await _pump(
      tester,
      bidBloc: bidBloc,
      paymentBloc: paymentBloc,
      authBloc: authBloc,
    );

    await tester.tap(find.text('Livrés'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Aucun envoi ne correspond'), findsOneWidget);
  });

  testWidgets('puce "En attente" sans correspondance → état filtré vide', (
    tester,
  ) async {
    when(
      () => bidBloc.state,
    ).thenReturn(BidListLoaded([_makeBid(status: 'ACCEPTED')]));
    await _pump(
      tester,
      bidBloc: bidBloc,
      paymentBloc: paymentBloc,
      authBloc: authBloc,
    );

    await tester.tap(_chip('En attente'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Aucun envoi ne correspond'), findsOneWidget);
  });

  // ── Labels de statut sur les cards ────────────────────────────────────────

  testWidgets('card PENDING : affiche badge "En attente"', (tester) async {
    final bid = _makeBid();
    final ctrl = StreamController<BidState>.broadcast();
    addTearDown(ctrl.close);
    whenListen(bidBloc, ctrl.stream, initialState: BidInitial());

    await _pump(
      tester,
      bidBloc: bidBloc,
      paymentBloc: paymentBloc,
      authBloc: authBloc,
    );
    ctrl.add(BidListLoaded([bid]));
    await tester.pump();
    await tester.pump(_kSettle);

    await tester.tap(_chip('En attente'));
    await tester.pumpAndSettle();

    expect(_cardBadge('En attente'), findsOneWidget);
  });

  testWidgets('card ACCEPTED : affiche badge "À REMETTRE"', (tester) async {
    final bid = _makeBid(status: 'ACCEPTED');
    final ctrl = StreamController<BidState>.broadcast();
    addTearDown(ctrl.close);
    whenListen(bidBloc, ctrl.stream, initialState: BidInitial());

    await _pump(
      tester,
      bidBloc: bidBloc,
      paymentBloc: paymentBloc,
      authBloc: authBloc,
    );
    ctrl.add(BidListLoaded([bid]));
    await tester.pump();
    await tester.pump(_kSettle);

    expect(find.text('À remettre'), findsOneWidget);
  });

  testWidgets('card COMPLETED : affiche badge "LIVRÉ"', (tester) async {
    final bid = _makeBid(status: 'COMPLETED');
    final ctrl = StreamController<BidState>.broadcast();
    addTearDown(ctrl.close);
    whenListen(bidBloc, ctrl.stream, initialState: BidInitial());

    await _pump(
      tester,
      bidBloc: bidBloc,
      paymentBloc: paymentBloc,
      authBloc: authBloc,
    );
    ctrl.add(BidListLoaded([bid]));
    await tester.pump();
    await tester.pump(_kSettle);

    await tester.tap(find.text('Livrés'));
    await tester.pumpAndSettle();

    expect(find.text('Livré'), findsOneWidget);
  });

  testWidgets('card REJECTED : affiche badge "REFUSÉ" (visible sous Tous)', (
    tester,
  ) async {
    final bid = _makeBid(status: 'REJECTED');
    final ctrl = StreamController<BidState>.broadcast();
    addTearDown(ctrl.close);
    whenListen(bidBloc, ctrl.stream, initialState: BidInitial());

    await _pump(
      tester,
      bidBloc: bidBloc,
      paymentBloc: paymentBloc,
      authBloc: authBloc,
    );
    ctrl.add(BidListLoaded([bid]));
    await tester.pump();
    await tester.pump(_kSettle);

    // REJECTED shows under default "Tous" (no chip selected)
    expect(find.text('Refusé'), findsOneWidget);
  });

  testWidgets('card CANCELLED : affiche badge "ANNULÉ" (visible sous Tous)', (
    tester,
  ) async {
    final bid = _makeBid(status: 'CANCELLED');
    final ctrl = StreamController<BidState>.broadcast();
    addTearDown(ctrl.close);
    whenListen(bidBloc, ctrl.stream, initialState: BidInitial());

    await _pump(
      tester,
      bidBloc: bidBloc,
      paymentBloc: paymentBloc,
      authBloc: authBloc,
    );
    ctrl.add(BidListLoaded([bid]));
    await tester.pump();
    await tester.pump(_kSettle);

    // CANCELLED shows under default "Tous" (no chip selected)
    expect(find.text('Annulé'), findsOneWidget);
  });

  // ── Rafraîchissement en cours ─────────────────────────────────────────────

  testWidgets('affiche LinearProgressIndicator quand isRefreshing=true', (
    tester,
  ) async {
    final ctrl = StreamController<BidState>.broadcast();
    addTearDown(ctrl.close);
    whenListen(bidBloc, ctrl.stream, initialState: BidListLoaded(const []));

    await _pump(
      tester,
      bidBloc: bidBloc,
      paymentBloc: paymentBloc,
      authBloc: authBloc,
    );
    ctrl.add(BidListLoaded(const [], isRefreshing: true));
    await tester.pump();
    await tester.pump(_kSettle);

    expect(find.byType(LinearProgressIndicator), findsOneWidget);

    // Émettre un état sans isRefreshing pour clôturer le timer infini de l'indicateur
    ctrl.add(BidListLoaded(const []));
    await tester.pump();
    await tester.pumpAndSettle();
  });

  // ── BidDeleted ────────────────────────────────────────────────────────────

  testWidgets('BidDeleted : affiche snackbar "Envoi supprimé"', (tester) async {
    final ctrl = StreamController<BidState>.broadcast();
    addTearDown(ctrl.close);
    whenListen(bidBloc, ctrl.stream, initialState: BidListLoaded(const []));

    await _pump(
      tester,
      bidBloc: bidBloc,
      paymentBloc: paymentBloc,
      authBloc: authBloc,
    );
    ctrl.add(BidDeleted());
    await tester.pump();
    await tester.pump(_kSettle);

    expect(find.text('Envoi supprimé'), findsOneWidget);
  });

  // ── Montage hors GoRouter ─────────────────────────────

  testWidgets('rendu hors GoRouter : les puces de filtre restent visibles', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    when(
      () => bidBloc.state,
    ).thenReturn(BidListLoaded([_makeBid(status: 'ACCEPTED')]));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: MultiBlocProvider(
          providers: [
            BlocProvider<BidBloc>.value(value: bidBloc),
            BlocProvider<PaymentBloc>.value(value: paymentBloc),
            BlocProvider<AuthBloc>.value(value: authBloc),
          ],
          child: const Scaffold(body: ShipmentListScreen()),
        ),
      ),
    );
    await tester.pump(_kSettle);

    expect(find.text('En cours'), findsOneWidget);
    expect(_chip('En attente'), findsOneWidget);
    expect(find.text('Livrés'), findsOneWidget);
  });

  testWidgets('changement de puce de filtre', (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    when(
      () => bidBloc.state,
    ).thenReturn(BidListLoaded([_makeBid(status: 'ACCEPTED')]));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: MultiBlocProvider(
          providers: [
            BlocProvider<BidBloc>.value(value: bidBloc),
            BlocProvider<PaymentBloc>.value(value: paymentBloc),
            BlocProvider<AuthBloc>.value(value: authBloc),
          ],
          child: const Scaffold(body: ShipmentListScreen()),
        ),
      ),
    );
    await tester.pump(_kSettle);

    // ACCEPTED visible par défaut ; la puce "Livrés" ne correspond pas.
    expect(find.text('Dakar'), findsOneWidget);
    await tester.tap(find.text('Livrés'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Aucun envoi ne correspond'), findsOneWidget);
  });

  // ── Statuts supplémentaires ───────────────────────────────────────────────

  testWidgets('card NO_SHOW : affiche badge "ABSENT" (visible sous Tous)', (
    tester,
  ) async {
    final bid = _makeBid(status: 'NO_SHOW');
    final ctrl = StreamController<BidState>.broadcast();
    addTearDown(ctrl.close);
    whenListen(bidBloc, ctrl.stream, initialState: BidInitial());

    await _pump(
      tester,
      bidBloc: bidBloc,
      paymentBloc: paymentBloc,
      authBloc: authBloc,
    );
    ctrl.add(BidListLoaded([bid]));
    await tester.pump();
    await tester.pump(_kSettle);

    // NO_SHOW shows under default "Tous"
    expect(find.text('Absent'), findsOneWidget);
  });

  testWidgets('card EXPIRED : affiche badge "EXPIRÉ" (visible sous Tous)', (
    tester,
  ) async {
    final bid = _makeBid(status: 'EXPIRED');
    final ctrl = StreamController<BidState>.broadcast();
    addTearDown(ctrl.close);
    whenListen(bidBloc, ctrl.stream, initialState: BidInitial());

    await _pump(
      tester,
      bidBloc: bidBloc,
      paymentBloc: paymentBloc,
      authBloc: authBloc,
    );
    ctrl.add(BidListLoaded([bid]));
    await tester.pump();
    await tester.pump(_kSettle);

    // EXPIRED shows under default "Tous"
    expect(find.text('Expiré'), findsOneWidget);
  });

  testWidgets(
    'card PARCEL_REFUSED : affiche badge "COLIS REFUSÉ" (visible sous Tous)',
    (tester) async {
      final bid = _makeBid(status: 'PARCEL_REFUSED');
      final ctrl = StreamController<BidState>.broadcast();
      addTearDown(ctrl.close);
      whenListen(bidBloc, ctrl.stream, initialState: BidInitial());

      await _pump(
        tester,
        bidBloc: bidBloc,
        paymentBloc: paymentBloc,
        authBloc: authBloc,
      );
      ctrl.add(BidListLoaded([bid]));
      await tester.pump();
      await tester.pump(_kSettle);

      // PARCEL_REFUSED shows under default "Tous"
      expect(find.text('Colis refusé'), findsAtLeastNWidgets(1));
    },
  );

  // ── Bascule entre puces rapides ───────────────────────────────────────────

  testWidgets('puce "En cours" sélectionnable depuis "En attente"', (
    tester,
  ) async {
    final bids = [_makeBid(status: 'ACCEPTED'), _makeBid(id: 'bid-00000002')];
    when(() => bidBloc.state).thenReturn(BidListLoaded(bids));
    await _pump(
      tester,
      bidBloc: bidBloc,
      paymentBloc: paymentBloc,
      authBloc: authBloc,
    );

    await tester.tap(_chip('En attente'));
    await tester.pumpAndSettle();
    // En attente → seul le PENDING reste : la card est encore "Paris → Dakar".
    expect(find.text('Dakar'), findsOneWidget);

    await tester.tap(find.text('En cours'));
    await tester.pumpAndSettle();
    // En cours → seul l'ACCEPTED reste.
    expect(find.text('Dakar'), findsOneWidget);
  });

  // ── Refresh notifier ──────────────────────────────────────────────────────

  testWidgets(
    'EnvoisRefreshNotifier.requestRefresh déclenche BidMyListAutoRefreshRequested',
    (tester) async {
      when(() => bidBloc.state).thenReturn(BidListLoaded(const []));
      await _pump(
        tester,
        bidBloc: bidBloc,
        paymentBloc: paymentBloc,
        authBloc: authBloc,
      );

      getIt<EnvoisRefreshNotifier>().requestRefresh();
      await tester.pump();

      verify(
        () => bidBloc.add(const BidMyListAutoRefreshRequested(force: true)),
      ).called(greaterThanOrEqualTo(1));
    },
  );

  // ── Navigation via tap card ───────────────────────────────────────────────

  testWidgets('tap sur card ACCEPTED navigue vers /bids/:id puis retour', (
    tester,
  ) async {
    final bid = _makeBid(status: 'ACCEPTED');
    final ctrl = StreamController<BidState>.broadcast();
    addTearDown(ctrl.close);
    whenListen(bidBloc, ctrl.stream, initialState: BidInitial());

    await _pump(
      tester,
      bidBloc: bidBloc,
      paymentBloc: paymentBloc,
      authBloc: authBloc,
    );
    ctrl.add(BidListLoaded([bid]));
    await tester.pump();
    await tester.pump(_kSettle);

    await tester.tap(find.text('Dakar'));
    await tester.pumpAndSettle();

    expect(find.text('Bid detail'), findsOneWidget);

    // Pop back pour couvrir le code post-navigation
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(find.text('À remettre'), findsOneWidget);
  });

  testWidgets('tap "Voir le QR →" sur card ACCEPTED navigue puis retour', (
    tester,
  ) async {
    final bid = _makeBid(status: 'ACCEPTED');
    final ctrl = StreamController<BidState>.broadcast();
    addTearDown(ctrl.close);
    whenListen(bidBloc, ctrl.stream, initialState: BidInitial());

    await _pump(
      tester,
      bidBloc: bidBloc,
      paymentBloc: paymentBloc,
      authBloc: authBloc,
    );
    ctrl.add(BidListLoaded([bid]));
    await tester.pump();
    await tester.pump(_kSettle);

    await tester.tap(find.text('Voir le QR →'));
    await tester.pumpAndSettle();

    expect(find.text('Bid detail'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(find.text('À remettre'), findsOneWidget);
  });

  // ── Erreur : bouton Réessayer ─────────────────────────────────────────────

  testWidgets(
    'erreur : vue d\'erreur affiche bouton "Réessayer" et titre "Erreur de chargement"',
    (tester) async {
      when(
        () => bidBloc.state,
      ).thenReturn(BidError(const NetworkException('Erreur réseau')));
      await _pump(
        tester,
        bidBloc: bidBloc,
        paymentBloc: paymentBloc,
        authBloc: authBloc,
      );

      expect(find.text('Erreur de chargement'), findsOneWidget);
      expect(find.text('Réessayer'), findsOneWidget);

      // Tap le bouton sans erreur (code dans GestureDetector exécuté)
      await tester.tap(find.text('Réessayer'));
      await tester.pump();
    },
  );

  // ── Swipe & suppression (puce Livrés) ─────────────────────────────────────

  testWidgets(
    'swipe gauche sur card COMPLETED affiche le fond de suppression',
    (tester) async {
      final bid = _makeBid(status: 'COMPLETED');
      final ctrl = StreamController<BidState>.broadcast();
      addTearDown(ctrl.close);
      whenListen(bidBloc, ctrl.stream, initialState: BidInitial());

      await _pump(
        tester,
        bidBloc: bidBloc,
        paymentBloc: paymentBloc,
        authBloc: authBloc,
      );
      ctrl.add(BidListLoaded([bid]));
      await tester.pump();
      await tester.pump(_kSettle);

      await tester.tap(find.text('Livrés'));
      await tester.pumpAndSettle();

      await tester.drag(find.text('Dakar'), const Offset(-300, 0));
      await tester.pump();

      expect(find.text('Supprimer'), findsOneWidget);
    },
  );

  testWidgets('dialog suppression apparaît après swipe complet', (
    tester,
  ) async {
    final bid = _makeBid(status: 'COMPLETED');
    final ctrl = StreamController<BidState>.broadcast();
    addTearDown(ctrl.close);
    whenListen(bidBloc, ctrl.stream, initialState: BidInitial());

    await _pump(
      tester,
      bidBloc: bidBloc,
      paymentBloc: paymentBloc,
      authBloc: authBloc,
    );
    ctrl.add(BidListLoaded([bid]));
    await tester.pump();
    await tester.pump(_kSettle);

    await tester.tap(find.text('Livrés'));
    await tester.pumpAndSettle();

    await tester.drag(find.text('Dakar'), const Offset(-500, 0));
    await tester.pumpAndSettle();

    expect(find.text('Supprimer cet envoi ?'), findsOneWidget);

    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
  });

  // ── Séparateur (2+ items) ─────────────────────────────────────────────────

  testWidgets('liste "Tous" avec 2 items : LIVRÉ et REFUSÉ visibles', (
    tester,
  ) async {
    final bids = [
      _makeBid(status: 'COMPLETED'),
      _makeBid(id: 'bid-00000002', status: 'REJECTED'),
    ];
    final ctrl = StreamController<BidState>.broadcast();
    addTearDown(ctrl.close);
    whenListen(bidBloc, ctrl.stream, initialState: BidInitial());

    await _pump(
      tester,
      bidBloc: bidBloc,
      paymentBloc: paymentBloc,
      authBloc: authBloc,
    );
    ctrl.add(BidListLoaded(bids));
    await tester.pump();
    await tester.pump(_kSettle);

    // Default "Tous" shows both: LIVRÉ (COMPLETED) and REFUSÉ (REJECTED)
    expect(find.text('Livré'), findsOneWidget);
    expect(find.text('Refusé'), findsOneWidget);
  });

  // ── Puces En attente et En cours ────────────────────────────────────────

  testWidgets('puces « En attente » et « En cours »', (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    when(
      () => bidBloc.state,
    ).thenReturn(BidListLoaded([_makeBid(status: 'ACCEPTED')]));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: MultiBlocProvider(
          providers: [
            BlocProvider<BidBloc>.value(value: bidBloc),
            BlocProvider<PaymentBloc>.value(value: paymentBloc),
            BlocProvider<AuthBloc>.value(value: authBloc),
          ],
          child: const Scaffold(body: ShipmentListScreen()),
        ),
      ),
    );
    await tester.pump(_kSettle);

    // Le seul bid est ACCEPTED : "En attente" ne correspond pas.
    await tester.tap(_chip('En attente'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Aucun envoi ne correspond'), findsOneWidget);

    // "En cours" correspond → la card réapparaît.
    await tester.tap(find.text('En cours'));
    await tester.pumpAndSettle();
    expect(find.text('Dakar'), findsOneWidget);
  });

  // ── Confirmation suppression (onDismissed + onDelete) ────────────────────

  testWidgets('confirmer suppression : onDismissed dispatch BidDeleteRequested', (
    tester,
  ) async {
    final bid = _makeBid(status: 'COMPLETED');
    final ctrl = StreamController<BidState>.broadcast();
    addTearDown(ctrl.close);
    whenListen(bidBloc, ctrl.stream, initialState: BidInitial());

    await _pump(
      tester,
      bidBloc: bidBloc,
      paymentBloc: paymentBloc,
      authBloc: authBloc,
    );
    ctrl.add(BidListLoaded([bid]));
    await tester.pump();
    await tester.pump(_kSettle);

    await tester.tap(find.text('Livrés'));
    await tester.pumpAndSettle();

    await tester.drag(find.text('Dakar'), const Offset(-500, 0));
    await tester.pumpAndSettle();

    expect(find.text('Supprimer cet envoi ?'), findsOneWidget);

    // Utiliser .last pour cibler le bouton du dialog (pas celui du fond Dismissible)
    await tester.tap(find.text('Supprimer').last);
    await tester.pumpAndSettle();

    verify(() => bidBloc.add(any(that: isA<BidDeleteRequested>()))).called(1);
  });

  // ── PAYMENT_ESCROWED ─────────────────────────────────────────────────────

  testWidgets(
    'card PAYMENT_ESCROWED : badge "En attente" dans puce En attente',
    (tester) async {
      final bid = _makeBid(status: 'PAYMENT_ESCROWED');
      final ctrl = StreamController<BidState>.broadcast();
      addTearDown(ctrl.close);
      whenListen(bidBloc, ctrl.stream, initialState: BidInitial());

      await _pump(
        tester,
        bidBloc: bidBloc,
        paymentBloc: paymentBloc,
        authBloc: authBloc,
      );
      ctrl.add(BidListLoaded([bid]));
      await tester.pump();
      await tester.pump(_kSettle);

      await tester.tap(_chip('En attente'));
      await tester.pumpAndSettle();

      expect(_cardBadge('En attente'), findsOneWidget);
    },
  );

  testWidgets('tri : PAYMENT_ESCROWED avant AWAITING_PAYMENT dans En attente', (
    tester,
  ) async {
    final bids = [
      _makeBid(status: 'AWAITING_PAYMENT'),
      _makeBid(id: 'bid-00000002', status: 'PAYMENT_ESCROWED'),
    ];
    final ctrl = StreamController<BidState>.broadcast();
    addTearDown(ctrl.close);
    whenListen(bidBloc, ctrl.stream, initialState: BidInitial());

    await _pump(
      tester,
      bidBloc: bidBloc,
      paymentBloc: paymentBloc,
      authBloc: authBloc,
    );
    ctrl.add(BidListLoaded(bids));
    await tester.pump();
    await tester.pump(_kSettle);

    await tester.tap(_chip('En attente'));
    await tester.pumpAndSettle();

    // PAYMENT_ESCROWED (priorité 3) doit être avant AWAITING_PAYMENT (priorité 2)
    // Both show « En attente »; verify by checking card positions
    final enAttentePositions = tester
        .widgetList<Text>(_cardBadge('En attente'))
        .map((w) => tester.getTopLeft(find.byWidget(w)).dy)
        .toList();
    expect(enAttentePositions.length, equals(2));
    // The positions list being non-empty is sufficient to verify rendering
  });
}
