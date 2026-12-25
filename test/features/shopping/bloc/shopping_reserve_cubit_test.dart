import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/auth/data/models/user_model.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/bloc/shopping_reserve_cubit.dart';
import 'package:dony/features/shopping/domain/shopping_order_total.dart';
import 'package:dony/features/shopping/domain/shopping_reservation_memory.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/commission_grid_test_doubles.dart';
import '../../../helpers/shopping_reserve_test_helpers.dart';

class _MockAnalytics extends Mock implements AnalyticsService {}

void main() {
  late _MockAnalytics analytics;

  setUp(() {
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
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
      analytics: analytics,
    );
    addTearDown(cubit.close);
    return cubit;
  }

  const fatou = ShoppingRecipient.person(
    name: 'Fatou Koné',
    phone: '+2250700000012',
  );

  /// Une demande est déjà partie vers la Côte d'Ivoire pendant la session.
  void alreadySent({
    ShoppingRecipient recipient = fatou,
    BidPaymentMethod method = BidPaymentMethod.stripe,
  }) => ShoppingReservationMemory.rememberSent(
    'CI',
    recipient: recipient,
    method: method,
  );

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
      expect(state.missing, ShoppingReserveMissing.recipientName);
    });

    test('sans numéro ou sans prénom : pas de « Moi »', () {
      expect(open(user: reserveUser(phone: null)).state.recipient, isNull);
      expect(open(user: reserveUser(firstName: ' ')).state.recipient, isNull);
      expect(shoppingRecipientMe(null), isNull);
    });

    test('la personne choisie est retrouvée, sauf vers un autre pays', () {
      open()
        ..next()
        ..typeRecipient(name: 'Ibrahim Koné', phone: '05 44 21 09 87')
        ..next();
      const uncle = ShoppingRecipient.person(
        name: 'Ibrahim Koné',
        phone: '+2250544210987',
      );
      expect(open().state.recipient, uncle);
      final dakar = open(
        trip: reserveTrip(country: 'SN', city: 'Dakar'),
      );
      expect(dakar.state.recipient, isNull);
    });

    test('nom puis numéro : chaque manque a son nom', () {
      final cubit = open(user: reserveUser(country: 'FR'));
      ShoppingReserveMissing? missing() => cubit.state.missing;
      expect(missing(), ShoppingReserveMissing.recipientName);
      cubit.typeRecipient(name: 'Ibrahim', phone: '');
      expect(missing(), ShoppingReserveMissing.recipientPhone);
      cubit.typeRecipient(name: 'Ibrahim', phone: '12');
      expect(missing(), ShoppingReserveMissing.recipientPhone);
      cubit.typeRecipient(name: 'Ibrahim', phone: '0544210987');
      expect(missing(), isNull);
      expect(cubit.state.recipient?.phone, '+2250544210987');
      cubit.typeRecipient(name: ' ', phone: '0544210987');
      expect(missing(), ShoppingReserveMissing.recipientName);
    });

    test('compte Yadony : ni nom ni numéro demandés', () {
      final cubit = open(user: reserveUser(country: 'FR'))
        ..typeRecipient(name: '', phone: '', username: 'fatou225');
      expect(
        cubit.state.recipient,
        const ShoppingRecipient.account('fatou225'),
      );
      expect(cubit.state.missing, isNull);
    });

    test('« Un proche » puis « Moi » : la saisie du proche reste', () {
      final cubit = open()..chooseSomeoneElse();
      expect(cubit.state.who.isMe, isFalse);
      expect(cubit.state.recipient, isNull);
      cubit
        ..typeRecipient(name: 'Fatou Koné', phone: '+2250700000012')
        ..chooseMe();
      expect(cubit.state.recipient?.isMe, isTrue);
      cubit.chooseSomeoneElse();
      expect(cubit.state.recipient, fatou);
    });
  });

  group('étapes', () {
    ShoppingReserveStep stepOf(ShoppingReserveCubit c) => c.state.step;

    test('première demande : le colis d abord, puis une à une', () {
      final cubit = open();
      final seen = [stepOf(cubit)];
      while (cubit.next()) {
        seen.add(stepOf(cubit));
      }
      expect(seen, ShoppingReserveStep.values);
      // Rien après la relecture.
      expect(cubit.next(), isFalse);
    });

    test('retour d étape en étape ; à la première, l écran se ferme', () {
      final cubit = open()
        ..next()
        ..next()
        ..next();
      expect(cubit.state.canLeave, isFalse);
      final seen = <ShoppingReserveStep>[];
      while (cubit.previous()) {
        seen.add(stepOf(cubit));
      }
      expect(seen, [
        ShoppingReserveStep.method,
        ShoppingReserveStep.recipient,
        ShoppingReserveStep.parcel,
      ]);
      expect(cubit.state.canLeave, isTrue);
    });

    test('colis : articles et valeur, avant d avancer', () {
      final empty = open(items: const []);
      expect(empty.state.stepMissing, ShoppingReserveMissing.items);
      expect(empty.next(), isFalse);
      expect(stepOf(empty), ShoppingReserveStep.parcel);

      final unpriced = open(items: [reserveItem('Sac', price: null)]);
      expect(unpriced.state.stepMissing, ShoppingReserveMissing.value);
      expect(unpriced.next(), isFalse);
      unpriced.typeValue(80);
      expect(unpriced.next(), isTrue);
    });

    test('ce qui manque plus loin ne bloque pas l étape en cours', () {
      final cubit = open(
        user: reserveUser(country: 'FR'),
        trip: reserveTrip(methods: const {}),
      );
      expect(cubit.state.stepMissing, isNull);
      expect(cubit.next(), isTrue);
      expect(cubit.state.stepMissing, ShoppingReserveMissing.recipientName);
      expect(cubit.next(), isFalse);
      cubit.typeRecipient(name: 'Fatou Koné', phone: '0700000012');
      expect(cubit.next(), isTrue);
      expect(cubit.state.stepMissing, ShoppingReserveMissing.method);
      expect(cubit.next(), isFalse);
    });

    test('trajet sans prix : un prix à proposer à l étape du paiement', () {
      final cubit = open(trip: reserveTrip(price: null))
        ..next()
        ..next();
      expect(cubit.state.stepMissing, ShoppingReserveMissing.price);
      expect(cubit.next(), isFalse);
      cubit.offerPrice(20);
      expect(cubit.next(), isTrue);
    });

    test('correction depuis la relecture : « Continuer » y revient', () {
      final cubit = open()
        ..next()
        ..next()
        ..next()
        ..correct(ShoppingReserveStep.parcel);
      expect(stepOf(cubit), ShoppingReserveStep.parcel);
      // Le retour aussi : la première étape n'est pas l'entrée ici.
      expect(cubit.state.canLeave, isFalse);
      cubit.setWeight(2);
      expect(cubit.next(), isTrue);
      expect(stepOf(cubit), ShoppingReserveStep.review);
      expect(cubit.state.weightKg, 2);

      cubit.correct(ShoppingReserveStep.recipient);
      expect(cubit.previous(), isTrue);
      expect(stepOf(cubit), ShoppingReserveStep.review);
      // Revenu à la relecture : le retour reprend les étapes.
      expect(cubit.previous(), isTrue);
      expect(stepOf(cubit), ShoppingReserveStep.method);
    });

    test('relecture : la case douane, et tout ce qui a disparu depuis', () {
      reserveList.forEach(ShoppingSelectionStore.add);
      final cubit = open()
        ..next()
        ..next()
        ..next();
      expect(cubit.state.stepMissing, isNull);
      ShoppingSelectionStore.clear();
      cubit.reloadItems();
      expect(stepOf(cubit), ShoppingReserveStep.review);
      expect(cubit.state.stepMissing, ShoppingReserveMissing.items);
    });

    test('mesure de chaque étape affichée : numéro et boutique', () {
      final cubit = open()
        ..opened()
        ..next()
        // Refusé : rien de nouveau à l'écran.
        ..chooseSomeoneElse()
        ..next()
        ..chooseMe()
        ..next()
        ..next()
        ..correct(ShoppingReserveStep.recipient)
        ..previous();
      expect(stepOf(cubit), ShoppingReserveStep.review);
      final sent = verify(
        () => analytics.logEvent(
          AnalyticsEvents.shoppingReserveStepViewed,
          properties: captureAny(named: 'properties'),
        ),
      ).captured;
      expect(sent, [
        for (final step in [1, 2, 3, 4, 2, 4])
          {'step': step, 'merchant': 'zara'},
      ]);
    });
  });

  group('deuxième demande de la session', () {
    test('tout est connu : la relecture, déjà remplie', () {
      alreadySent(method: BidPaymentMethod.cash);
      final state = open().state;
      expect(state.step, ShoppingReserveStep.review);
      expect(state.recipient, fatou);
      expect(state.method, BidPaymentMethod.cash);
      expect(state.missing, isNull);
    });

    test('la case douane se coche à la relecture', () {
      alreadySent();
      final state = open(items: [reserveItem('Robe', price: 564)]).state;
      expect(state.step, ShoppingReserveStep.review);
      expect(state.stepMissing, ShoppingReserveMissing.customs);
    });

    test('« Moi » : le numéro du compte, pas celui retenu', () {
      alreadySent(
        recipient: const ShoppingRecipient.person(
          name: 'Awa Koné',
          phone: '+2250700000000',
          isMe: true,
        ),
      );
      expect(open().state.recipient?.phone, '+2250708123456');
      expect(open().state.step, ShoppingReserveStep.review);
    });

    test('rien envoyé encore : le colis, même quand tout est rempli', () {
      expect(open().state.missing, isNull);
      expect(open().state.step, ShoppingReserveStep.parcel);
    });

    test('il manque quelque chose : le colis d abord', () {
      alreadySent(method: BidPaymentMethod.cash);
      for (final (reason, cubit) in [
        ('valeur', open(items: [reserveItem('Sac', price: null)])),
        ('colis trop lourd', open(maxKg: 1)),
        ('prix', open(trip: reserveTrip(price: null))),
        (
          'autre pays',
          open(
            trip: reserveTrip(country: 'SN', city: 'Dakar'),
          ),
        ),
        (
          'moyen refusé par ce trajet',
          open(trip: reserveTrip(methods: {BidPaymentMethod.stripe})),
        ),
      ]) {
        expect(cubit.state.step, ShoppingReserveStep.parcel, reason: reason);
      }
    });

    test('ce qui est changé pour cette liste passe avant', () {
      alreadySent();
      open()
        ..correct(ShoppingReserveStep.recipient)
        ..typeRecipient(name: 'Ibrahim', phone: '0544210987')
        ..next()
        ..setMethod(BidPaymentMethod.cash);
      final state = open().state;
      expect(state.recipient?.name, 'Ibrahim');
      expect(state.method, BidPaymentMethod.cash);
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
      final cubit = open()
        ..setMethod(BidPaymentMethod.cash)
        ..next()
        ..next()
        ..next();
      expect(cubit.removeCash(), isTrue);
      // Le moyen se choisit de nouveau, puis retour à la relecture.
      expect(cubit.state.step, ShoppingReserveStep.method);
      cubit.next();
      expect(cubit.state.step, ShoppingReserveStep.review);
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
      'ShoppingReserveState(zara, trip: trip-1, step: parcel, missing: null)',
    );
    cubit.typeRecipient(name: 'Fatou Koné', phone: '+2250700000012');
    for (final log in ['${cubit.state.recipient}', '${cubit.state.who}']) {
      expect(log, isNot(contains('Fatou')));
      expect(log, isNot(contains('0700')));
    }
  });
}
