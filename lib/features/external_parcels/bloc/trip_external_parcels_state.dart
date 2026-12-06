part of 'trip_external_parcels_cubit.dart';

/// Où en est la liste des colis hors Yadony d'un trajet.
enum TripExternalParcelsStatus {
  /// Rien demandé : la fonction est éteinte pour ce trajet ou ce lecteur.
  idle,
  loading,
  loaded,

  /// 404 : fonction éteinte côté back (ou back sans le lot). Jamais une erreur
  /// affichée : l'écran garde son rendu d'avant.
  unavailable,
  failure,
}

class TripExternalParcelsState extends Equatable {
  const TripExternalParcelsState({
    this.status = TripExternalParcelsStatus.idle,
    this.parcels = const [],
    this.busyId,
    this.error,
    this.errorVersion = 0,
  });

  final TripExternalParcelsStatus status;
  final List<ExternalParcel> parcels;

  /// Colis dont un geste est en cours.
  final String? busyId;

  /// Dernière erreur d'un geste ou d'une lecture. Celle d'un geste est à
  /// présenter une fois : [errorVersion] change à chaque nouvelle erreur de
  /// geste, même identique. Une erreur de lecture ne le change pas (jamais
  /// présentée).
  final Object? error;
  final int errorVersion;

  /// La liste est connue (ou ne viendra pas) : ce qu'elle contient peut
  /// entrer dans un compte.
  bool get settled =>
      status == TripExternalParcelsStatus.loaded ||
      status == TripExternalParcelsStatus.unavailable ||
      status == TripExternalParcelsStatus.failure;

  TripExternalParcelsState copyWith({
    TripExternalParcelsStatus? status,
    List<ExternalParcel>? parcels,
    String? busyId,
    bool clearBusy = false,
    Object? error,
    bool clearError = false,

    /// Faux : [error] est gardée sans nouvelle version à présenter.
    bool notify = true,
  }) => TripExternalParcelsState(
    status: status ?? this.status,
    parcels: parcels ?? this.parcels,
    busyId: clearBusy ? null : busyId ?? this.busyId,
    error: clearError ? null : error ?? this.error,
    errorVersion: error != null && notify ? errorVersion + 1 : errorVersion,
  );

  @override
  List<Object?> get props => [status, parcels, busyId, error, errorVersion];
}
