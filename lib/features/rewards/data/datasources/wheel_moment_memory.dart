import 'dart:convert';

import 'package:dony/features/rewards/data/models/wheel.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Fenêtres de la roue déjà ouvertes, par compte et par moment, sur ce
/// téléphone. Les limites communes (par jour, pause après « Plus tard ») sont
/// tenues par le serveur (`modalAllowed`).
///
/// Un stockage en panne ne lève jamais et fait taire la roue : mieux vaut une
/// fenêtre manquée qu'une fenêtre à chaque ouverture.
class WheelMomentMemory {
  WheelMomentMemory({Future<SharedPreferences> Function()? prefs})
    : _prefs = prefs ?? SharedPreferences.getInstance;

  final Future<SharedPreferences> Function() _prefs;

  /// Colis dont l'acceptation a déjà ouvert la roue : les plus récents.
  static const _maxParcels = 100;
  static const _opened = 'opened';
  static const _parcels = 'parcels';

  /// `APP_OPEN` déjà jugé pendant ce lancement (le shell se remonte à chaque
  /// connexion).
  bool _launchSeen = false;

  static String storageKey(String account) => 'wheel_moments_v1_$account';

  Future<Map<String, dynamic>?> _read(String account) async {
    try {
      final raw = (await _prefs()).getString(storageKey(account));
      if (raw == null) return {};
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : {};
    } on Object {
      return null;
    }
  }

  Future<void> _write(String account, Map<String, dynamic> value) async {
    try {
      await (await _prefs()).setString(storageKey(account), jsonEncode(value));
    } on Object {
      return;
    }
  }

  /// Vrai une fois par lancement, jamais à la première ouverture du compte sur
  /// ce téléphone : l'inscription ne se termine pas sur un jeu.
  Future<bool> claimAppOpen(String? account) async {
    if (_launchSeen) return false;
    _launchSeen = true;
    if (account == null) return false;
    final stored = await _read(account);
    if (stored == null) return false;
    if (stored[_opened] == true) return true;
    await _write(account, {...stored, _opened: true});
    return false;
  }

  /// La fréquence du moment autorise une fenêtre. Un colis accepté ne l'ouvre
  /// qu'une fois, quel que soit le nombre de visites de sa fiche.
  Future<bool> isDue(
    String account,
    WheelMoment moment,
    DateTime now, {
    String? bidId,
  }) async {
    final stored = await _read(account);
    if (stored == null) return false;
    if (bidId != null && _list(stored).contains(bidId)) return false;
    final days = switch (moment.frequency) {
      'ALWAYS' => 0,
      'WEEKLY' => 7,
      _ => 1,
    };
    final raw = stored[moment.moment];
    final last = raw is String ? DateTime.tryParse(raw) : null;
    if (days == 0 || last == null) return true;
    final elapsed = _day(now).difference(_day(last)).inDays;
    // Horloge du téléphone reculée : l'ancienne date ne bloque pas.
    return elapsed < 0 || elapsed >= days;
  }

  Future<void> markShown(
    String account,
    String moment,
    DateTime now, {
    String? bidId,
  }) async {
    final stored = await _read(account);
    if (stored == null) return;
    final parcels = [..._list(stored), ?bidId];
    await _write(account, {
      ...stored,
      moment: now.toUtc().toIso8601String(),
      _parcels: parcels.length > _maxParcels
          ? parcels.sublist(parcels.length - _maxParcels)
          : parcels,
    });
  }

  static List<String> _list(Map<String, dynamic> stored) =>
      (stored[_parcels] as List<dynamic>? ?? const [])
          .whereType<String>()
          .toList();

  /// Jour du calendrier du téléphone, insensible au changement d'heure.
  static DateTime _day(DateTime date) {
    final local = date.toLocal();
    return DateTime.utc(local.year, local.month, local.day);
  }
}
