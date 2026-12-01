// Profil public d'une société : `stores` de `ProfilePublicResponse` (jamais de
// téléphone). Absent chez un ancien back : liste vide.
import 'package:dony/features/profile/data/models/profile_public_model.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _json({Object? stores}) => {
  'userId': 'u1',
  'displayName': 'Épicerie Awa',
  'kycVerified': true,
  'isProAccount': true,
  'gpPro': true,
  'completedBidsCount': 4,
  'averageRating': 4.5,
  'ratingCount': 2,
  'memberSince': 'mars 2026',
  'badges': <String>[],
  'stores': ?stores,
};

void main() {
  test('profile_public_model_parses_stores', () {
    final profile = ProfilePublicModel.fromJson(
      _json(
        stores: [
          {
            'id': 's1',
            'name': 'Boutique Paris 10',
            'city': 'Paris',
            'country': 'FR',
            'addressLabel': '5 rue du Faubourg, Paris',
            'lat': 48.87,
            'lng': 2.36,
            'timezone': 'Europe/Paris',
            'openingHours': <String, dynamic>{},
            'openNow': false,
            'nextChangeLabel': 'ouvre lundi, 9h',
          },
          'illisible',
          {'name': 'sans id'},
        ],
      ),
    );

    expect(profile.stores, hasLength(1));
    expect(profile.stores.single.name, 'Boutique Paris 10');
    expect(profile.stores.single.openNow, isFalse);
    expect(profile.stores.single.phoneE164, isNull);
  });

  test('profile_public_model_without_stores_is_empty', () {
    expect(ProfilePublicModel.fromJson(_json()).stores, isEmpty);
    expect(
      ProfilePublicModel.fromJson({..._json(), 'stores': null}).stores,
      isEmpty,
    );
    expect(ProfilePublicModel.fromJson(_json(stores: 'oops')).stores, isEmpty);
  });

  test('profile_public_model_never_keeps_a_store_phone', () {
    final profile = ProfilePublicModel.fromJson(
      _json(
        stores: [
          {'id': 's1', 'name': 'A', 'phoneE164': '+33142000000'},
        ],
      ),
    );

    // Le back n'envoie jamais ce champ ; si un jour il fuit, l'app l'écarte.
    expect(profile.stores.single.phoneE164, isNull);
  });
}
