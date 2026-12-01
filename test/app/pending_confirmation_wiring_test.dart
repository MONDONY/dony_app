import 'dart:async';

import 'package:dony/app/deep_link_gate.dart';
import 'package:dony/app/system_back_dispatcher.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_state.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_screen.dart';
import 'package:dony/features/handover_confirmation/data/models/pending_confirmation.dart';
import 'package:dony/features/handover_confirmation/presentation/pending_confirmation_gate.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

const _item = PendingConfirmation(
  declarationId: 'd1',
  kind: PendingConfirmationKind.confirmDelivery,
  bidId: 'b1',
);

const _blocking = PendingConfirmationState(
  availability: PendingAvailability.available,
  items: [_item],
  screen: SinglePendingScreen(_item),
);

void main() {
  late GoRouter router;
  late List<MethodCall> calls;

  Future<void> pumpApp(WidgetTester tester) async {
    calls = [];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        calls.add(call);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    Widget page(String name) => Scaffold(body: Text(name));
    router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(path: '/home', builder: (_, _) => page('home')),
        GoRoute(path: '/bids/:id', builder: (_, _) => page('colis')),
        GoRoute(
          path: '/conversations/:id',
          builder: (_, _) => page('conversation'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        routerDelegate: router.routerDelegate,
        routeInformationParser: router.routeInformationParser,
        routeInformationProvider: router.routeInformationProvider,
        // Même branchement que `app.dart`.
        backButtonDispatcher: SystemBackDispatcher.forRouter(
          router,
          isLocked: () =>
              shouldShowPendingGate(_blocking, topRouteLocation(router)),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('retour_android_bloque_quand_la_fenetre_est_visible', (
    tester,
  ) async {
    await pumpApp(tester);
    unawaited(router.push('/bids/b1'));
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('colis'), findsOneWidget, reason: 'rien dépilé dessous');
    expect(calls.map((c) => c.method), contains('SystemNavigator.pop'));
  });

  testWidgets('retour_android_libre_dans_la_conversation', (tester) async {
    await pumpApp(tester);
    unawaited(router.push('/conversations/c1'));
    await tester.pumpAndSettle();
    expect(find.text('conversation'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('home'), findsOneWidget);
    expect(calls.map((c) => c.method), isNot(contains('SystemNavigator.pop')));
  });
}
