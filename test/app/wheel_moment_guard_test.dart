import 'package:dony/app/wheel_moment_guard.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_bloc.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_state.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../features/handover_confirmation/helpers/gate_harness.dart';

/// [shellCanPresentWheel] : les refus de la feuille des avis, plus les
/// confirmations de remise et la caméra du Suivi.
void main() {
  setUp(() async => getIt.reset());
  tearDown(() async => getIt.reset());

  Future<BuildContext> pumpAt(WidgetTester tester, String location) async {
    late BuildContext shell;
    final router = GoRouter(
      initialLocation: location,
      routes: [
        for (final path in ['/home', '/tracking', '/messages'])
          GoRoute(
            path: path,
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

  testWidgets('accueil libre : oui', (tester) async {
    final context = await pumpAt(tester, '/home');
    expect(shellCanPresentWheel(context, onShell: true), isTrue);
  });

  testWidgets('onglet Suivi : jamais sur la caméra, oui sur l\'écran de '
      'succès d\'une livraison', (tester) async {
    final context = await pumpAt(tester, '/tracking');
    expect(shellCanPresentWheel(context, onShell: true), isFalse);
    expect(shellCanPresentWheel(context, onShell: false), isTrue);
  });

  testWidgets('confirmation de remise en attente : non, même sur une sortie '
      'où sa fenêtre s\'efface', (tester) async {
    final gate = MockPendingConfirmationBloc();
    when(() => gate.state).thenReturn(
      PendingConfirmationState(
        availability: PendingAvailability.available,
        items: [fakePending()],
        screen: SinglePendingScreen(fakePending()),
      ),
    );
    getIt.registerSingleton<PendingConfirmationBloc>(gate);
    final context = await pumpAt(tester, '/messages');
    expect(shellCanPresentWheel(context, onShell: true), isFalse);
  });
}
