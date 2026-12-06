part of 'my_external_parcels_cubit.dart';

/// Où en est la lecture de « Mes colis hors Yadony ».
enum MyExternalParcelsStatus {
  loading,
  loaded,

  /// 404 : fonction éteinte côté back (ou back sans le lot). Jamais une erreur
  /// affichée : Mes colis garde son rendu d'avant, sans aucun message.
  unavailable,

  /// Lecture en échec. Aucune erreur n'est présentée (la liste des colis
  /// Yadony s'affiche sans) ; la dernière liste lue est gardée.
  failure,
}

class MyExternalParcelsState extends Equatable {
  const MyExternalParcelsState({
    this.status = MyExternalParcelsStatus.loading,
    this.parcels = const [],
  });

  final MyExternalParcelsStatus status;
  final List<MyExternalParcel> parcels;

  bool get isUnavailable => status == MyExternalParcelsStatus.unavailable;

  @override
  List<Object?> get props => [status, parcels];
}
