import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/transport_mode.dart';
import 'package:dony/features/shopping/domain/shopping_eligibility.dart';
import 'package:flutter_test/flutter_test.dart';

AnnouncementModel _trip({
  TransportMode? mode = TransportMode.plane,
  DateTime? departure,
  Set<BidPaymentMethod> methods = const {
    BidPaymentMethod.stripe,
    BidPaymentMethod.cash,
  },
  String currency = 'EUR',
}) => AnnouncementModel(
  id: 'ann-1',
  travelerId: 'trav-1',
  departureCity: 'Paris',
  arrivalCity: 'Abidjan',
  departureDate: departure ?? DateTime(2026, 12, 18),
  availableKg: 10,
  totalKg: 10,
  pricePerKg: 15,
  status: 'ACTIVE',
  transportMode: mode,
  acceptedPaymentMethods: methods,
  currency: currency,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

void main() {
  test('délai minimal négatif ramené à 0, borné en haut', () {
    int days(int served) => shoppingMinDaysBeforeDeparture(
      ShoppingConfig(enabled: true, minDaysBeforeDeparture: served),
    );
    expect(days(-4), 0);
    expect(days(2), 2);
    expect(days(1 << 40), kShoppingMinDaysCap);
  });

  group('shoppingTransportMethods', () {
    const cashOnly = {BidPaymentMethod.cash};

    test('sans espèces : carte et Mobile Money selon le trajet', () {
      expect(
        shoppingTransportMethods(
          _trip(
            methods: const {
              BidPaymentMethod.stripe,
              BidPaymentMethod.cash,
              BidPaymentMethod.mobileMoney,
            },
          ),
          cashAllowed: false,
        ),
        [BidPaymentMethod.stripe],
      );
      expect(
        shoppingTransportMethods(
          _trip(
            methods: const {
              BidPaymentMethod.mobileMoney,
              BidPaymentMethod.cash,
            },
            currency: 'XOF',
          ),
          cashAllowed: false,
        ),
        [BidPaymentMethod.mobileMoney],
      );
      expect(
        shoppingTransportMethods(_trip(methods: cashOnly), cashAllowed: false),
        isEmpty,
      );
    });

    test('cash is offered last, only when the trip and the back allow it', () {
      // Trajet par défaut : carte et espèces.
      expect(shoppingTransportMethods(_trip(), cashAllowed: true), [
        BidPaymentMethod.stripe,
        BidPaymentMethod.cash,
      ]);
      expect(shoppingTransportMethods(_trip(), cashAllowed: false), [
        BidPaymentMethod.stripe,
      ]);
      expect(
        shoppingTransportMethods(_trip(methods: cashOnly), cashAllowed: true),
        [BidPaymentMethod.cash],
      );
      // Zone CFA : après le Mobile Money, quel que soit l'ordre du trajet.
      expect(
        shoppingTransportMethods(
          _trip(
            methods: const {
              BidPaymentMethod.cash,
              BidPaymentMethod.mobileMoney,
            },
            currency: 'XOF',
          ),
          cashAllowed: true,
        ),
        [BidPaymentMethod.mobileMoney, BidPaymentMethod.cash],
      );
      // Trajet sans espèces : l'interrupteur du back n'en ajoute pas.
      expect(
        shoppingTransportMethods(
          _trip(methods: const {BidPaymentMethod.stripe}),
          cashAllowed: true,
        ),
        [BidPaymentMethod.stripe],
      );
    });
  });

  group('isValidShoppingCartUrl', () {
    test('accepte un lien https complet', () {
      expect(isValidShoppingCartUrl('https://www.shein.com/cart'), isTrue);
      expect(isValidShoppingCartUrl('  https://zara.com/fr/panier  '), isTrue);
    });

    test('refuse http, un lien sans schéma, un hôte vide ou des espaces', () {
      for (final bad in [
        '',
        'http://www.shein.com/cart',
        'www.shein.com/cart',
        'https://',
        'https:///panier',
        'https://www.shein .com/cart',
        'ftp://shein.com',
      ]) {
        expect(isValidShoppingCartUrl(bad), isFalse, reason: bad);
      }
    });

    test('refuse un identifiant avant l hôte, même vide (un autre site que '
        'celui affiché pourrait être lu)', () {
      for (final bad in [
        'https://user:pass@zara.com/cart',
        'https://user@zara.com/cart',
        'https://@zara.com',
        'https://@zara.com/cart',
        'https://zara.com@evil.example/cart',
      ]) {
        expect(isValidShoppingCartUrl(bad), isFalse, reason: bad);
      }
      // Un `@` après l'hôte (chemin, paramètres) n'est pas un identifiant.
      expect(isValidShoppingCartUrl('https://zara.com/@moi/panier'), isTrue);
      expect(
        isValidShoppingCartUrl('https://zara.com/panier?mail=a@b.fr'),
        isTrue,
      );
    });

    test('refuse un lien de plus de 500 caractères', () {
      final long = 'https://shein.com/${'a' * 490}';
      expect(long.length, greaterThan(500));
      expect(isValidShoppingCartUrl(long), isFalse);
      expect(isValidShoppingCartUrl(long.substring(0, 500)), isTrue);
    });
  });
}
