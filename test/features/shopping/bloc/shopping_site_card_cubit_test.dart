import 'dart:async';

import 'package:dio/dio.dart';
import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/shopping/bloc/shopping_site_card_cubit.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/shopping_fiche_test_helpers.dart';

class _MockBidRepository extends Mock implements BidRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

/// Colis de la liste `GET /bids/me` : jamais d'adresse (le back ne la sert
/// que sur la fiche d'un colis).
BidModel _listed(
  String id, {
  String merchantName = 'Zara',
  String? merchantCode = 'zara',
  String status = 'ACCEPTED',
  ShoppingState state = ShoppingState.consented,
  bool ordered = false,
  String parcelKind = 'SHOPPING',
  String travelerName = 'Moussa Koné',
}) => shoppingTestBid(
  id: id,
  status: status,
  parcelKind: parcelKind,
  travelerName: travelerName,
  shopping: shoppingTestView(
    state: state,
    merchantName: merchantName,
    merchantCode: merchantCode,
    receptionAddress: null,
    orders: ordered ? [shoppingTestOrder()] : const [],
  ),
);

/// Fiche du même colis relue par `GET /bids/{id}` : l'adresse y est.
BidModel _detail(
  String id, {
  bool ordered = false,
  ShoppingState state = ShoppingState.consented,
  bool withAddress = true,
  String merchantName = 'Zara',
  String? merchantCode = 'zara',
}) => shoppingTestBid(
  id: id,
  shopping: shoppingTestView(
    state: state,
    merchantName: merchantName,
    merchantCode: merchantCode,
    receptionAddress: withAddress ? shoppingTestAddress : null,
    orders: ordered ? [shoppingTestOrder()] : const [],
  ),
);

void main() {
  late _MockBidRepository bids;
  late _MockAnalytics analytics;

  setUp(() {
    bids = _MockBidRepository();
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    setShoppingConfig(const ShoppingConfig(enabled: true));
  });

  tearDown(resetShoppingFlagForTest);

  ShoppingSiteCardCubit cubit() => ShoppingSiteCardCubit(bids, analytics);

  void list(List<BidModel> parcels) => when(
    () => bids.getMyBidsFiltered(statuses: any(named: 'statuses')),
  ).thenAnswer((_) async => parcels);

  void detail(BidModel bid) =>
      when(() => bids.getBidById(bid.id)).thenAnswer((_) async => bid);

  List<Map<String, Object>> emitted(String event) => verify(
    () =>
        analytics.logEvent(event, properties: captureAny(named: 'properties')),
  ).captured.cast<Map<String, Object>>();

  /// États émis par [c] pendant [action].
  Future<List<ShoppingSiteCardState>> record(
    ShoppingSiteCardCubit c,
    Future<void> Function() action,
  ) async {
    final states = <ShoppingSiteCardState>[];
    final sub = c.stream.listen(states.add);
    await action();
    await Future<void>.delayed(Duration.zero);
    await sub.cancel();
    return states;
  }

  group('trois états', () {
    test('aucun colis : état 1, aucune fiche relue', () async {
      list(const []);
      final c = cubit();
      await c.load();

      expect(c.state.view, ShoppingSiteCardView.none);
      expect(c.state.number, 1);
      verify(() => bids.getMyBidsFiltered(statuses: {'ACCEPTED'})).called(1);
      verifyNever(() => bids.getBidById(any()));
      expect(emitted(AnalyticsEvents.shoppingSiteCardState), [
        {'state': 1, 'count': 0},
      ]);
    });

    test('un colis accepté sans commande : état 2 avec la fiche relue par '
        'GET /bids/{id}, jamais l adresse de la liste', () async {
      list([_listed('a')]);
      detail(_detail('a'));
      final c = cubit();
      await c.load();

      expect(c.state.view, ShoppingSiteCardView.single);
      expect(c.state.number, 2);
      verify(() => bids.getBidById('a')).called(1);
      // L'adresse vient de la fiche relue, la liste n'en a pas.
      expect(c.state.parcels.single.shopping!.receptionAddress, isNull);
      expect(c.state.selected!.shopping!.receptionAddress, shoppingTestAddress);
      expect(emitted(AnalyticsEvents.shoppingSiteCardState), [
        {'state': 2, 'count': 1},
      ]);
    });

    test(
      'deux colis : état 3, aucun choisi d office, aucune adresse lue',
      () async {
        list([_listed('a'), _listed('b', merchantName: 'Amazon')]);
        final c = cubit();
        await c.load();

        expect(c.state.view, ShoppingSiteCardView.many);
        expect(c.state.number, 3);
        expect(c.state.parcels.map((b) => b.id), ['a', 'b']);
        expect(c.state.selectedId, isNull);
        expect(c.state.selected, isNull);
        verifyNever(() => bids.getBidById(any()));
        expect(emitted(AnalyticsEvents.shoppingSiteCardState), [
          {'state': 3, 'count': 2},
        ]);
      },
    );

    test('état 3 : choisir un colis relit sa fiche, et seulement la '
        'sienne', () async {
      list([_listed('a'), _listed('b')]);
      detail(_detail('b'));
      final c = cubit();
      await c.load();
      await c.select('b');

      expect(c.state.view, ShoppingSiteCardView.many);
      expect(c.state.selectedId, 'b');
      expect(c.state.selected!.id, 'b');
      verify(() => bids.getBidById('b')).called(1);
      verifyNever(() => bids.getBidById('a'));
    });

    test('état 3 : un colis absent de la liste ne se choisit pas', () async {
      list([_listed('a'), _listed('b')]);
      final c = cubit();
      await c.load();
      await c.select('z');

      expect(c.state.selectedId, isNull);
      verifyNever(() => bids.getBidById(any()));
    });

    test('état 3 : choix changé pendant la lecture, seule la dernière fiche '
        'reste', () async {
      list([_listed('a'), _listed('b')]);
      final slow = Completer<BidModel>();
      when(() => bids.getBidById('a')).thenAnswer((_) => slow.future);
      detail(_detail('b'));
      final c = cubit();
      await c.load();
      final first = c.select('a');
      await c.select('b');
      slow.complete(_detail('a'));
      await first;

      expect(c.state.selectedId, 'b');
      expect(c.state.selected!.id, 'b');
    });
  });

  group('colis jamais proposés', () {
    final excluded = <String, BidModel>{
      'avec une commande': _listed('x', ordered: true),
      'reçu par le voyageur': _listed('x', state: ShoppingState.received),
      'problème signalé': _listed('x', state: ShoppingState.problem),
      'reporté': _listed('x', state: ShoppingState.deferred),
      'reçu puis reporté': _listed('x', state: ShoppingState.receivedDeferred),
      'colis ordinaire': _listed('x', parcelKind: 'STANDARD'),
      'pas encore accepté': _listed('x', status: 'PENDING'),
    };
    for (final MapEntry(key: name, value: bid) in excluded.entries) {
      test('$name : état 1', () async {
        list([bid]);
        final c = cubit();
        await c.load();
        expect(c.state.view, ShoppingSiteCardView.none);
        verifyNever(() => bids.getBidById(any()));
      });
    }

    test('colis ordinaire sans bloc shopping : jamais proposé', () async {
      list([shoppingTestBid(parcelKind: 'STANDARD', withShopping: false)]);
      final c = cubit();
      await c.load();
      expect(c.state.view, ShoppingSiteCardView.none);
    });

    test(
      'fiche relue déjà commandée (autre appareil) : écartée, état 1',
      () async {
        list([_listed('a')]);
        detail(_detail('a', ordered: true));
        final c = cubit();
        await c.load();
        expect(c.state.view, ShoppingSiteCardView.none);
        expect(c.state.selected, isNull);
      },
    );

    test('fiche relue sans adresse : écartée, état 1', () async {
      list([_listed('a')]);
      detail(_detail('a', withAddress: false));
      final c = cubit();
      await c.load();
      expect(c.state.view, ShoppingSiteCardView.none);
    });

    test('fiche relue d un autre colis : écartée', () async {
      list([_listed('a')]);
      when(
        () => bids.getBidById('a'),
      ).thenAnswer((_) async => _detail('autre'));
      final c = cubit();
      await c.load();
      expect(c.state.view, ShoppingSiteCardView.none);
    });
  });

  group('erreurs : état 1 sans message', () {
    test('liste en erreur réseau', () async {
      when(
        () => bids.getMyBidsFiltered(statuses: any(named: 'statuses')),
      ).thenThrow(const NetworkException('hors ligne'));
      final c = cubit();
      await c.load();
      expect(c.state.view, ShoppingSiteCardView.none);
    });

    test('liste en 404', () async {
      when(
        () => bids.getMyBidsFiltered(statuses: any(named: 'statuses')),
      ).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: '/bids/me'),
          response: Response(
            requestOptions: RequestOptions(path: '/bids/me'),
            statusCode: 404,
          ),
        ),
      );
      final c = cubit();
      await c.load();
      expect(c.state.view, ShoppingSiteCardView.none);
    });

    test('fiche en 404 : état 1', () async {
      list([_listed('a')]);
      when(() => bids.getBidById('a')).thenThrow(const NotFoundException());
      final c = cubit();
      await c.load();
      expect(c.state.view, ShoppingSiteCardView.none);
    });

    test('état 3 : fiche choisie illisible, le colis sort du choix', () async {
      list([_listed('a'), _listed('b'), _listed('c')]);
      when(
        () => bids.getBidById('a'),
      ).thenThrow(const NetworkException('hors ligne'));
      final c = cubit();
      await c.load();
      await c.select('a');
      expect(c.state.view, ShoppingSiteCardView.many);
      expect(c.state.parcels.map((b) => b.id), ['b', 'c']);
      expect(c.state.selectedId, isNull);
    });
  });

  test('drapeau éteint : état 1, aucune lecture', () async {
    resetShoppingFlagForTest();
    final c = cubit();
    await c.load(bidId: 'a');
    expect(c.state.view, ShoppingSiteCardView.none);
    verifyNever(() => bids.getMyBidsFiltered(statuses: any(named: 'statuses')));
    verifyNever(() => bids.getBidById(any()));
  });

  test('une seule lecture de la liste, même appelé deux fois', () async {
    list(const []);
    final c = cubit();
    await c.load();
    await c.load();
    verify(
      () => bids.getMyBidsFiltered(statuses: any(named: 'statuses')),
    ).called(1);
  });

  group('bidId d argument', () {
    test('pendant la lecture : un colis est attendu', () async {
      final pending = Completer<List<BidModel>>();
      when(
        () => bids.getMyBidsFiltered(statuses: any(named: 'statuses')),
      ).thenAnswer((_) => pending.future);
      final c = cubit();
      final loading = c.load(bidId: 'b');
      await Future<void>.delayed(Duration.zero);
      expect(c.state.view, ShoppingSiteCardView.loading);
      expect(c.state.expectParcel, isTrue);
      pending.complete(const []);
      await loading;
    });

    test('présélectionne le colis parmi plusieurs', () async {
      list([_listed('a'), _listed('b')]);
      detail(_detail('b'));
      final c = cubit();
      await c.load(bidId: 'b');

      expect(c.state.view, ShoppingSiteCardView.many);
      expect(c.state.selectedId, 'b');
      expect(c.state.selected!.id, 'b');
      verifyNever(() => bids.getBidById('a'));
    });

    test('colis qui n attend plus de commande : ignoré', () async {
      list([_listed('a'), _listed('b')]);
      final c = cubit();
      await c.load(bidId: 'commande');
      expect(c.state.view, ShoppingSiteCardView.many);
      expect(c.state.selectedId, isNull);
    });
  });

  group('commande enregistrée', () {
    test('état 2 : repasse à l état 1 sans relire la liste ni passer par '
        'un chargement', () async {
      list([_listed('a')]);
      detail(_detail('a'));
      final c = cubit();
      await c.load();
      final opened = c.beginOrder();
      expect(opened!.id, 'a');

      final states = await record(
        c,
        () => c.orderFinished(_detail('a', ordered: true)),
      );

      expect(c.state.view, ShoppingSiteCardView.none);
      expect(c.state.ordering, isFalse);
      expect(
        states.map((s) => s.view),
        isNot(contains(ShoppingSiteCardView.loading)),
      );
      verify(
        () => bids.getMyBidsFiltered(statuses: any(named: 'statuses')),
      ).called(1);
    });

    test(
      'état 3 à deux colis : passe au suivant (état 2) sans clignoter',
      () async {
        list([_listed('a'), _listed('b')]);
        detail(_detail('a'));
        detail(_detail('b'));
        final c = cubit();
        await c.load(bidId: 'a');
        c.beginOrder();

        final states = await record(
          c,
          () => c.orderFinished(_detail('a', ordered: true)),
        );

        expect(c.state.view, ShoppingSiteCardView.single);
        expect(c.state.selected!.id, 'b');
        // Un seul changement visible : du colis commandé au suivant, sans
        // état 1 ni chargement entre les deux.
        expect(states.map((s) => s.view), [ShoppingSiteCardView.single]);
        verify(
          () => bids.getMyBidsFiltered(statuses: any(named: 'statuses')),
        ).called(1);
      },
    );

    test('état 3 à trois colis : reste au choix, sans le colis '
        'commandé', () async {
      list([_listed('a'), _listed('b'), _listed('c')]);
      detail(_detail('a'));
      final c = cubit();
      await c.load(bidId: 'a');
      c.beginOrder();
      await c.orderFinished(_detail('a', ordered: true));

      expect(c.state.view, ShoppingSiteCardView.many);
      expect(c.state.parcels.map((b) => b.id), ['b', 'c']);
      expect(c.state.selectedId, isNull);
    });

    test('feuille fermée sans rien enregistrer : rien ne change', () async {
      list([_listed('a')]);
      detail(_detail('a'));
      final c = cubit();
      await c.load();
      c.beginOrder();
      await c.orderFinished(null);

      expect(c.state.view, ShoppingSiteCardView.single);
      expect(c.state.ordering, isFalse);
      expect(c.beginOrder(), isNotNull);
    });

    test('double appui : une seule feuille et une seule mesure', () async {
      list([_listed('a')]);
      detail(_detail('a'));
      final c = cubit();
      await c.load();

      expect(c.beginOrder(), isNotNull);
      expect(c.beginOrder(), isNull);
      expect(c.state.ordering, isTrue);
      expect(emitted(AnalyticsEvents.shoppingOrderTappedFromSite), [
        {'merchant': 'zara', 'state': 2},
      ]);
    });

    test('état 3 sans colis choisi : pas de feuille', () async {
      list([_listed('a'), _listed('b')]);
      final c = cubit();
      await c.load();
      expect(c.beginOrder(), isNull);
      verifyNever(
        () => analytics.logEvent(
          AnalyticsEvents.shoppingOrderTappedFromSite,
          properties: any(named: 'properties'),
        ),
      );
    });
  });

  group('mesures', () {
    test(
      'état mesuré à chaque changement, jamais deux fois de suite',
      () async {
        list([_listed('a'), _listed('b')]);
        detail(_detail('a'));
        detail(_detail('b'));
        final c = cubit();
        await c.load();
        await c.select('a');
        await c.select('b');
        c.beginOrder();
        await c.orderFinished(_detail('b', ordered: true));

        expect(emitted(AnalyticsEvents.shoppingSiteCardState), [
          {'state': 3, 'count': 2},
          {'state': 2, 'count': 1},
        ]);
      },
    );

    test('boutique hors vitrine : aucun nom dans les mesures', () async {
      list([_listed('a', merchantCode: null, merchantName: 'Ma Boutique')]);
      detail(_detail('a', merchantCode: null, merchantName: 'Ma Boutique'));
      final c = cubit();
      await c.load();
      c.beginOrder();
      final props = emitted(AnalyticsEvents.shoppingOrderTappedFromSite).single;
      expect(props, {'state': 2});
    });

    test('aucune adresse, aucun nom dans les mesures', () async {
      list([_listed('a')]);
      detail(_detail('a'));
      final c = cubit();
      await c.load();
      c.beginOrder();
      final captured = verify(
        () => analytics.logEvent(
          captureAny(),
          properties: captureAny(named: 'properties'),
        ),
      ).captured.map((v) => '$v').join('|');
      for (final leak in ['Pyrénées', 'Paris', '75020', 'Moussa', 'Koné']) {
        expect(captured, isNot(contains(leak)), reason: captured);
      }
    });
  });

  test('carte repliée puis dépliée', () async {
    list(const []);
    final c = cubit();
    await c.load();
    c.toggleCollapsed();
    expect(c.state.collapsed, isTrue);
    c.toggleCollapsed();
    expect(c.state.collapsed, isFalse);
  });

  test('toString : jamais l adresse ni le nom sur le colis', () async {
    list([_listed('a')]);
    detail(_detail('a'));
    final c = cubit();
    await c.load();
    final text = c.state.toString();
    for (final leak in ['Pyrénées', 'Moussa', '75020', 'Paris']) {
      expect(text, isNot(contains(leak)), reason: text);
    }
  });

  test('fermé pendant la lecture : aucune émission', () async {
    final pending = Completer<List<BidModel>>();
    when(
      () => bids.getMyBidsFiltered(statuses: any(named: 'statuses')),
    ).thenAnswer((_) => pending.future);
    final c = cubit();
    final loading = c.load();
    await c.close();
    pending.complete([_listed('a')]);
    await loading;
    verifyNever(() => bids.getBidById(any()));
  });
}
