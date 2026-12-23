import 'dart:async';

import 'package:dony/core/storage/hive_service.dart';
import 'package:dony/features/shopping/domain/shopping_destination.dart';

/// Dernière ville de livraison choisie en tête du Shopping, gardée sur le
/// téléphone (Hive `user_prefs`) et en mémoire (Hive absent ou en panne : pour
/// la session). Effacée à la déconnexion (`resetShoppingSessionMemory`) : le
/// compte suivant repart de la sienne.
class ShoppingDestinationMemory {
  ShoppingDestinationMemory({HiveService? hive}) : _hive = hive;

  final HiveService? _hive;
  ShoppingDestination? _session;

  ShoppingDestination? get last {
    final session = _session;
    if (session != null) return session;
    try {
      return ShoppingDestination.fromJsonOrNull(
        _hive?.userPrefs.get(HiveService.kShoppingDestination),
      );
    } catch (_) {
      return null;
    }
  }

  /// Ville affichée par l'accueil, pour la session seulement : celle du profil
  /// n'est pas un choix à garder d'un lancement à l'autre.
  void use(ShoppingDestination destination) => _session = destination;

  void remember(ShoppingDestination destination) {
    _session = destination;
    try {
      unawaited(
        _hive?.userPrefs
            .put(HiveService.kShoppingDestination, destination.toJson())
            .catchError((Object _) {}),
      );
    } catch (_) {
      // Stockage en panne : la mémoire de session suffit.
    }
  }

  void reset() {
    _session = null;
    try {
      unawaited(
        _hive?.userPrefs
            .delete(HiveService.kShoppingDestination)
            .catchError((Object _) {}),
      );
    } catch (_) {
      // Rien à effacer.
    }
  }
}
