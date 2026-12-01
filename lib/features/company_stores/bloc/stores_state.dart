part of 'stores_bloc.dart';

/// `unavailable` : back sans la fonction, rien à montrer.
enum StoresStatus { loading, loaded, unavailable, failure }

class StoresState extends Equatable {
  const StoresState({
    this.status = StoresStatus.loading,
    this.stores = const [],
    this.error,
    this.archivingId,
    this.actionError,
    this.refreshError,
  });

  final StoresStatus status;
  final List<StoreModel> stores;

  /// Erreur de lecture ([StoresStatus.failure]).
  final AppException? error;

  /// Magasin en cours d'archivage, `null` sinon.
  final String? archivingId;

  /// Refus du dernier archivage (`store-in-use`…), la liste restant affichée.
  /// Remis à nul par toute nouvelle action.
  final AppException? actionError;

  /// Relecture demandée par l'écran, en échec : la liste reste, l'écran
  /// propose de réessayer. Remis à nul par toute nouvelle action.
  final AppException? refreshError;

  StoresState copyWith({
    String? archivingId,
    bool clearArchiving = false,
    AppException? actionError,
    AppException? refreshError,
  }) => StoresState(
    status: status,
    stores: stores,
    error: error,
    archivingId: clearArchiving ? null : (archivingId ?? this.archivingId),
    actionError: actionError,
    refreshError: refreshError,
  );

  @override
  List<Object?> get props => [
    status,
    stores,
    error,
    archivingId,
    actionError,
    refreshError,
  ];
}
