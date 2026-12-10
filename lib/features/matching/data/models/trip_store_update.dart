import 'package:equatable/equatable.dart';

/// Magasins d'un trajet modifié (`PUT /announcements/{id}`).
///
/// Contrat du back (`TripStoreSelection.forUpdate`) : un identifiant absent
/// veut dire « côté inchangé », jamais « sans magasin » (une ancienne app
/// renvoie le trajet entier sans ces champs). Retirer un magasin passe par
/// `removeDepartureStore` / `removeArrivalStore`, et un identifiant envoyé
/// avec le retrait du même côté est refusé (422 `store-selection-conflict`).
/// Ici, on n'envoie donc jamais `null` : chaque clé n'apparaît que pour un
/// vrai changement.
class TripStoreUpdate extends Equatable {
  const TripStoreUpdate({
    this.departureStoreId,
    this.arrivalStoreId,
    this.removeDepartureStore = false,
    this.removeArrivalStore = false,
  }) : assert(
         !(removeDepartureStore && departureStoreId != null) &&
             !(removeArrivalStore && arrivalStoreId != null),
         'a side is either changed or removed, never both',
       );

  /// Différence entre les magasins du trajet à l'ouverture du formulaire
  /// ([initialDeparture], [initialArrival]) et ceux choisis à l'envoi.
  factory TripStoreUpdate.between({
    required String? initialDeparture,
    required String? currentDeparture,
    required String? initialArrival,
    required String? currentArrival,
  }) => TripStoreUpdate(
    departureStoreId: currentDeparture != initialDeparture
        ? currentDeparture
        : null,
    removeDepartureStore: initialDeparture != null && currentDeparture == null,
    arrivalStoreId: currentArrival != initialArrival ? currentArrival : null,
    removeArrivalStore: initialArrival != null && currentArrival == null,
  );

  /// Aucun changement : le corps reste celui d'aujourd'hui.
  static const none = TripStoreUpdate();

  final String? departureStoreId;
  final String? arrivalStoreId;
  final bool removeDepartureStore;
  final bool removeArrivalStore;

  bool get isEmpty =>
      departureStoreId == null &&
      arrivalStoreId == null &&
      !removeDepartureStore &&
      !removeArrivalStore;

  Map<String, dynamic> toJson() => {
    'departureStoreId': ?departureStoreId,
    if (removeDepartureStore) 'removeDepartureStore': true,
    'arrivalStoreId': ?arrivalStoreId,
    if (removeArrivalStore) 'removeArrivalStore': true,
  };

  @override
  List<Object?> get props => [
    departureStoreId,
    arrivalStoreId,
    removeDepartureStore,
    removeArrivalStore,
  ];
}
