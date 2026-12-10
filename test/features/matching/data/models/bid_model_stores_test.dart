// Lieux du colis : `departureStore` / `arrivalStore` de `BidResponse` (back
// magasins-magasiniers). Tout est facultatif : un ancien back, un drapeau
// éteint ou un magasin illisible laissent la fiche colis comme avant.
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _store(String id, {String? phone}) => {
  'id': id,
  'name': 'Épicerie Awa',
  'addressLabel': '12 rue de la Paix, 75002 Paris',
  'city': 'Paris',
  'country': 'FR',
  'lat': 48.8686,
  'lng': 2.3312,
  'timezone': 'Europe/Paris',
  'openingHours': {
    'monday': [
      {'open': '09:00', 'close': '19:00'},
    ],
  },
  'openNow': true,
  'nextChangeLabel': "jusqu'à 19h",
  'phoneE164': ?phone,
};

Map<String, dynamic> _bidJson({Map<String, dynamic> extra = const {}}) => {
  'id': 'bid-1',
  'announcementId': 'ann-1',
  'senderId': 'sender-1',
  'status': 'ACCEPTED',
  'createdAt': '2026-12-01T10:00:00Z',
  'updatedAt': '2026-12-01T10:00:00Z',
  ...extra,
};

void main() {
  test('bid_model_parses_stores_with_phone', () {
    final bid = BidModel.fromJson(
      _bidJson(
        extra: {
          'departureStore': _store('s-dep', phone: '+33142000000'),
          'arrivalStore': _store('s-arr'),
        },
      ),
    );

    expect(bid.departureStore, isNotNull);
    expect(bid.departureStore!.id, 's-dep');
    expect(bid.departureStore!.name, 'Épicerie Awa');
    expect(bid.departureStore!.openNow, isTrue);
    expect(bid.departureStore!.nextChangeLabel, "jusqu'à 19h");
    expect(bid.departureStore!.phoneE164, '+33142000000');
    expect(bid.departureStore!.openingHours.rangesFor('monday'), hasLength(1));
    // Le téléphone n'est servi qu'à l'expéditeur : absent côté arrivée ici.
    expect(bid.arrivalStore!.id, 's-arr');
    expect(bid.arrivalStore!.phoneE164, isNull);

    // Aller-retour : les magasins survivent à toJson / fromJson.
    final again = BidModel.fromJson(bid.toJson());
    expect(again.departureStore!.phoneE164, '+33142000000');
    expect(again.arrivalStore!.name, 'Épicerie Awa');
  });

  test('bid_model_without_stores_unchanged', () {
    final bid = BidModel.fromJson(_bidJson());

    expect(bid.departureStore, isNull);
    expect(bid.arrivalStore, isNull);
    expect(bid.status, 'ACCEPTED');
    expect(bid.toJson()['departureStore'], isNull);
  });

  test('bid_model_ignores_unreadable_store_without_breaking_the_bid', () {
    final bid = BidModel.fromJson(
      _bidJson(
        extra: {
          'departureStore': 'oops',
          'arrivalStore': {'name': 'sans identifiant'},
        },
      ),
    );

    expect(bid.id, 'bid-1');
    expect(bid.departureStore, isNull);
    expect(bid.arrivalStore, isNull);
  });
}
