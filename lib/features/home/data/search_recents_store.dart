import 'package:dony/core/storage/hive_service.dart';
import 'package:dony/features/home/domain/search_mode.dart';
import 'package:equatable/equatable.dart';
import 'package:hive_flutter/hive_flutter.dart';

/// Un raccourci « Récemment » de l'écran de recherche : une recherche de
/// villes déjà faite, ou une personne déjà ouverte depuis la recherche.
class SearchRecent extends Equatable {
  const SearchRecent.corridor({
    required this.mode,
    this.departureCity,
    this.arrivalCity,
  }) : personId = null,
       personName = null;

  const SearchRecent.person({
    required this.mode,
    required String this.personId,
    required String this.personName,
  }) : departureCity = null,
       arrivalCity = null;

  static SearchRecent? fromMap(Map<dynamic, dynamic> m) {
    final mode = SearchMode.values
        .where((v) => v.name == m['mode'])
        .firstOrNull;
    if (mode == null) return null;
    if (m['personId'] case final String id) {
      return SearchRecent.person(
        mode: mode,
        personId: id,
        personName: (m['personName'] as String?) ?? '',
      );
    }
    final from = m['from'] as String?;
    final to = m['to'] as String?;
    if (from == null && to == null) return null;
    return SearchRecent.corridor(
      mode: mode,
      departureCity: from,
      arrivalCity: to,
    );
  }

  final SearchMode mode;
  final String? departureCity;
  final String? arrivalCity;

  /// Personne ouverte : voyageur (mode trajets) ou auteur d'une demande
  /// (mode colis). Le nom gardé est celui affiché (« Prénom I. »).
  final String? personId;
  final String? personName;

  bool get isPerson => personId != null;

  Map<String, Object?> toMap() => {
    'mode': mode.name,
    if (personId != null) ...{'personId': personId, 'personName': personName},
    if (departureCity != null) 'from': departureCity,
    if (arrivalCity != null) 'to': arrivalCity,
  };

  @override
  List<Object?> get props => [
    mode,
    departureCity,
    arrivalCity,
    personId,
    personName,
  ];
}

/// Raccourcis « Récemment », sur l'appareil (box Hive `user_prefs`, vidée à
/// la déconnexion). Six au plus, le plus récent d'abord, sans doublon.
class SearchRecentsStore {
  SearchRecentsStore(this._box);

  final Box<dynamic> _box;

  static const max = 6;

  List<SearchRecent> all() {
    final raw = _box.get(HiveService.kSearchRecents);
    if (raw is! List) return const [];
    return [
      for (final m in raw)
        if (m is Map) ?SearchRecent.fromMap(m),
    ];
  }

  List<SearchRecent> forMode(SearchMode mode) =>
      all().where((r) => r.mode == mode).toList();

  Future<void> add(SearchRecent recent) {
    final next = [
      recent,
      ...all().where((r) => r != recent && !_samePerson(r, recent)),
    ].take(max).map((r) => r.toMap()).toList();
    return _box.put(HiveService.kSearchRecents, next);
  }

  static bool _samePerson(SearchRecent a, SearchRecent b) =>
      a.isPerson && b.isPerson && a.personId == b.personId && a.mode == b.mode;
}
