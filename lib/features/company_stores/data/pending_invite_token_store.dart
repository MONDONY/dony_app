import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

/// Jeton d'un lien d'invitation d'équipe (`https://yadony.com/i/{jeton}` ou
/// `yadony://invite?token=…`), gardé le temps de se connecter, de
/// s'inscrire ou de vérifier son identité.
///
/// Le jeton donne accès à une invitation : il ne quitte jamais ce store pour
/// une route, une analytics, un journal ou un message. Gardé 7 jours (la
/// durée de vie du lien côté back), effacé après l'acceptation ou le refus.
/// `toString` ne le montre jamais.
class PendingInviteTokenStore {
  PendingInviteTokenStore({
    Future<SharedPreferences> Function()? prefs,
    DateTime Function()? now,
  }) : _prefs = prefs ?? SharedPreferences.getInstance,
       _now = now ?? DateTime.now {
    _loading = _load();
  }

  static const _tokenKey = 'pending_company_invite_token';
  static const _savedAtKey = 'pending_company_invite_saved_at';

  /// Durée de vie d'un lien d'invitation côté back.
  static const maxAge = Duration(days: 7);

  /// 32 octets aléatoires en base64url sans remplissage (43 caractères) ;
  /// marge pour un format futur, jamais de `/`, `.` ni `%`.
  static final RegExp _pattern = RegExp(r'^[A-Za-z0-9_-]{16,128}$');

  final Future<SharedPreferences> Function() _prefs;
  final DateTime Function() _now;
  late final Future<void> _loading;
  String? _token;
  DateTime? _savedAt;

  /// Jeton en attente et encore valable, ou `null`.
  String? get current {
    final token = _token;
    final savedAt = _savedAt;
    if (token == null) return null;
    if (savedAt != null && _now().difference(savedAt) > maxAge) {
      unawaited(clear());
      return null;
    }
    return token;
  }

  /// Attend la fin de la lecture initiale.
  Future<void> get ready => _loading;

  /// [raw] s'il a la forme d'un jeton, `null` sinon.
  static String? normalize(String? raw) {
    if (raw == null) return null;
    final token = raw.trim();
    return _pattern.hasMatch(token) ? token : null;
  }

  Future<void> save(String token) async {
    final normalized = normalize(token);
    if (normalized == null) return;
    _token = normalized;
    _savedAt = _now();
    try {
      final prefs = await _prefs();
      await prefs.setString(_tokenKey, normalized);
      await prefs.setInt(_savedAtKey, _savedAt!.millisecondsSinceEpoch);
    } catch (_) {
      // Stockage indisponible : la valeur en mémoire suffit pour la session.
    }
  }

  Future<void> clear() async {
    _token = null;
    _savedAt = null;
    try {
      final prefs = await _prefs();
      await prefs.remove(_tokenKey);
      await prefs.remove(_savedAtKey);
    } catch (_) {
      // Rien à faire : la mémoire est déjà vidée.
    }
  }

  Future<void> _load() async {
    try {
      final prefs = await _prefs();
      final stored = normalize(prefs.getString(_tokenKey));
      final savedAt = prefs.getInt(_savedAtKey);
      if (stored == null || savedAt == null) return;
      final at = DateTime.fromMillisecondsSinceEpoch(savedAt);
      if (_now().difference(at) > maxAge) {
        // Un `save` arrivé pendant la lecture n'est pas effacé.
        if (_token == null) await clear();
        return;
      }
      // Un `save` arrivé pendant la lecture garde la main.
      if (_token == null) {
        _token = stored;
        _savedAt = at;
      }
    } catch (_) {
      // Lecture impossible : aucun jeton en attente.
    }
  }

  @override
  String toString() => 'PendingInviteTokenStore(pending: ${_token != null})';
}
