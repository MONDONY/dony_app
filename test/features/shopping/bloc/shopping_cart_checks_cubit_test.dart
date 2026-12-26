import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/bloc/shopping_cart_checks_cubit.dart';
import 'package:dony/features/shopping/data/shopping_cart_checks_vault.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/form_draft_test_doubles.dart';
import '../../../helpers/shopping_fiche_test_helpers.dart';

class _MockAnalytics extends Mock implements AnalyticsService {}

void main() {
  late InMemoryFormDraftStorage storage;
  late ShoppingCartChecksVault vault;
  late _MockAnalytics analytics;

  setUp(() {
    storage = InMemoryFormDraftStorage();
    vault = ShoppingCartChecksVault(storage: storage, currentUid: () => 'awa');
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
  });

  BidModel bid({String id = 'bid-shop-1'}) => shoppingTestBid(
    id: id,
    shopping: shoppingTestView(
      items: [
        shoppingTestItem(id: 'robe', name: 'Robe longue'),
        shoppingTestItem(id: '', position: 1, name: 'Baskets'),
      ],
    ),
  );

  ShoppingCartChecksCubit cubit() {
    final c = ShoppingCartChecksCubit(vault, analytics);
    addTearDown(c.close);
    return c;
  }

  test(
    '« 1 sur 2 » puis tout est dans le panier : la liste se replie',
    () async {
      final c = cubit();
      await c.start(bid());
      expect(c.state.total, 2);
      expect((c.state.done, c.state.collapsed), (0, false));
      c.toggle('robe');
      expect(
        (c.state.done, c.state.allDone, c.state.collapsed),
        (1, false, false),
      );
      // Article servi sans identifiant : repéré par sa place.
      c.toggle('position-1');
      expect((c.state.allDone, c.state.collapsed), (true, true));
      // Décocher rouvre la liste : il reste quelque chose à faire.
      c.toggle('robe');
      expect((c.state.done, c.state.collapsed), (1, false));
    },
  );

  test(
    'l app fermée puis rouverte : les cases cochées le sont toujours',
    () async {
      final first = cubit();
      await first.start(bid());
      first.toggle('robe');
      await Future<void>.delayed(Duration.zero);
      final second = cubit();
      await second.start(bid());
      expect(second.state.checked, {'robe'});
      expect(second.state.collapsed, isFalse);
    },
  );

  test('tout coché à la visite d avant : repliée dès l ouverture', () async {
    await vault.write('bid-shop-1', {'robe', 'position-1', 'retiré'});
    final c = cubit();
    await c.start(bid());
    expect((c.state.done, c.state.allDone, c.state.collapsed), (2, true, true));
  });

  test('une case touchée pendant la relecture l emporte sur ce qui était '
      'gardé', () async {
    await vault.write('bid-shop-1', {'robe', 'position-1'});
    final c = cubit();
    final reading = c.start(bid());
    c.toggle('robe');
    await reading;
    expect(c.state.checked, {'robe'});
  });

  test('un autre colis repart de ses propres cases', () async {
    final c = cubit();
    await c.start(bid());
    c.toggle('robe');
    await c.start(bid(id: 'bid-2'));
    expect(c.state.checked, isEmpty);
  });

  test(
    'mesures : des nombres et la boutique, jamais un nom d article',
    () async {
      final c = cubit();
      await c.start(bid());
      c
        ..toggle('robe')
        ..opened(fold: true);
      expect(c.state.collapsed, isTrue);
      final checked = verify(
        () => analytics.logEvent(
          AnalyticsEvents.shoppingCartItemChecked,
          properties: captureAny(named: 'properties'),
        ),
      ).captured.single;
      expect(checked, {
        'merchant': 'zara',
        'checked': true,
        'done': 1,
        'total': 2,
      });
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.shoppingCartItemOpened,
          properties: {'merchant': 'zara'},
        ),
      ).called(1);
    },
  );
}
