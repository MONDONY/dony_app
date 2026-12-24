import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/features/auth/data/models/user_model.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/bloc/shopping_reserve_cubit.dart';
import 'package:dony/features/shopping/domain/shopping_order_total.dart';
import 'package:dony/features/shopping/domain/shopping_reservation_memory.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/commission_grid_test_doubles.dart';
import '../../../helpers/shopping_reserve_test_helpers.dart';

void main() {
  setUp(() {
    useTestCommissionGrid();
    ShoppingSelectionStore.clear();
    ShoppingReservationMemory.clear();
    setShoppingConfig(const ShoppingConfig(enabled: true, cashAllowed: true));
  });
  tearDown(() {
    resetShoppingFlagForTest();
    ShoppingSelectionStore.clear();
    ShoppingReservationMemory.clear();
  });

  ShoppingReserveCubit open({
    List<ShoppingSelectionItem>? items,
    AnnouncementModel? trip,
    double? maxKg,
    UserModel? user,
  }) {
    final cubit = ShoppingReserveCubit(
      draft: reserveDraft(items ?? reserveList),
      trip: trip ?? reserveTrip(),
      maxKg: maxKg,
      user: user ?? reserveUser(),
    );
    addTearDown(cubit.close);
    return cubit;
  }

  test('liste avec des prix, client du pays d arrivée : prête à partir', () {
    final state = open().state;
    expect(state.missing, isNull);
    // Robe et baskets : 1,4 kg, arrondi à 1,5.
    expect(state.weightKg, 1.5);
    // 1,5 kg à 20 € net, frais de service en plus (7 % de la grille de test).
    expect(state.transport, 32.1);
    expect(state.itemsTotal, const ShoppingItemsPriced(75.9));
    expect(state.total, closeTo(108, 0.001));
    expect(state.method, BidPaymentMethod.stripe);
    expect(state.recipient?.isMe, isTrue);
    expect(state.recipient?.phone, '+2250708123456');
  });

  group('qui récupère le colis', () {
    test('client d un autre pays : à indiquer, jamais lui d office', () {
      final state = open(user: reserveUser(country: 'FR')).state;
      expect(state.recipient, isNull);
      expect(state.missing, ShoppingReserveMissing.recipient);
    });

    test('sans numéro ou sans prénom : pas de « Moi »', () {
      expect(open(user: reserveUser(phone: null)).state.recipient, isNull);
      expect(open(user: reserveUser(firstName: ' ')).state.recipient, isNull);
      expect(shoppingRecipientMe(null), isNull);
    });

    test('la personne choisie est retrouvée, sauf vers un autre pays', () {
      const uncle = ShoppingRecipient.person(
        name: 'Ibrahim Koné',
        phone: '+2250544210987',
      );
      open().setRecipient(uncle);
      expect(open().state.recipient, uncle);
      final dakar = open(
        trip: reserveTrip(country: 'SN', city: 'Dakar'),
      );
      expect(dakar.state.recipient, isNull);
    });
  });

  group('poids', () {
    test('réglé à la main : un nouvel article ne l écrase pas', () {
      reserveList.forEach(ShoppingSelectionStore.add);
      final cubit = open()..setWeight(3);
      expect(cubit.state.weightByHand, isTrue);
      ShoppingSelectionStore.add(reserveItem('Manteau long', price: 89.95));
      cubit.reloadItems();
      expect(cubit.state.items, hasLength(3));
      expect(cubit.state.weightKg, 3);
      // Retrouvé après un retour à la liste.
      expect(open().state.weightKg, 3);
    });

    test('la demande qu on repropose ne reprend pas le poids de la liste', () {
      open().setWeight(8);
      final again = open(items: [reserveItem('Robe').asParcel()]);
      expect(again.state.weightKg, 0.5);
      again.setWeight(1);
      expect(open().state.weightKg, 8);
    });

    test('proposé par l app : il suit la liste', () {
      reserveList.forEach(ShoppingSelectionStore.add);
      final cubit = open();
      ShoppingSelectionStore.add(reserveItem('Manteau long', price: 89.95));
      cubit.reloadItems();
      // 0,4 + 1 + 1,2 = 2,6 kg.
      expect(cubit.state.weightKg, 3);
      expect(cubit.state.weightByHand, isFalse);
    });

    test('jamais plus que ce que le voyageur prend, et l écran le sait', () {
      final cubit = open(maxKg: 1);
      expect(cubit.state.weightKg, 1);
      expect(cubit.state.tooHeavy, isTrue);
      cubit.setWeight(4);
      expect(cubit.state.weightKg, 1);
      expect(open().state.tooHeavy, isFalse);
    });

    test('kilo libre : borné à la colonne du back', () {
      final cubit = open(trip: reserveTrip(availableKg: 0, kgFree: true))
        ..setWeight(500);
      expect(cubit.state.maxKg, kShoppingReserveFreeMaxKg);
      expect(cubit.state.weightKg, kShoppingReserveFreeMaxKg);
    });
  });

  group('prix', () {
    test('proposé par le client, puis remis à celui du voyageur', () {
      final cubit = open()..offerPrice(25);
      expect(cubit.state.offeredPrice, 25);
      expect(cubit.state.transport, 25);
      expect(cubit.state.total, closeTo(100.9, 0.001));
      // Le poids change : le prix proposé reste, le prix demandé suit.
      cubit.setWeight(2);
      expect(cubit.state.transport, 25);
      expect(cubit.state.askedPrice, 42.8);
      cubit.offerPrice(42.8);
      expect(cubit.state.offeredPrice, isNull);
    });

    test('trajet sans prix au kilo : le client doit en proposer un', () {
      final cubit = open(trip: reserveTrip(price: null));
      expect(cubit.state.missing, ShoppingReserveMissing.price);
      expect(cubit.state.total, isNull);
      cubit.offerPrice(20);
      expect(cubit.state.missing, isNull);
    });
  });

  group('valeur de la commande', () {
    test('un article sans prix : pas de total, valeur à saisir', () {
      final cubit = open(
        items: [reserveItem('Robe'), reserveItem('Sac', price: null)],
      );
      expect(cubit.state.itemsTotal, const ShoppingItemsUnpriced(1));
      expect(cubit.state.total, isNull);
      expect(cubit.state.missing, ShoppingReserveMissing.value);
      cubit.typeValue(80);
      expect(cubit.state.parcelValue, 80);
      expect(cubit.state.missing, isNull);
      cubit.typeValue(null);
      expect(cubit.state.missing, ShoppingReserveMissing.value);
    });

    test('plus de 500 € : case douane obligatoire', () {
      final cubit = open(items: [reserveItem('Robe de soirée', price: 564)]);
      expect(cubit.state.highValue, isTrue);
      expect(cubit.state.missing, ShoppingReserveMissing.customs);
      cubit.acceptCustoms(accepted: true);
      expect(cubit.state.missing, isNull);
    });

    test('la case cochée ne vaut plus quand la valeur repasse 500 €', () {
      final cubit = open(items: [reserveItem('Sac', price: null)])
        ..typeValue(600)
        ..acceptCustoms(accepted: true)
        ..typeValue(60);
      expect(cubit.state.customsAccepted, isFalse);
      cubit.typeValue(600);
      expect(cubit.state.missing, ShoppingReserveMissing.customs);
    });
  });

  group('moyen de paiement', () {
    test('retrouvé au retour, seulement s il est accepté par le trajet', () {
      open().setMethod(BidPaymentMethod.cash);
      expect(open().state.method, BidPaymentMethod.cash);
      final card = open(trip: reserveTrip(methods: {BidPaymentMethod.stripe}));
      expect(card.state.method, BidPaymentMethod.stripe);
      card.setMethod(BidPaymentMethod.cash);
      expect(card.state.method, BidPaymentMethod.stripe);
    });

    test('espèces refusées : la carte les remplace, sinon plus rien', () {
      final cubit = open()..setMethod(BidPaymentMethod.cash);
      expect(cubit.removeCash(), isTrue);
      // Rouvrir le trajet ne les représélectionne pas.
      expect(open().state.method, BidPaymentMethod.stripe);
      expect(cubit.state.methods, [BidPaymentMethod.stripe]);
      expect(cubit.state.method, BidPaymentMethod.stripe);
      final only = open(trip: reserveTrip(methods: {BidPaymentMethod.cash}));
      expect(only.removeCash(), isFalse);
    });

    test('aucun moyen possible', () {
      final cubit = open(trip: reserveTrip(methods: const {}));
      expect(cubit.state.missing, ShoppingReserveMissing.method);
    });
  });

  test('liste modifiable seulement quand elle vit sur le téléphone', () {
    expect(open().listEditable, isFalse);
    reserveList.forEach(ShoppingSelectionStore.add);
    final cubit = open();
    expect(cubit.listEditable, isTrue);
    ShoppingSelectionStore.clear();
    cubit.reloadItems();
    expect(cubit.state.missing, ShoppingReserveMissing.items);
  });

  test('ni nom, ni numéro, ni prix dans toString', () {
    final cubit = open()..offerPrice(25);
    expect(
      cubit.state.toString(),
      'ShoppingReserveState(zara, trip: trip-1, missing: null)',
    );
    expect('${cubit.state.recipient}', isNot(contains('Awa')));
  });
}
