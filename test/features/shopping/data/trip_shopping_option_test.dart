import 'package:dony/features/shopping/data/models/trip_shopping_option.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/shopping_option_test_helpers.dart';

Map<String, dynamic> _body() => {
  'enabled': true,
  'available': true,
  'maxKg': 5,
  'pickupAddressId': 'addr-1',
  'address': {
    'label': 'Maison',
    'street': '24 rue des Pyrénées',
    'postalCode': '75020',
    'city': 'Paris',
    'country': 'FR',
    'recipientName': 'Moussa Koné',
  },
  'recipientName': ' Moussa Koné ',
};

void main() {
  test('réponse complète du back', () {
    final option = TripShoppingOption.fromJson(_body());
    expect(option, readyShoppingOption);
    expect(option.maxKg, 5.0);
    expect(option.recipientName, 'Moussa Koné');
    expect(option.complete, isTrue);
    expect(option.ready, isTrue);
  });

  test('éteinte, jamais réglée : rien de prêt', () {
    final option = TripShoppingOption.fromJson(const {'enabled': false});
    expect(option.enabled, isFalse);
    expect(option.available, isTrue);
    expect(option.maxKg, isNull);
    expect(option.complete, isFalse);
    expect(option.ready, isFalse);
  });

  test('adresse supprimée du carnet : allumée, mais plus prête', () {
    final option = TripShoppingOption.fromJson(
      _body()
        ..['pickupAddressId'] = null
        ..['address'] = null,
    );
    expect(option.enabled, isTrue);
    expect(option.ready, isFalse);
  });

  test('sans nom sur le colis : pas prête', () {
    expect(
      TripShoppingOption.fromJson(_body()..['recipientName'] = '  ').ready,
      isFalse,
    );
  });

  test('trajet qui ne peut plus recevoir d\'achat', () {
    expect(
      TripShoppingOption.fromJson(_body()..['available'] = false).available,
      isFalse,
    );
  });

  test('sans `enabled` : réponse illisible', () {
    expect(
      () => TripShoppingOption.fromJson(const {'maxKg': 5}),
      throwsFormatException,
    );
  });

  test('envoi : tout le réglage allumée, l\'interrupteur seul éteinte', () {
    expect(readyShoppingOption.toRequest(), {
      'enabled': true,
      'maxKg': 5.0,
      'pickupAddressId': 'addr-1',
      'recipientName': 'Moussa Koné',
    });
    expect(readyShoppingOption.withEnabled(enabled: false).toRequest(), {
      'enabled': false,
    });
  });

  group('numéro à appeler', () {
    final withPhone = TripShoppingOption.fromJson(
      _body()..['phone'] = ' +33612345678 ',
    );

    test('lu, envoyé, gardé quand l\'option s\'éteint', () {
      expect(withPhone.phone, '+33612345678');
      expect(withPhone.toRequest()['phone'], '+33612345678');
      expect(withPhone.withEnabled(enabled: false).phone, '+33612345678');
    });

    test('ancien back, numéro vide : aucun, rien n\'est envoyé', () {
      expect(TripShoppingOption.fromJson(_body()).phone, isNull);
      final empty = TripShoppingOption.fromJson(_body()..['phone'] = '  ');
      expect(empty.phone, isNull);
      expect(empty.toRequest().containsKey('phone'), isFalse);
      // Facultatif : l'option reste prête sans lui.
      expect(empty.ready, isTrue);
    });

    test('un autre numéro est un autre réglage ; jamais dans un journal', () {
      expect(withPhone, isNot(readyShoppingOption));
      expect('$withPhone', isNot(contains('612345678')));
    });
  });

  test('toString ne montre ni l\'adresse ni le nom', () {
    final text = '$readyShoppingOption';
    expect(text, isNot(contains('Pyrénées')));
    expect(text, isNot(contains('Moussa')));
    expect(text, isNot(contains('addr-1')));
  });
}
