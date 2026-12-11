import 'dart:async';

import 'package:hive_flutter/hive_flutter.dart';

/// Plancher de la feuille « N avis à donner » du shell : au plus une fois
/// toutes les 24 h, à l'ouverture comme au retour au premier plan.
///
/// Horodatage propre à l'appareil, dans la box `user_prefs` (vidée à la
/// déconnexion, comme les autres préférences du compte). Remplace, pour le
/// shell, [RatingPromptTracker] qui reste le garde-fou de l'ancien chemin.
class RatingSheetThrottle {
  RatingSheetThrottle(this._prefs);

  final Box<dynamic> _prefs;

  static const storageKey = 'rating_queue_sheet_shown_at';
  static const interval = Duration(hours: 24);

  /// Vrai si la feuille n'a jamais été montrée, ou il y a au moins 24 h. Un
  /// stockage en panne rend `false` : mieux vaut une feuille manquée qu'une
  /// feuille à chaque ouverture.
  bool canShow(DateTime now) {
    final Object? raw;
    try {
      raw = _prefs.get(storageKey);
    } catch (_) {
      return false;
    }
    if (raw is! String) return true;
    final last = DateTime.tryParse(raw);
    if (last == null) return true;
    final elapsed = now.difference(last);
    // Horodatage dans le futur (horloge changée) : il ne bloque pas.
    return elapsed.isNegative || elapsed >= interval;
  }

  /// La feuille vient de s'ouvrir.
  void markShown(DateTime now) {
    try {
      unawaited(
        _prefs
            .put(storageKey, now.toUtc().toIso8601String())
            .catchError((Object _) {}),
      );
    } catch (_) {
      // Stockage indisponible : la feuille pourra revenir plus tôt.
    }
  }
}
