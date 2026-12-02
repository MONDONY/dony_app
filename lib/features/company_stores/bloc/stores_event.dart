part of 'stores_bloc.dart';

sealed class StoresEvent extends Equatable {
  const StoresEvent();

  @override
  List<Object?> get props => [];
}

/// Lit les magasins actifs. [trackView] : l'écran « Mes magasins » s'ouvre
/// (vue et échec tracés) ; la ligne du profil, elle, ne trace rien.
/// [signalRefreshFailure] : une relecture ratée d'une liste affichée pose
/// [StoresState.refreshError] (l'écran propose de réessayer) ; sans lui, elle
/// reste silencieuse (ligne du profil).
class StoresListRequested extends StoresEvent {
  const StoresListRequested({
    this.trackView = false,
    this.signalRefreshFailure = false,
  });

  final bool trackView;
  final bool signalRefreshFailure;

  @override
  List<Object?> get props => [trackView, signalRefreshFailure];
}

/// Archive un magasin, après confirmation par l'utilisateur.
class StoreArchiveRequested extends StoresEvent {
  const StoreArchiveRequested(this.storeId);

  final String storeId;

  @override
  List<Object?> get props => [storeId];
}
