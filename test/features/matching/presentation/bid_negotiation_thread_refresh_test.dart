import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/config/data/config_repository.dart';
import 'package:dony/features/matching/bloc/bid_acceptance_bloc.dart';
import 'package:dony/features/matching/bloc/bid_acceptance_event.dart' as ace;
import 'package:dony/features/matching/bloc/bid_acceptance_state.dart' as acs;
import 'package:dony/features/matching/bloc/bid_negotiation_bloc.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_event.dart';
import 'package:dony/features/matching/data/models/bid_negotiation.dart';
import 'package:dony/features/matching/data/repositories/bid_negotiation_repository.dart';
import 'package:dony/features/matching/presentation/screens/bid_negotiation_thread_screen.dart';
import 'package:dony/features/notifications/data/notification_service.dart';
import 'package:dony/features/payments/bloc/payment_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/error_reporting_test_doubles.dart';
import '../../../helpers/mock_analytics_backend.dart';

class _MockRepo extends Mock implements BidNegotiationRepository {}

class _MockConfig extends Mock implements IConfigRepository {}

class _MockNotificationService extends Mock implements NotificationService {}

class _MockPaymentBloc extends MockBloc<PaymentEvent, PaymentState>
    implements PaymentBloc {}

class _MockBidAcceptanceBloc
    extends MockBloc<ace.BidAcceptanceEvent, acs.BidAcceptanceState>
    implements BidAcceptanceBloc {}

/// Fil vu par l'expéditeur : en discussion (« En attente de la réponse de
/// … »), puis accord carte à payer.
BidNegotiation _thread({String status = 'NEGOTIATING', bool myTurn = false}) =>
    BidNegotiation(
      bidId: 'bid1',
      announcementId: 'ann1',
      status: status,
      myTurn: myTurn,
      // Rôle par défaut : l'expéditeur.
      round: 1,
      maxRounds: 6,
      canCounter: true,
      proposedGrossEur: 11,
      weightKg: 1,
      description: 'Robe',
      counterpartyName: 'user D.',
      departureCity: 'Paris',
      arrivalCity: 'Abidjan',
      messages: const [
        BidNegotiationMessage(
          id: 'm1',
          kind: BidNegotiationMessageKind.proposal,
          authorId: 'sender-1',
          proposedGrossEur: 11,
        ),
      ],
    );

/// Recette du 15/12 (E2) : après l'accord du voyageur, le fil de
/// l'expéditeur restait sur « En attente de la réponse de user D. » tant
/// qu'on ne quittait pas l'écran.
void main() {
  late _MockRepo repo;
  late StreamController<Map<String, dynamic>> pushes;
  late BidNegotiationBloc bloc;

  /// Le bloc naît dans la zone du test : créé dans `setUp`, ses flux ne
  /// tourneraient jamais sous `tester.pump`.
  late BidNegotiationBloc Function() newBloc;
  late List<String> reads;

  setUpAll(() async {
    await initializeDateFormatting('fr');
  });

  setUp(() {
    registerNoopErrorReporting();
    repo = _MockRepo();
    reads = [];
    var current = _thread();
    when(() => repo.thread('bid1')).thenAnswer((_) async {
      reads.add('bid1');
      return current;
    });
    when(() => repo.markRead('bid1')).thenAnswer((_) async {});
    // Le serveur passe à l'accord dès que le test le décide.
    void accept() => current = _thread(status: 'AWAITING_PAYMENT');
    acceptOnServer = accept;

    final analytics = makeDisabledAnalytics(MockAnalyticsBackend());
    newBloc = () => BidNegotiationBloc(repo, analytics, _MockConfig());

    final payment = _MockPaymentBloc();
    when(() => payment.state).thenReturn(const PaymentInitial());
    when(() => payment.stream).thenAnswer((_) => const Stream.empty());
    when(() => payment.close()).thenAnswer((_) async {});
    if (getIt.isRegistered<PaymentBloc>()) getIt.unregister<PaymentBloc>();
    getIt.registerFactory<PaymentBloc>(() => payment);

    pushes = StreamController<Map<String, dynamic>>.broadcast();
    final notifications = _MockNotificationService();
    when(
      () => notifications.foregroundPushStream,
    ).thenAnswer((_) => pushes.stream);
    if (getIt.isRegistered<NotificationService>()) {
      getIt.unregister<NotificationService>();
    }
    getIt.registerSingleton<NotificationService>(notifications);
    if (!getIt.isRegistered<AnalyticsService>()) {
      getIt.registerSingleton<AnalyticsService>(analytics);
    }
  });

  tearDown(() async {
    await pushes.close();
    await getIt.reset();
  });

  /// Le bandeau d'attente s'anime sans fin : jamais de `pumpAndSettle`.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
  }

  Future<GoRouter> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    bloc = newBloc();
    addTearDown(bloc.close);
    final acceptance = _MockBidAcceptanceBloc();
    when(() => acceptance.state).thenReturn(acs.BidAcceptanceInitial());
    final router = GoRouter(
      initialLocation: '/thread',
      routes: [
        GoRoute(
          path: '/thread',
          builder: (_, _) => const BidNegotiationThreadScreen(bidId: 'bid1'),
        ),
        GoRoute(
          path: '/other',
          builder: (_, _) => const Scaffold(body: Text('Autre écran')),
        ),
      ],
    );
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<BidNegotiationBloc>.value(
            value: bloc..add(const BidNegotiationFetchRequested('bid1')),
          ),
          BlocProvider<BidAcceptanceBloc>.value(value: acceptance),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light(),
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('fr', 'FR'), Locale('en')],
          routerConfig: router,
        ),
      ),
    );
    await settle(tester);
    return router;
  }

  final waiting = find.byKey(const Key('nego-waiting-hint'));
  final pay = find.byKey(const Key('nego-pay-btn'));
  final skeleton = find.byKey(const Key('nego-loading'));

  /// Laisse partir la relecture en guettant le squelette à chaque image :
  /// une relecture silencieuse n'en montre jamais.
  Future<void> settleWithoutSkeleton(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      expect(skeleton, findsNothing);
    }
  }

  testWidgets('une push d accord sur ce fil le relit en silence', (
    tester,
  ) async {
    await pump(tester);
    expect(waiting, findsOneWidget);
    expect(reads, hasLength(1));

    acceptOnServer();
    pushes.add({
      'type': 'bid_negotiation_message',
      'bidId': 'bid1',
      'kind': 'ACCEPT',
    });
    await settleWithoutSkeleton(tester);

    expect(reads, hasLength(2));
    expect(waiting, findsNothing);
    expect(pay, findsOneWidget);
  });

  testWidgets('une push d un autre colis ne relit rien', (tester) async {
    await pump(tester);
    acceptOnServer();
    pushes.add({'type': 'bid_negotiation_message', 'bidId': 'bid2'});
    await settle(tester);

    expect(reads, hasLength(1));
    expect(waiting, findsOneWidget);
  });

  testWidgets('le retour au premier plan relit le fil', (tester) async {
    await pump(tester);
    acceptOnServer();

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(reads, hasLength(1));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await settleWithoutSkeleton(tester);

    expect(reads, hasLength(2));
    expect(pay, findsOneWidget);
  });

  // Revue finale (M4) : Face ID, la feuille Stripe ou le centre de
  // notifications ne passent que par `inactive`.
  testWidgets('Face ID ou le centre de notifications ne relisent pas', (
    tester,
  ) async {
    await pump(tester);
    acceptOnServer();

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await settle(tester);

    expect(reads, hasLength(1));
    expect(waiting, findsOneWidget);
  });

  testWidgets('le fil redevenu l ecran du dessus se relit (conversation, '
      'fiche refermees)', (tester) async {
    final router = await pump(tester);
    unawaited(router.push<void>('/other'));
    await settle(tester);
    expect(find.text('Autre écran'), findsOneWidget);

    acceptOnServer();
    // Sous un autre écran, le premier plan ne relit rien : le retour s'en
    // charge.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await settle(tester);
    expect(reads, hasLength(1));

    router.pop();
    await settleWithoutSkeleton(tester);

    expect(reads, hasLength(2));
    expect(pay, findsOneWidget);
  });

  // Recette du 17/12 (F1) : le serveur garde la push d'accord dans le fil
  // des notifications sans l'envoyer la nuit (22 h à 8 h, heure du pays),
  // moins de 5 min après une autre push du même trajet, ou au-delà de 10
  // push dans la journée. Aucune push n'arrive : le fil se relit seul.
  group('sans push', () {
    const interval = BidNegotiationThreadScreen.pollInterval;

    testWidgets('en attente de l autre partie : relu toutes les 20 s, puis '
        'plus rien quand c est à moi de payer', (tester) async {
      await pump(tester);
      acceptOnServer();

      await tester.pump(interval - const Duration(seconds: 1));
      expect(reads, hasLength(1));
      await tester.pump(const Duration(seconds: 1));
      await settleWithoutSkeleton(tester);
      expect(reads, hasLength(2));
      expect(waiting, findsNothing);
      expect(pay, findsOneWidget);

      // À l'expéditeur de payer : aucune relecture pendant le paiement.
      await tester.pump(interval * 3);
      expect(reads, hasLength(2));
    });

    testWidgets('à moi de répondre : aucun relevé', (tester) async {
      when(() => repo.thread('bid1')).thenAnswer((_) async {
        reads.add('bid1');
        return _thread(myTurn: true);
      });
      await pump(tester);

      await tester.pump(interval * 3);
      expect(reads, hasLength(1));
    });

    testWidgets('sous un autre écran : aucun relevé', (tester) async {
      final router = await pump(tester);
      unawaited(router.push<void>('/other'));
      await settle(tester);

      await tester.pump(interval * 3);
      expect(reads, hasLength(1));
    });

    testWidgets('dialogue ouvert par-dessus le fil : aucun relevé', (
      tester,
    ) async {
      await pump(tester);
      final context = tester.element(find.byType(BidNegotiationThreadScreen));
      unawaited(
        showDialog<void>(
          context: context,
          builder: (_) => const AlertDialog(content: Text('Annuler ?')),
        ),
      );
      await settle(tester);

      await tester.pump(interval * 3);
      expect(reads, hasLength(1));
    });

    testWidgets('application en arrière-plan : aucun relevé', (tester) async {
      await pump(tester);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);

      await tester.pump(interval * 3);
      expect(reads, hasLength(1));

      // Retour au premier plan : relu, comme avant (onShow).
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);
      expect(reads, hasLength(2));
    });
  });
}

/// Passe le fil du serveur à l'accord carte (posé par `setUp`).
late void Function() acceptOnServer;
