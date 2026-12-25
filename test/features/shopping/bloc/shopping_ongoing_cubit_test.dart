import 'dart:async';

import 'package:dio/dio.dart';
import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/di/envois_refresh_notifier.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/shopping/bloc/shopping_ongoing_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/shopping_fiche_test_helpers.dart';

class _MockBidRepository extends Mock implements BidRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

/// Colis de la liste `GET /bids/me` : jamais d'adresse.
BidModel _listed(
  String id, {
  String status = 'ACCEPTED',
  bool ordered = false,
}) => shoppingTestBid(
  id: id,
  status: status,
  shopping: shoppingTestView(
    receptionAddress: null,
    orders: ordered ? [shoppingTestOrder()] : const [],
    items: [shoppingTestItem(productUrl: 'https://boutique.example/p/9')],
  ),
);

/// Fiche du même colis (`GET /bids/{id}`) : l'adresse du voyageur y est.
BidModel _detail(
  String id, {
  String status = 'ACCEPTED',
  bool ordered = false,
}) => shoppingTestBid(
  id: id,
  status: status,
  shopping: shoppingTestView(
    orders: ordered ? [shoppingTestOrder()] : const [],
  ),
);

List<String> _ids(List<BidModel> bids) => [for (final b in bids) b.id];

void main() {
  late _MockBidRepository bids;
  late _MockAnalytics analytics;
  late EnvoisRefreshNotifier signal;

  /// Session d'un vrai compte (faux : visiteur ou déconnecté).
  late bool realSession;

  /// Toutes les mesures émises, dans l'ordre : leur nom et leurs propriétés.
  late List<Map<String, Object>> events;

  setUp(() {
    bids = _MockBidRepository();
    analytics = _MockAnalytics();
    signal = EnvoisRefreshNotifier();
    realSession = true;
    events = [];
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((call) async {
      events.add({
        'event': call.positionalArguments.single as String,
        ...?call.namedArguments[#properties] as Map<String, Object>?,
      });
    });
    setShoppingConfig(const ShoppingConfig(enabled: true));
    // Compte dans la liste du drapeau PostHog `shopping-achat-en-ligne`.
    setShoppingAccountFlag(true);
  });

  tearDown(resetShoppingFlagForTest);

  ShoppingOngoingCubit cubit() {
    final c = ShoppingOngoingCubit(
      bids,
      analytics,
      hasRealSession: () => realSession,
      refreshSignal: signal,
    );
    addTearDown(() async {
      if (!c.isClosed) await c.close();
    });
    return c;
  }

  Future<List<BidModel>> listCall() => bids.getMyBidsFiltered(
    statuses: any(named: 'statuses'),
    includeNegotiating: any(named: 'includeNegotiating'),
    maxPages: any(named: 'maxPages'),
  );

  void list(List<BidModel> parcels) =>
      when(listCall).thenAnswer((_) async => parcels);

  void detail(BidModel bid) =>
      when(() => bids.getBidById(bid.id)).thenAnswer((_) async => bid);

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  Map<String, Object> failed(String code) => {
    'event': AnalyticsEvents.shoppingOngoingFailed,
    'error_code': code,
  };

  Map<String, Object> shown({
    int selection = 0,
    int toOrder = 0,
    int toPay = 0,
    int inDiscussion = 0,
  }) => {
    'event': AnalyticsEvents.shoppingOngoingShown,
    'selection_items': selection,
    'to_order': toOrder,
    'to_pay': toPay,
    'in_discussion': inDiscussion,
  };

  test('one call reads what is under way, then each parcel is in its '
      'list', () async {
    list([
      _listed('order'),
      _listed('pay', status: 'AWAITING_PAYMENT'),
      _listed('talk', status: 'NEGOTIATING'),
      _listed('done', ordered: true),
    ]);
    final c = cubit();
    expect(c.state.loaded, isFalse);
    expect(c.state.isEmpty, isTrue);

    await c.load();

    expect(c.state.loaded, isTrue);
    expect(c.state.isEmpty, isFalse);
    expect(_ids(c.state.toOrder), ['order']);
    expect(_ids(c.state.toPay), ['pay']);
    expect(_ids(c.state.inDiscussion), ['talk']);
    verify(
      () => bids.getMyBidsFiltered(
        statuses: {'ACCEPTED', 'AWAITING_PAYMENT', 'PENDING'},
        includeNegotiating: true,
        maxPages: 2,
      ),
    ).called(1);
    verifyNoMoreInteractions(bids);
    expect(events, isEmpty);
  });

  group('guest or flag off: no call, nothing shown', () {
    for (final (name, arrange) in [
      ('guest', () => realSession = false),
      ('flag off', resetShoppingFlagForTest),
      // Back allumé, compte hors de la liste du drapeau PostHog.
      ('account not in the PostHog flag', () => setShoppingAccountFlag(false)),
    ]) {
      test(name, () async {
        arrange();
        final c = cubit();
        final states = <ShoppingOngoingState>[];
        final sub = c.stream.listen(states.add);
        expect(c.available, isFalse);

        await c.load();
        await c.refresh();
        await c.refresh(changedBidId: 'a');
        signal.requestRefresh();
        await settle();
        c.shown(selectionItems: 3);

        verifyNever(listCall);
        verifyNever(() => bids.getBidById(any()));
        expect(states, isEmpty);
        expect(c.state.loaded, isFalse);
        expect(events, isEmpty);
        await sub.cancel();
      });
    }

    test('signed out with a list on screen: the list is emptied, nothing is '
        'read', () async {
      list([_listed('a')]);
      final c = cubit();
      await c.load();
      clearInteractions(bids);

      realSession = false;
      await c.refresh(changedBidId: 'a');

      expect(c.state, const ShoppingOngoingState());
      verifyNever(listCall);
      verifyNever(() => bids.getBidById(any()));
    });

    test('signed out during the read: its answer never enters the '
        'state', () async {
      final slow = Completer<List<BidModel>>();
      when(listCall).thenAnswer((_) => slow.future);
      final c = cubit();
      final reading = c.load();
      realSession = false;
      slow.complete([_listed('a')]);
      await reading;

      expect(c.state, const ShoppingOngoingState());
    });
  });

  group('failed read', () {
    test('a failed read keeps the last list and is measured once', () async {
      list([_listed('a')]);
      final c = cubit();
      await c.load();
      final before = c.state;

      when(listCall).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: '/bids/me'),
          error: const OfflineException(),
        ),
      );
      await c.refresh();

      expect(identical(c.state, before), isTrue);
      expect(events, [failed('OFFLINE')]);
    });

    test('first read: nothing shown, code unknown without a code', () async {
      when(listCall).thenThrow(StateError('illisible'));
      final c = cubit();
      await c.load();

      expect(c.state, const ShoppingOngoingState());
      expect(events, [failed('unknown')]);
    });

    test('detail unreadable: the parcel stays, the list is still read; both '
        'down is one failure', () async {
      list([_listed('a')]);
      final c = cubit();
      await c.load();

      when(() => bids.getBidById('a')).thenThrow(const OfflineException());
      await c.refresh(changedBidId: 'a');
      expect(_ids(c.state.toOrder), ['a']);
      expect(events, [failed('OFFLINE')]);

      events.clear();
      when(listCall).thenThrow(const OfflineException());
      await c.refresh(changedBidId: 'a');
      expect(_ids(c.state.toOrder), ['a']);
      expect(events, hasLength(1));
    });

    test('detail unreadable: the parcel is read again next time, so an order '
        'is not missed', () async {
      list([_listed('a')]);
      final c = cubit();
      await c.load();
      when(() => bids.getBidById('a')).thenThrow(const OfflineException());
      await c.refresh(changedBidId: 'a');
      expect(_ids(c.state.toOrder), ['a']);

      // Réseau revenu : n'importe quelle lecture rattrape la fiche, même si
      // la liste du back est encore l'ancienne.
      detail(_detail('a', ordered: true));
      signal.requestRefresh();
      await settle();
      expect(_ids(c.state.toOrder), isEmpty);

      // Lue, elle n'est plus redemandée.
      clearInteractions(bids);
      await c.refresh();
      verifyNever(() => bids.getBidById(any()));
    });

    test('the next read works again after a failure', () async {
      when(listCall).thenThrow(const OfflineException());
      final c = cubit();
      await c.load();
      list([_listed('a')]);
      await c.refresh();
      expect(_ids(c.state.toOrder), ['a']);
    });
  });

  group('back from the shop', () {
    test('a parcel ordered on the site leaves the list even if the list is '
        'stale', () async {
      list([_listed('a'), _listed('b')]);
      detail(_detail('a', ordered: true));
      final c = cubit();
      await c.load();

      await c.refresh(changedBidId: 'a');
      expect(_ids(c.state.toOrder), ['b']);

      // Signal pendant que le back sert encore son ancienne liste (cache de
      // 8 s) : le colis commandé ne revient pas.
      signal.requestRefresh();
      await settle();
      expect(_ids(c.state.toOrder), ['b']);
      expect(events, isEmpty);
    });

    test('it leaves even if the list cannot be read', () async {
      list([_listed('a'), _listed('b')]);
      detail(_detail('a', ordered: true));
      final c = cubit();
      await c.load();

      when(listCall).thenThrow(const OfflineException());
      await c.refresh(changedBidId: 'a');
      expect(_ids(c.state.toOrder), ['b']);
    });

    test('404 on the parcel: it leaves, and this is not a failure', () async {
      list([_listed('a'), _listed('b')]);
      when(() => bids.getBidById('a')).thenThrow(const NotFoundException());
      final c = cubit();
      await c.load();
      await c.refresh(changedBidId: 'a');

      expect(_ids(c.state.toOrder), ['b']);
      expect(events, isEmpty);
    });

    test('nothing ordered: the parcel stays', () async {
      list([_listed('a')]);
      detail(_detail('a'));
      final c = cubit();
      await c.load();
      await c.refresh(changedBidId: 'a');

      expect(_ids(c.state.toOrder), ['a']);
      verify(() => bids.getBidById('a')).called(1);
    });

    test('order removed afterwards: the parcel comes back', () async {
      list([_listed('a')]);
      detail(_detail('a', ordered: true));
      final c = cubit();
      await c.load();
      await c.refresh(changedBidId: 'a');
      expect(c.state.toOrder, isEmpty);

      detail(_detail('a'));
      await c.refresh(changedBidId: 'a');
      expect(_ids(c.state.toOrder), ['a']);
    });

    test('once the list has caught up, it decides again', () async {
      list([_listed('a')]);
      detail(_detail('a', ordered: true));
      final c = cubit();
      await c.load();
      await c.refresh(changedBidId: 'a');

      list([_listed('a', ordered: true)]);
      await c.refresh();
      expect(c.state.toOrder, isEmpty);

      // Commande retirée depuis la fiche : la liste le dit, elle est crue.
      list([_listed('a')]);
      await c.refresh();
      expect(_ids(c.state.toOrder), ['a']);
    });

    test('transport paid between the two reads: a parcel not accepted yet on '
        'its page is never hidden', () async {
      list([_listed('a')]);
      detail(_detail('a', status: 'AWAITING_PAYMENT'));
      final c = cubit();
      await c.refresh(changedBidId: 'a');

      expect(_ids(c.state.toOrder), ['a']);
    });
  });

  group('refresh signal reloads, and only one read runs at a time', () {
    test('the signal reads again', () async {
      list(const []);
      final c = cubit();
      await c.load();
      list([_listed('a')]);
      signal.requestRefresh();
      await settle();

      expect(_ids(c.state.toOrder), ['a']);
      verify(listCall).called(2);
    });

    test('requests during a read start a single one at the end, with every '
        'changed parcel', () async {
      var running = 0;
      var mostAtOnce = 0;
      final gates = <Completer<void>>[];
      Future<T> guarded<T>(T value) async {
        running++;
        if (running > mostAtOnce) mostAtOnce = running;
        final gate = Completer<void>();
        gates.add(gate);
        await gate.future;
        running--;
        return value;
      }

      when(
        listCall,
      ).thenAnswer((_) => guarded([_listed('a'), _listed('b'), _listed('c')]));
      when(
        () => bids.getBidById('a'),
      ).thenAnswer((_) => guarded(_detail('a', ordered: true)));
      when(
        () => bids.getBidById('b'),
      ).thenAnswer((_) => guarded(_detail('b', ordered: true)));

      final c = cubit();
      final all = Future.wait([
        c.load(),
        c.refresh(changedBidId: 'a'),
        c.refresh(changedBidId: 'b'),
        c.refresh(changedBidId: 'a'),
        c.refresh(),
      ]);
      signal.requestRefresh();
      for (var i = 0; i < gates.length; i++) {
        gates[i].complete();
        await settle();
      }
      await all;

      // Première liste, puis une seule reprise : deux fiches, une liste.
      expect(gates, hasLength(4));
      expect(mostAtOnce, 1);
      verify(listCall).called(2);
      verify(() => bids.getBidById('a')).called(1);
      verify(() => bids.getBidById('b')).called(1);
      expect(_ids(c.state.toOrder), ['c']);
    });

    test('closed: deaf to the signal, and a read under way emits '
        'nothing', () async {
      final slow = Completer<List<BidModel>>();
      when(listCall).thenAnswer((_) => slow.future);
      final c = cubit();
      final reading = c.load();
      await c.close();
      // ignore: invalid_use_of_protected_member
      expect(signal.hasListeners, isFalse);

      slow.complete([_listed('a')]);
      await reading;
      signal.requestRefresh();
      await c.load();
      await c.refresh(changedBidId: 'a');
      c.shown(selectionItems: 1);
      c.tapped(ShoppingOngoingAction.order);

      expect(c.state, const ShoppingOngoingState());
      verify(listCall).called(1);
      verifyNever(() => bids.getBidById(any()));
      expect(events, isEmpty);
    });
  });

  group('measures', () {
    test('shown: counters, once per screen', () async {
      list([
        _listed('a'),
        _listed('b'),
        _listed('pay', status: 'AWAITING_PAYMENT'),
        _listed('talk', status: 'PENDING'),
      ]);
      final c = cubit();
      await c.load();
      c
        ..shown(selectionItems: 3)
        ..shown(selectionItems: 1);

      expect(events, [
        shown(selection: 3, toOrder: 2, toPay: 1, inDiscussion: 1),
      ]);
    });

    test('nothing on screen: not measured; later, it is', () async {
      list(const []);
      final c = cubit();
      await c.load();
      c.shown(selectionItems: 0);
      expect(events, isEmpty);

      list([_listed('a')]);
      await c.refresh();
      c.shown(selectionItems: 0);
      expect(events, [shown(toOrder: 1)]);
    });

    test('selection shown before the first answer: measured after it, with '
        'the parcels', () async {
      list([_listed('a')]);
      final c = cubit();
      final reading = c.load();
      c.shown(selectionItems: 2);
      expect(events, isEmpty);
      await reading;

      expect(events, [shown(selection: 2, toOrder: 1)]);
    });

    test('selection shown, parcels unreadable: still measured', () async {
      when(listCall).thenThrow(const OfflineException());
      final c = cubit();
      final reading = c.load();
      c.shown(selectionItems: 2);
      await reading;

      expect(events, [failed('OFFLINE'), shown(selection: 2)]);
    });

    test('tapped: action and shop code only', () {
      final c = cubit()
        ..tapped(ShoppingOngoingAction.order, merchantCode: 'zara')
        ..tapped(ShoppingOngoingAction.order, merchantCode: 'decathlon')
        ..tapped(ShoppingOngoingAction.parcel)
        ..tapped(
          ShoppingOngoingAction.resume,
          merchantCode: 'https://boutique.example/?token=abc',
        )
        ..tapped(ShoppingOngoingAction.edit, merchantCode: 'Chez Awa Diop')
        ..tapped(ShoppingOngoingAction.pay)
        ..tapped(ShoppingOngoingAction.thread);

      expect(c.state, const ShoppingOngoingState());
      const event = AnalyticsEvents.shoppingOngoingTapped;
      expect(events, [
        {'event': event, 'action': 'order', 'merchant': 'zara'},
        {'event': event, 'action': 'order', 'merchant': 'decathlon'},
        {'event': event, 'action': 'parcel'},
        {'event': event, 'action': 'resume'},
        {'event': event, 'action': 'edit'},
        {'event': event, 'action': 'pay'},
        {'event': event, 'action': 'thread'},
      ]);
    });
  });

  test(
    'state and events never carry a name, an address or an amount',
    () async {
      list([
        _listed('bid-secret-a'),
        _listed('bid-secret-b'),
        _listed('bid-secret-c', status: 'AWAITING_PAYMENT'),
      ]);
      detail(_detail('bid-secret-a'));
      detail(_detail('bid-secret-b', ordered: true));
      final c = cubit();
      final states = <ShoppingOngoingState>[];
      final sub = c.stream.listen(states.add);
      await c.load();
      await c.refresh(changedBidId: 'bid-secret-a');
      await c.refresh(changedBidId: 'bid-secret-b');
      c
        ..shown(selectionItems: 2)
        ..tapped(ShoppingOngoingAction.order, merchantCode: 'zara');
      when(listCall).thenThrow(
        const ServerException('24 rue des Pyrénées, Moussa Koné, 79.9'),
      );
      await c.refresh();
      await settle();
      await sub.cancel();

      // La fiche relue porte l'adresse : elle n'entre jamais dans l'état.
      expect(states, isNotEmpty);
      for (final state in states) {
        for (final bid in [
          ...state.toOrder,
          ...state.toPay,
          ...state.inDiscussion,
        ]) {
          expect(bid.shopping!.receptionAddress, isNull);
        }
      }
      expect(
        c.state.toString(),
        'ShoppingOngoingState(loaded: true, toOrder: 1, toPay: 1, '
        'inDiscussion: 0)',
      );

      expect(events.map((e) => e['event']), [
        AnalyticsEvents.shoppingOngoingShown,
        AnalyticsEvents.shoppingOngoingTapped,
        AnalyticsEvents.shoppingOngoingFailed,
      ]);
      final written = '${states.join()} ${c.state} $events';
      for (final secret in [
        'bid-secret',
        'Moussa',
        'Awa',
        'Pyrénées',
        'Paris',
        'Robe',
        'https',
        'boutique.example',
        '79.9',
        '49.9',
      ]) {
        expect(written, isNot(contains(secret)), reason: secret);
      }
    },
  );
}
