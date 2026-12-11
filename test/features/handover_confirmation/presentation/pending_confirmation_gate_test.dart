import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_bloc.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_event.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_state.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_screen.dart';
import 'package:dony/features/handover_confirmation/presentation/pending_confirmation_gate.dart';
import 'package:dony/features/handover_confirmation/presentation/pending_confirmation_host.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_bloc.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_event.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_state.dart';
import 'package:dony/features/messaging/data/models/conversation_model.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/gate_harness.dart';

class _MockConversationOpenBloc
    extends MockBloc<ConversationOpenEvent, ConversationOpenState>
    implements ConversationOpenBloc {}

class _FakeRouting {
  final location = ValueNotifier<String>('/home');
  final pushed = <(String, Object?)>[];
  final went = <String>[];

  GateRouting get routing => GateRouting(
    topLocation: () => location.value,
    changes: location,
    push: (path, {extra}) => pushed.add((path, extra)),
    go: went.add,
  );
}

final _blocking = PendingConfirmationState(
  availability: PendingAvailability.available,
  items: [fakePending()],
  screen: SinglePendingScreen(fakePending()),
);

void main() {
  setUpAll(() {
    registerFallbackValue(const PendingExitTapped(PendingExit.support));
    registerFallbackValue(const ConversationOpenRequested('b'));
  });

  late MockPendingConfirmationBloc bloc;
  late _FakeRouting fake;
  var appTaps = 0;
  final appFocus = FocusNode();

  setUp(() {
    bloc = MockPendingConfirmationBloc();
    fake = _FakeRouting();
    appTaps = 0;
  });

  final received = <String>[];

  Future<void> pumpGate(
    WidgetTester tester,
    PendingConfirmationState state, {
    Stream<PendingConfirmationState>? states,
  }) async {
    received.clear();
    whenListen(
      bloc,
      states ?? const Stream<PendingConfirmationState>.empty(),
      initialState: state,
    );
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: AppL10n.fr,
        home: PendingConfirmationGate(
          bloc: bloc,
          routing: fake.routing,
          host: (_, _) => const Center(child: Text('fenetre')),
          onDeliveryReceived: (bidId, _) => received.add(bidId),
          child: Scaffold(
            body: Column(
              children: [
                TextButton(
                  onPressed: () => appTaps++,
                  child: const Text('app'),
                ),
                TextField(focusNode: appFocus),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('file des avis après « Reçu »', () {
    const cleared = PendingConfirmationState(
      availability: PendingAvailability.available,
      receivedBidId: 'b1',
    );
    final stillBlocking = PendingConfirmationState(
      availability: PendingAvailability.available,
      items: [fakePending(id: 'd2')],
      screen: SinglePendingScreen(fakePending(id: 'd2')),
      receivedBidId: 'b1',
    );

    testWidgets('d_autres_confirmations_attendent_puis_la_file_s_ouvre', (
      tester,
    ) async {
      registerFallbackValue(const PendingRatingPromptConsumed());
      final states = StreamController<PendingConfirmationState>();
      addTearDown(states.close);
      await pumpGate(tester, _blocking, states: states.stream);

      states.add(stillBlocking);
      await tester.pumpAndSettle();
      expect(received, isEmpty, reason: 'jamais sous la fenêtre');

      states.add(cleared);
      await tester.pumpAndSettle();
      expect(received, ['b1']);
      verify(() => bloc.add(const PendingRatingPromptConsumed())).called(1);
    });

    testWidgets('sur_une_porte_la_file_attend_la_sortie', (tester) async {
      final states = StreamController<PendingConfirmationState>();
      addTearDown(states.close);
      await pumpGate(tester, _blocking, states: states.stream);
      fake.location.value = '/auth/local';
      await tester.pumpAndSettle();

      states.add(cleared);
      await tester.pumpAndSettle();
      expect(received, isEmpty);

      fake.location.value = '/home';
      await tester.pumpAndSettle();
      expect(received, ['b1']);
    });
  });

  group('garde', () {
    testWidgets('rien_en_attente_app_utilisable', (tester) async {
      await pumpGate(tester, const PendingConfirmationState());
      expect(find.text('fenetre'), findsNothing);
      await tester.tap(find.text('app'));
      expect(appTaps, 1);
    });

    testWidgets('en_attente_seule_la_fenetre_repond', (tester) async {
      await pumpGate(tester, _blocking);
      expect(find.text('fenetre'), findsOneWidget);
      await tester.tap(find.text('app'), warnIfMissed: false);
      expect(appTaps, 0);
    });

    testWidgets('masquee_sur_les_portes_et_l_appel', (tester) async {
      await pumpGate(tester, _blocking);
      for (final gate in [
        '/auth/local',
        '/auth/method',
        '/onboarding',
        '/force-update',
        '/calls/active',
      ]) {
        fake.location.value = gate;
        await tester.pumpAndSettle();
        expect(find.text('fenetre'), findsNothing, reason: gate);
      }
    });

    testWidgets('masquee_dans_la_conversation_puis_revient_au_retour', (
      tester,
    ) async {
      await pumpGate(tester, _blocking);
      fake.location.value = '/conversations/x';
      await tester.pumpAndSettle();
      expect(find.text('fenetre'), findsNothing);
      await tester.tap(find.text('app'));
      expect(appTaps, 1);
      fake.location.value = '/bids/x';
      await tester.pumpAndSettle();
      expect(find.text('fenetre'), findsOneWidget);
    });

    testWidgets('masquee_sur_messages_et_support', (tester) async {
      await pumpGate(tester, _blocking);
      for (final exit in [
        '/messages',
        '/messages/archives',
        '/support',
        '/support/thread',
        '/chat/photo',
      ]) {
        fake.location.value = exit;
        await tester.pumpAndSettle();
        expect(find.text('fenetre'), findsNothing, reason: exit);
      }
    });

    testWidgets('etape_photos_visible_avec_liste_vide', (tester) async {
      await pumpGate(
        tester,
        PendingConfirmationState(
          availability: PendingAvailability.available,
          step: PendingPhotos([PhotoTarget.of(fakePending())]),
        ),
      );
      expect(find.text('fenetre'), findsOneWidget);
    });

    testWidgets('clavier_ferme_a_l_apparition', (tester) async {
      await pumpGate(
        tester,
        const PendingConfirmationState(),
        states: Stream.fromFuture(
          Future.delayed(const Duration(milliseconds: 500), () => _blocking),
        ),
      );
      await tester.showKeyboard(find.byType(TextField));
      expect(appFocus.hasFocus, isTrue);
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect(find.text('fenetre'), findsOneWidget);
      expect(appFocus.hasFocus, isFalse);
    });
  });

  group('routeur réel (FLUTTER-1H5)', () {
    // Comme dans `app.dart` : la fenêtre enveloppe le `child` du `builder` de
    // `MaterialApp.router`, donc le `Router` lui-même. À son premier montage,
    // le routeur pose l'écran initial et `GoRouterDelegate` notifie en pleine
    // construction : la fenêtre, ancêtre du routeur, ne doit pas se marquer
    // à reconstruire à ce moment-là.
    Future<GoRouter> pumpRouterApp(
      WidgetTester tester,
      PendingConfirmationState state, {
      String initialLocation = '/home',
    }) async {
      whenListen(
        bloc,
        const Stream<PendingConfirmationState>.empty(),
        initialState: state,
      );
      final router = GoRouter(
        initialLocation: initialLocation,
        routes: [
          GoRoute(
            path: '/home',
            builder: (_, _) => const Scaffold(body: Text('accueil')),
          ),
          GoRoute(
            path: '/messages',
            builder: (_, _) => const Scaffold(body: Text('messages')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: router,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: AppL10n.fr,
          builder: (context, child) => PendingConfirmationGate(
            bloc: bloc,
            routing: GateRouting.forRouter(router),
            host: (_, _) => const Center(child: Text('fenetre')),
            child: child ?? const SizedBox.shrink(),
          ),
        ),
      );
      return router;
    }

    testWidgets('premier_montage_du_routeur_sans_erreur_de_construction', (
      tester,
    ) async {
      await pumpRouterApp(tester, const PendingConfirmationState());
      expect(tester.takeException(), isNull);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('accueil'), findsOneWidget);
    });

    testWidgets('demarrage_sur_une_sortie_la_fenetre_reste_effacee', (
      tester,
    ) async {
      await pumpRouterApp(tester, _blocking, initialLocation: '/messages');
      expect(tester.takeException(), isNull);
      await tester.pumpAndSettle();
      expect(find.text('fenetre'), findsNothing);
      expect(find.text('messages'), findsOneWidget);
    });

    testWidgets('navigation_suivie_apres_le_demarrage', (tester) async {
      final router = await pumpRouterApp(tester, _blocking);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('fenetre'), findsOneWidget);
      router.go('/messages');
      await tester.pumpAndSettle();
      expect(find.text('fenetre'), findsNothing);
      router.go('/home');
      await tester.pumpAndSettle();
      expect(find.text('fenetre'), findsOneWidget);
    });
  });

  group('relais des changements d\'écran', () {
    test('notifie une seule fois après la microtâche, rien après dispose', () {
      fakeAsync((async) {
        final source = ValueNotifier<int>(0);
        final relay = DeferredRouteChanges(source);
        var calls = 0;
        relay.addListener(() => calls++);
        source
          ..value = 1
          ..value = 2;
        expect(calls, 0, reason: 'jamais synchrone');
        async.flushMicrotasks();
        expect(calls, 1, reason: 'notifications regroupées');
        source.value = 3;
        relay.dispose();
        async.flushMicrotasks();
        expect(calls, 1, reason: 'plus rien après dispose');
        source.value = 4;
        async.flushMicrotasks();
        expect(calls, 1);
        source.dispose();
      });
    });
  });

  group('règles', () {
    test('sorties reconnues', () {
      expect(isPendingGateExitLocation('/messages'), isTrue);
      expect(isPendingGateExitLocation('/conversations/c1'), isTrue);
      expect(isPendingGateExitLocation('/calls/active'), isTrue);
      expect(isPendingGateExitLocation('/support'), isTrue);
      expect(isPendingGateExitLocation('/bids/b1'), isFalse);
      expect(isPendingGateExitLocation('/messagesx'), isFalse);
    });

    test('garde visible seulement si bloquant hors portes et sorties', () {
      expect(shouldShowPendingGate(_blocking, '/home'), isTrue);
      expect(shouldShowPendingGate(_blocking, '/auth/local'), isFalse);
      expect(
        shouldShowPendingGate(const PendingConfirmationState(), '/home'),
        isFalse,
      );
    });
  });

  group('hôte', () {
    late _MockConversationOpenBloc conversationOpen;

    setUp(() => conversationOpen = _MockConversationOpenBloc());

    Future<PendingExits> pumpHost(
      WidgetTester tester, {
      Stream<ConversationOpenState>? states,
    }) async {
      when(() => bloc.state).thenReturn(_blocking);
      whenListen(
        conversationOpen,
        states ?? const Stream<ConversationOpenState>.empty(),
        initialState: const ConversationOpenInitial(),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<PendingConfirmationBloc>.value(
            value: bloc,
            child: PendingConfirmationHost(
              routing: fake.routing,
              conversationOpen: () => conversationOpen,
            ),
          ),
        ),
      );
      final element = tester.element(
        find.byType(BlocListener<ConversationOpenBloc, ConversationOpenState>),
      );
      return element.read<PendingExits>();
    }

    testWidgets('ecrire_ouvre_la_conversation_du_colis', (tester) async {
      const conversation = ConversationModel(
        id: 'c1',
        bidId: 'b1',
        firestoreConversationId: 'conv_b1',
        otherParticipant: ParticipantModel(id: 'u2', name: 'Moussa D.'),
      );
      final exits = await pumpHost(
        tester,
        states: Stream.fromFuture(
          Future.delayed(
            const Duration(milliseconds: 10),
            () => const ConversationOpenSuccess(conversation),
          ),
        ),
      );
      exits.writeTo('b1');
      verify(
        () => conversationOpen.add(
          any(
            that: isA<ConversationOpenRequested>().having(
              (e) => e.bidId,
              'bidId',
              'b1',
            ),
          ),
        ),
      ).called(1);
      await tester.pump(const Duration(milliseconds: 20));
      expect(fake.pushed.single.$1, '/conversations/c1');
      expect(fake.pushed.single.$2, conversation);
    });

    testWidgets('conversation_introuvable_ouvre_messages', (tester) async {
      await pumpHost(
        tester,
        states: Stream.fromFuture(
          Future.delayed(
            const Duration(milliseconds: 10),
            () => const ConversationOpenError(NotFoundException()),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 20));
      expect(fake.went, ['/messages']);
    });

    testWidgets('support_pousse_support', (tester) async {
      final exits = await pumpHost(tester);
      exits.openSupport();
      expect(fake.pushed.single.$1, '/support');
      exits.openMessages();
      expect(fake.went, ['/messages']);
    });

    testWidgets('chaque_sortie_est_mesuree', (tester) async {
      final exits = await pumpHost(tester);
      exits
        ..writeTo('b1')
        ..openMessages()
        ..openSupport();
      final events = verify(() => bloc.add(captureAny())).captured;
      expect(events.map((e) => (e as PendingExitTapped).exit), [
        PendingExit.conversation,
        PendingExit.messages,
        PendingExit.support,
      ]);
    });
  });
}
