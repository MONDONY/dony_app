import 'package:dony/features/matching/data/models/announcement_model.dart';

/// Capacité d'un trajet lue en valises (`SUITCASE_23KG` / `SUITCASE_32KG`).
///
/// Le fil ne porte que `capacityUnit`, `totalKg` et `availableKg` : le nombre de
/// valises se déduit du total. Un total qui n'est pas un multiple de la valise
/// (ancien trajet, saisie à la main) rend `null` : l'appelant retombe sur
/// l'affichage en kilos.
class TripCapacity {
  const TripCapacity._({
    required this.count,
    required this.unitKg,
    required this.availableKg,
    required this.externalKg,
  });

  /// Nombre de valises offertes.
  final int count;

  /// Poids d'une valise (23 ou 32 kg).
  final int unitKg;

  /// Kilos encore libres sur l'ensemble du trajet.
  final double availableKg;

  /// Kilos des colis hors Yadony, pris dans la part réservée : le back les
  /// compte déjà dans le réservé (`totalKg - availableKg`), la jauge ne fait
  /// que les colorer à part. Zéro quand le back ne les sert pas.
  final double externalKg;

  /// Lecture de [a], ou `null` quand il ne se découpe pas en valises entières.
  static TripCapacity? fromAnnouncement(AnnouncementModel a) {
    final unit = switch (a.capacityUnit) {
      'SUITCASE_23KG' => 23,
      'SUITCASE_32KG' => 32,
      _ => null,
    };
    if (unit == null || a.totalKg <= 0) {
      return null;
    }
    final count = (a.totalKg / unit).round();
    if (count < 1 || (a.totalKg - count * unit).abs() >= 0.5) {
      return null;
    }
    final total = count * unit.toDouble();
    final available = a.availableKg.clamp(0, total).toDouble();
    return TripCapacity._(
      count: count,
      unitKg: unit,
      availableKg: available,
      externalKg: (a.externalParcelKg ?? 0)
          .clamp(0, total - available)
          .toDouble(),
    );
  }

  double get totalKg => (count * unitKg).toDouble();

  /// Kilos libres de chaque valise : les colis remplissent la première, puis la
  /// suivante.
  List<double> get remainingPerSuitcase {
    var reserved = totalKg - availableKg;
    return List<double>.generate(count, (_) {
      final used = reserved < unitKg ? reserved : unitKg.toDouble();
      reserved -= used;
      return unitKg - used;
    });
  }

  /// Kilos hors Yadony de chaque valise : dans la part réservée, ils passent
  /// avant les colis Yadony (première valise d'abord).
  List<double> get externalPerSuitcase {
    var external = externalKg;
    return List<double>.generate(count, (_) {
      final taken = external < unitKg ? external : unitKg.toDouble();
      external -= taken;
      return taken;
    });
  }
}
