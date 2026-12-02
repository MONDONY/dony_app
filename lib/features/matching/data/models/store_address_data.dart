import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/matching/data/models/address_data.dart';

/// Adresse d'un côté du trajet prise dans « Mes magasins » : l'adresse et la
/// position du magasin, plus le magasin lui-même (nom, horaires, ouvert ou
/// fermé) pour l'afficher.
///
/// C'est une [AddressData] : partout où une adresse est attendue (feuille
/// d'adresse, formulaire, brouillon, corps de la requête), elle passe telle
/// quelle. Le back exige l'adresse du côté (`@NotNull`) et la remplace par
/// celle du magasin : l'envoyer est donc sans risque, et un back sans la
/// fonction garde une adresse juste. `toJson` n'écrit que l'adresse ; le
/// magasin part à part (`departureStoreId`, `arrivalStoreId`).
class StoreAddressData extends AddressData {
  StoreAddressData(this.store)
    : super(
        label: store.addressLabel.trim().isNotEmpty
            ? store.addressLabel.trim()
            : store.name,
        lat: store.lat,
        lng: store.lng,
        city: _orNull(store.city),
        country: _orNull(store.country),
      );

  final StoreModel store;

  static String? _orNull(String value) =>
      value.trim().isEmpty ? null : value.trim();

  @override
  List<Object?> get props => [...super.props, store.id];

  @override
  String toString() => 'StoreAddressData(${store.id}, $label)';
}

/// Identifiant du magasin choisi pour ce côté, `null` pour une adresse libre.
String? storeIdOf(AddressData? address) =>
    address is StoreAddressData ? address.store.id : null;
