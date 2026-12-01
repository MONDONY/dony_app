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

  StoresState copyWith({
    String? archivingId,
    bool clearArchiving = false,
    AppException? actionError,
  }) => StoresState(
    status: status,
    stores: stores,
    error: error,
    archivingId: clearArchiving ? null : (archivingId ?? this.archivingId),
    actionError: actionError,
  );

  @override
  List<Object?> get props => [status, stores, error, archivingId, actionError];
}
