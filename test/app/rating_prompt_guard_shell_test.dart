import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/app/rating_prompt_guard.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/features/calls/bloc/active_call_holder.dart';
import 'package:dony/features/calls/bloc/call_bloc.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_bloc.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_state.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../features/handover_confirmation/helpers/gate_harness.dart';

class _MockCallBloc extends MockBloc<CallEvent, CallState>
    implements CallBloc {}

/// [shellCanPresentRatingSheet] lit l'app montée : routeur, appel en cours,
/// fenêtre des confirmations, route au premier plan.
void main() {
  setUp(() async => getIt.reset());
  tearDown(() async => getIt.reset());

  Future<BuildContext> pumpShell(WidgetTester tester) async {
    late BuildContext shell;
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(
          path: '/home',
          builder: (_, _) => Builder(
            builder: (context) {
              shell = context;
              return const SizedBox();
            },
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    return shell;
  }

  testWidgets('accueil sans appel ni confirmation en attente : oui', (
    tester,
  ) async {
    final context = await pumpShell(tester);
    expect(shellCanPresentRatingSheet(context), isTrue);
  });

  testWidgets('sans routeur monté : la route courante suffit', (tester) async {
    late BuildContext plain;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            plain = context;
            return const SizedBox();
          },
        ),
      ),
    );
    expect(shellCanPresentRatingSheet(plain), isTrue);
  });

  testWidgets('une feuille par-dessus le shell : non', (tester) async {
    final context = await pumpShell(tester);
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        builder: (_) => const SizedBox(height: 100),
      ),
    );
    await tester.pumpAndSettle();
    expect(shellCanPresentRatingSheet(context), isFalse);
  });

  testWidgets('appel en cours : non, appel terminé : oui', (tester) async {
    final call = _MockCallBloc();
    when(() => call.isClosed).thenReturn(false);
    when(() => call.isLive).thenReturn(true);
    getIt.registerSingleton<ActiveCallHolder>(
      ActiveCallHolder(() => call)..current.value = call,
    );
    final context = await pumpShell(tester);
    expect(shellCanPresentRatingSheet(context), isFalse);

    when(() => call.isLive).thenReturn(false);
    expect(shellCanPresentRatingSheet(context), isTrue);
  });

  testWidgets('fenêtre des confirmations affichée : non', (tester) async {
    final gate = MockPendingConfirmationBloc();
    when(() => gate.state).thenReturn(
      PendingConfirmationState(
        availability: PendingAvailability.available,
        items: [fakePending()],
        screen: SinglePendingScreen(fakePending()),
      ),
    );
    getIt.registerSingleton<PendingConfirmationBloc>(gate);
    final context = await pumpShell(tester);
    expect(shellCanPresentRatingSheet(context), isFalse);
  });
}
