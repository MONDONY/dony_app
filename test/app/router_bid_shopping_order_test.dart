// `/bids/:bidId?action=shopping-order` (acceptation d'un achat en ligne) : on
// appelle le `builder` de la route avec un `GoRouterState` synthétique (comme
// `router_demandes_query_test.dart`) et on inspecte l'écran construit, sans
// le pumper (il tirerait ses blocs de getIt).
import 'package:dony/app/router.dart';
import 'package:dony/features/matching/presentation/screens/bid_detail_screen.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_tabs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

const _bid = '3f2504e0-4f89-41d3-9a0c-0305e82c3301';

Future<BidDetailScreen> _build(WidgetTester tester, String location) async {
  final route = appRouter.configuration.routes.whereType<GoRoute>().singleWhere(
    (r) => r.path == '/bids/:bidId',
  );
  late BuildContext ctx;
  await tester.pumpWidget(
    Builder(
      builder: (context) {
        ctx = context;
        return const SizedBox.shrink();
      },
    ),
  );
  final uri = Uri.parse(location);
  final state = GoRouterState(
    appRouter.configuration,
    uri: uri,
    matchedLocation: uri.path,
    fullPath: '/bids/:bidId',
    pathParameters: const {'bidId': _bid},
    pageKey: ValueKey(location),
  );
  return route.builder!(ctx, state) as BidDetailScreen;
}

void main() {
  testWidgets('?action=shopping-order : la fiche met en avant la commande', (
    tester,
  ) async {
    final screen = await _build(tester, '/bids/$_bid?action=shopping-order');
    expect(screen.focusShoppingOrder, isTrue);
    expect(screen.focusSupplement, isFalse);
    expect(screen.focusAmendment, isFalse);
    expect(screen.openRatingQueue, isFalse);
  });

  testWidgets('sans action, ou une autre : pas de mise en avant', (
    tester,
  ) async {
    for (final location in [
      '/bids/$_bid',
      '/bids/$_bid?action=supplement',
      '/bids/$_bid?action=rate',
    ]) {
      final screen = await _build(tester, location);
      expect(screen.focusShoppingOrder, isFalse, reason: location);
    }
  });

  testWidgets('?tab=discussion : la conversation d abord ; sinon le colis', (
    tester,
  ) async {
    final direct = await _build(tester, '/bids/$_bid?tab=discussion');
    expect(direct.initialTab, ShoppingParcelTab.discussion);
    for (final location in ['/bids/$_bid', '/bids/$_bid?tab=autre']) {
      final screen = await _build(tester, location);
      expect(screen.initialTab, ShoppingParcelTab.parcel, reason: location);
    }
  });
}
