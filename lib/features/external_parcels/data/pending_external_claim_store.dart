import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Jeton d'un lien de suivi de colis hors Yadony (`https://yadony.com/c/{jeton}`
/// ou `yadony://external-parcel?token=…`), gardé le temps de se connecter ou
/// de s'inscrire, puis consommé une seule fois par l'écran Suivi
/// (`ExternalParcelClaimCubit.claimToken`).
///
/// Le jeton rattache un colis au compte qui l'envoie au serveur : il ne
/// quitte jamais ce store pour une route, une analytics, un journal ou un
/// message. `toString` ne le montre jamais.
///
/// Les écrans qui attendent un jeton écoutent le store ([addListener]) :
/// un lien qui arrive pendant que Suivi est déjà ouvert est consommé tout de
/// suite, sans attendre une nouvelle ouverture de l'écran.
class PendingExternalClaimStore extends ChangeNotifier {
  PendingExternalClaimStore({
    Future<SharedPreferences> Function()? prefs,
    DateTime Function()? now,
  }) : _prefs = prefs ?? SharedPreferences.getInstance,
       _now = now ?? DateTime.now {
    _loading = _load();
  }

  static const _tokenKey = 'pending_external_claim_token';
  static const _savedAtKey = 'pending_external_claim_saved_at';

  /// Un lien non consommé en 7 jours est oublié (même durée que les liens
  /// d'invitation) : le compte qui se connecte plus tard sur ce téléphone ne
  /// rattache pas un colis vieux d'un mois.
  static const maxAge = Duration(days: 7);

  /// Le serveur émet 32 octets en base64url sans remplissage (43 caractères) ;
  /// la forme exacte reste jugée par lui (tout refus rend le même 403
  /// `external-parcel-not-yours`, que l'écran explique). Ici : jamais vide,
  /// jamais plus de 64 caractères, jamais de `/`, `.` ni `%`.
  static final RegExp _pattern = RegExp(r'^[A-Za-z0-9_-]{1,64}$');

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

  /// Garde [token] (le dernier lien reçu remplace le précédent) et prévient
  /// les écouteurs.
  Future<void> save(String token) async {
    final normalized = normalize(token);
    if (normalized == null) return;
    _token = normalized;
    _savedAt = _now();
    notifyListeners();
    try {
      final prefs = await _prefs();
      await prefs.setString(_tokenKey, normalized);
      await prefs.setInt(_savedAtKey, _savedAt!.millisecondsSinceEpoch);
    } catch (_) {
      // Stockage indisponible : la valeur en mémoire suffit pour la session.
    }
  }

  /// Rend le jeton en attente et l'efface aussitôt : il n'est consommé
  /// qu'une fois, même si deux écrans l'attendent. `null` sans jeton valable.
  String? take() {
    final token = current;
    if (token == null) return null;
    unawaited(clear());
    return token;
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
        notifyListeners();
      }
    } catch (_) {
      // Lecture impossible : aucun jeton en attente.
    }
  }

  @override
  String toString() => 'PendingExternalClaimStore(pending: ${_token != null})';
}
