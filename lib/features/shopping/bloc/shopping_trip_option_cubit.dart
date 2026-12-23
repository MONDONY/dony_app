import 'package:dony/features/shopping/data/models/trip_shopping_option.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// « Je reçois des achats en ligne » d'un trajet, lue pour son voyageur (fiche
/// du trajet, réponse à une demande). `null` : pas encore lue, ou illisible
/// (back sans cette route, compte hors du drapeau, panne) ; rien ne se montre
/// alors, et la feuille d'accord d'avant sert à répondre.
class ShoppingTripOptionCubit extends Cubit<TripShoppingOption?> {
  ShoppingTripOptionCubit(this._repository) : super(null);

  final ShoppingRepository _repository;
  String? _tripId;

  /// Lit l'option de [tripId], une seule fois par trajet.
  Future<void> load(String tripId) async {
    if (tripId.isEmpty || tripId == _tripId) return;
    _tripId = tripId;
    await refresh();
  }

  /// Relit l'option du même trajet : son adresse a quitté le carnet.
  Future<void> refresh() async {
    final tripId = _tripId;
    if (tripId == null) return;
    try {
      final option = await _repository.tripOption(tripId);
      if (!isClosed && _tripId == tripId) emit(option);
    } on Object {
      // Rien à dire : l'écran garde son comportement d'avant.
    }
  }

  /// Réglage enregistré depuis la feuille.
  void saved(TripShoppingOption option) => emit(option);
}
