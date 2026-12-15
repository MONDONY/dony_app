import 'dart:async';

import 'package:dony/features/matching/presentation/negotiation_thread_navigation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

/// Recette du 15/12 (E3) : « Voir les propositions » du chat empilait un
/// second fil sur le premier, resté ouvert dessous avec Accepter /
/// Contre-proposer / Refuser après l'accord.
void main() {
  late GoRouter router;

  /// Écran témoin : un bouton par geste, pour piloter la pile comme le chat
  /// et le fil le font.
  Widget page(String label, {List<Widget> actions = const []}) =>
      Scaffold(body: Column(children: [Text(label), ...actions]));

  Future<void> pump(WidgetTester tester) async {
    router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(path: '/', builder: (_, _) => page('Messages')),
        GoRoute(
          path: '/bids/:bidId/negotiation',
          builder: (_, state) => page('Fil ${state.pathParameters['bidId']}'),
        ),
        GoRoute(
          path: '/bids/:bidId',
          builder: (_, state) => page('Fiche ${state.pathParameters['bidId']}'),
        ),
        GoRoute(
          path: '/conversations/:id',
          builder: (_, state) => page(
            'Chat ${state.pathParameters['id']}',
            actions: [
              Builder(
                builder: (context) => TextButton(
                  onPressed: () => openBidNegotiationThread(context, 'bid1'),
                  child: const Text('Voir les propositions'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
  }

  List<String> stack() => [
    for (final m in router.routerDelegate.currentConfiguration.matches)
      m.matchedLocation,
  ];

  Future<void> push(WidgetTester tester, String location) async {
    unawaited(router.push<void>(location));
    await tester.pumpAndSettle();
  }

  Future<void> seeOffers(WidgetTester tester) async {
    await tester.tap(find.text('Voir les propositions'));
    await tester.pumpAndSettle();
  }

  testWidgets('chat ouvert par « Discuter » : revient au fil, sans second '
      'exemplaire', (tester) async {
    await pump(tester);
    await push(tester, '/bids/bid1/negotiation');
    await push(tester, '/conversations/c1');

    await seeOffers(tester);

    expect(stack(), ['/', '/bids/bid1/negotiation']);
    expect(find.text('Fil bid1'), findsOneWidget);
    expect(find.text('Chat c1'), findsNothing);
  });

  testWidgets('fil, fiche du colis puis chat : les deux écrans se referment', (
    tester,
  ) async {
    await pump(tester);
    await push(tester, '/bids/bid1/negotiation');
    await push(tester, '/bids/bid1');
    await push(tester, '/conversations/c1');

    await seeOffers(tester);

    expect(stack(), ['/', '/bids/bid1/negotiation']);
  });

  testWidgets('chat ouvert depuis Messages ou une notification : le fil '
      's ouvre', (tester) async {
    await pump(tester);
    await push(tester, '/conversations/c1');

    await seeOffers(tester);

    expect(stack(), ['/', '/conversations/c1', '/bids/bid1/negotiation']);
    expect(find.text('Fil bid1'), findsOneWidget);
  });

  testWidgets('le fil d un autre colis ne compte pas', (tester) async {
    await pump(tester);
    await push(tester, '/bids/bid2/negotiation');
    await push(tester, '/conversations/c1');

    await seeOffers(tester);

    expect(stack(), [
      '/',
      '/bids/bid2/negotiation',
      '/conversations/c1',
      '/bids/bid1/negotiation',
    ]);
  });

  testWidgets('popBackTo ne fait rien sur l écran du dessus ni hors pile', (
    tester,
  ) async {
    await pump(tester);
    await push(tester, '/conversations/c1');
    final context = tester.element(find.text('Chat c1'));

    expect(popBackTo(context, '/conversations/c1'), isFalse);
    expect(popBackTo(context, '/conversations/c2'), isFalse);
    await tester.pumpAndSettle();
    expect(stack(), ['/', '/conversations/c1']);
  });
}
