// Brouillon local d'un trajet de société : le magasin choisi de chaque côté
// survit à « Quitter », au bouton « Brouillon » et à la reprise après la
// vérification d'identité (round 1 de la relecture T4).
import 'dart:convert';

import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/matching/data/models/address_data.dart';
import 'package:dony/features/matching/data/models/store_address_data.dart';
import 'package:dony/features/matching/data/models/trip_form_draft.dart';
import 'package:flutter_test/flutter_test.dart';

const _paris18 = StoreModel(
  id: 's-paris',
  name: 'Magasin de Paris 18e',
  addressLabel: '12 rue Marcadet',
  lat: 48.89,
  lng: 2.35,
);
const _delivery = AddressData(label: 'Plateau', lat: 14.67, lng: -17.43);

void main() {
  test('aller-retour : les magasins de chaque côté sont gardés', () {
    final draft = TripFormDraft(
      step: 1,
      pickupAddress: StoreAddressData(_paris18),
      deliveryAddress: _delivery,
      departureStoreId: 's-paris',
      arrivalStoreId: 's-cocody',
    );
    // Passage par le stockage chiffré : une chaîne JSON.
    final json = jsonDecode(jsonEncode(draft.toJson())) as Map<String, dynamic>;
    final back = TripFormDraft.fromJson(json);

    expect(back.departureStoreId, 's-paris');
    expect(back.arrivalStoreId, 's-cocody');
    // L'adresse du magasin reste lisible comme une adresse.
    expect(back.pickupAddress?.label, '12 rue Marcadet');
  });

  test('ancien brouillon sans ces champs : relu tel quel', () {
    final json = <String, dynamic>{
      'step': 1,
      'pickupAddress': _delivery.toJson(),
    };
    final back = TripFormDraft.fromJson(json);
    expect(back.departureStoreId, isNull);
    expect(back.arrivalStoreId, isNull);
    expect(back.pickupAddress, _delivery);
  });

  test('sans magasin : aucune clé neuve dans le brouillon', () {
    final json = const TripFormDraft(pickupAddress: _delivery).toJson();
    expect(json.containsKey('departureStoreId'), isFalse);
    expect(json.containsKey('arrivalStoreId'), isFalse);
  });

  test('valeur illisible : ignorée', () {
    final back = TripFormDraft.fromJson(const {'departureStoreId': 12});
    expect(back.departureStoreId, isNull);
  });
}
