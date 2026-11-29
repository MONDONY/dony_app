/// Une autre date d'une série de trajets récurrents, servie avec la carte de la
/// série dans la recherche (`otherDates`). Seulement de quoi choisir une date :
/// l'annonce complète se charge au toucher.
class SeriesDateModel {
  const SeriesDateModel({
    required this.announcementId,
    required this.departureDate,
    this.availableKg,
    this.status = 'ACTIVE',
  });

  final String announcementId;
  final DateTime departureDate;

  /// Kilos encore disponibles ; `null` pour un trajet sans capacité en kilos.
  final double? availableKg;

  /// `ACTIVE` (réservable) ou `FULL` (complet).
  final String status;

  bool get isFull => status == 'FULL';

  /// `null` quand la ligne est inexploitable : une date illisible ne casse pas
  /// la liste, elle disparaît du bandeau.
  static SeriesDateModel? tryParse(Object? json) {
    if (json is! Map<String, dynamic>) {
      return null;
    }
    final id = json['announcementId'];
    final date = DateTime.tryParse('${json['departureDate']}');
    if (id is! String || date == null) {
      return null;
    }
    return SeriesDateModel(
      announcementId: id,
      departureDate: date,
      availableKg: (json['availableKg'] as num?)?.toDouble(),
      status: json['status'] as String? ?? 'ACTIVE',
    );
  }

  Map<String, dynamic> toJson() => {
    'announcementId': announcementId,
    'departureDate': departureDate.toIso8601String().split('T').first,
    'availableKg': availableKg,
    'status': status,
  };
}

/// Absent ou invalide sur un back antérieur : aucune autre date.
List<SeriesDateModel> seriesDatesFromJson(Object? json) {
  if (json is! List) {
    return const [];
  }
  return [for (final e in json) ?SeriesDateModel.tryParse(e)];
}

List<Map<String, dynamic>> seriesDatesToJson(List<SeriesDateModel> dates) => [
  for (final d in dates) d.toJson(),
];
