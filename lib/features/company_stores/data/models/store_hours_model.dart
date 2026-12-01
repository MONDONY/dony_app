/// Une plage d'ouverture d'un jour : `open` et `close` au format `HH:mm`.
/// Une fermeture à minuit s'écrit `00:00` (le back relit `24:00` pareil).
class StoreHoursRange {
  const StoreHoursRange({required this.open, required this.close});

  factory StoreHoursRange.fromJson(Map<String, dynamic> json) =>
      StoreHoursRange(
        open: json['open'] as String? ?? '',
        close: json['close'] as String? ?? '',
      );

  final String open;
  final String close;

  Map<String, dynamic> toJson() => {'open': open, 'close': close};

  @override
  bool operator ==(Object other) =>
      other is StoreHoursRange && other.open == open && other.close == close;

  @override
  int get hashCode => Object.hash(open, close);
}

/// Horaires d'un magasin : sept jours (`monday` à `sunday`), chacun une liste
/// de plages (trois au plus côté back). Liste vide ou jour absent = fermé.
class StoreHoursModel {
  const StoreHoursModel([this.days = const {}]);

  static const List<String> dayKeys = [
    'monday',
    'tuesday',
    'wednesday',
    'thursday',
    'friday',
    'saturday',
    'sunday',
  ];

  /// Lit les horaires du back ; tout ce qui n'est pas lisible devient « fermé ».
  factory StoreHoursModel.fromJson(Object? json) {
    if (json is! Map) return const StoreHoursModel();
    final days = <String, List<StoreHoursRange>>{};
    for (final key in dayKeys) {
      final raw = json[key];
      days[key] = raw is List
          ? raw
                .whereType<Map>()
                .map((r) => StoreHoursRange.fromJson(r.cast<String, dynamic>()))
                .toList()
          : const [];
    }
    return StoreHoursModel(days);
  }

  final Map<String, List<StoreHoursRange>> days;

  List<StoreHoursRange> rangesFor(String dayKey) => days[dayKey] ?? const [];

  /// Les sept jours, toujours, pour que le back remplace les horaires entiers.
  Map<String, dynamic> toJson() => {
    for (final key in dayKeys)
      key: rangesFor(key).map((r) => r.toJson()).toList(),
  };

  @override
  bool operator ==(Object other) =>
      other is StoreHoursModel &&
      dayKeys.every((k) => _same(rangesFor(k), other.rangesFor(k)));

  @override
  int get hashCode =>
      Object.hashAll(dayKeys.expand((k) => [k, Object.hashAll(rangesFor(k))]));

  static bool _same(List<StoreHoursRange> a, List<StoreHoursRange> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
