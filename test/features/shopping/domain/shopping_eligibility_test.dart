import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/transport_mode.dart';
import 'package:dony/features/shopping/domain/shopping_eligibility.dart';
import 'package:flutter_test/flutter_test.dart';

/// Aujourd'hui des tests : 13/12/2026 à 18 h, pour vérifier que l'heure du
/// jour ne compte pas.
final _today = DateTime(2026, 12, 13, 18);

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

/// Drapeau allumé, délai minimal par défaut (2 jours).
const _on = ShoppingConfig(enabled: true);

void main() {
  group('fenêtre de livraison', () {
    test('dernière date = jour du départ moins le délai minimal', () {
      expect(
        shoppingLatestDeliveryDate(
          _trip(departure: DateTime(2026, 12, 18, 14, 30)),
          _on,
        ),
        DateTime(2026, 12, 16),
      );
    });

    test('départ servi en UTC : la date du départ reste celle envoyée', () {
      expect(
        shoppingLatestDeliveryDate(
          _trip(departure: DateTime.utc(2026, 1, 2)),
          const ShoppingConfig(enabled: true, minDaysBeforeDeparture: 3),
        ),
        DateTime(2025, 12, 30),
      );
    });

    test('fenêtre du sélecteur : d\'aujourd\'hui (sans l\'heure) au départ '
        'moins le délai', () {
      final w = shoppingDeliveryWindow(
        _trip(departure: DateTime(2026, 12, 18)),
        _on,
        today: _today,
      );
      expect(w.first, DateTime(2026, 12, 13));
      expect(w.last, DateTime(2026, 12, 16));
    });

    test('délai négatif : la dernière date est le jour du départ', () {
      expect(
        shoppingLatestDeliveryDate(
          _trip(departure: DateTime(2026, 12, 18)),
          const ShoppingConfig(enabled: true, minDaysBeforeDeparture: -4),
        ),
        DateTime(2026, 12, 18),
      );
      expect(
        shoppingMinDaysBeforeDeparture(
          const ShoppingConfig(enabled: true, minDaysBeforeDeparture: -4),
        ),
        0,
      );
    });
  });

  group('shoppingTransportMethods', () {
    test('jamais les espèces, carte et Mobile Money selon le trajet', () {
      expect(
        shoppingTransportMethods(
          _trip(
            methods: const {
              BidPaymentMethod.stripe,
              BidPaymentMethod.cash,
              BidPaymentMethod.mobileMoney,
            },
          ),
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
        ),
        [BidPaymentMethod.mobileMoney],
      );
      expect(
        shoppingTransportMethods(_trip(methods: const {BidPaymentMethod.cash})),
        isEmpty,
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
