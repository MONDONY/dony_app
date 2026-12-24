import 'dart:async';
import 'dart:convert';

import 'package:dony/core/storage/form_draft_store.dart';
import 'package:flutter/foundation.dart';

/// Articles déjà mis dans le panier de la boutique, cochés par le client
/// pendant qu'il commande pour un colis : gardés par colis, chiffrés sur le
/// téléphone, 7 jours après le dernier geste sur ce colis. Le téléphone peut
/// fermer l'app pendant la commande sans faire recommencer la liste.
///
/// Écrit sous le compte connecté : un autre compte ne les lit jamais. Seuls des
/// identifiants sont gardés, jamais un nom ni un lien d'article. Toute erreur
/// du trousseau est avalée : les cases marchent alors le temps de l'écran.
class ShoppingCartChecksVault {
  ShoppingCartChecksVault({
    required FormDraftStorage storage,
    required String? Function() currentUid,
    DateTime Function()? clock,
  }) : _storage = storage,
       _currentUid = currentUid,
       _clock = clock ?? DateTime.now;

  static const maxAge = Duration(days: 7);

  static const _key = 'shopping_cart_checks';
  static const _formatVersion = 1;

  final FormDraftStorage _storage;
  final String? Function() _currentUid;
  final DateTime Function() _clock;

  /// Accès au trousseau, un par un : deux cases cochées de suite ne
  /// s'effacent pas l'une l'autre.
  Future<void> _last = Future.value();

  /// Avance à chaque [forget] : une écriture demandée avant ne réécrit rien.
  int _generation = 0;

  /// Articles cochés de [bidId], vide si rien n'est gardé ou s'ils sont trop
  /// vieux.
  Future<Set<String>> read(String bidId) async {
    var checked = const <String>{};
    await _enqueue('read', () async {
      checked = (await _readAll())[bidId]?.items ?? const <String>{};
    });
    return checked;
  }

  /// Remplace les articles cochés de [bidId] ; vide, le colis est oublié.
  Future<void> write(String bidId, Set<String> checked) {
    final generation = _generation;
    final uid = _uid();
    return _enqueue('write', () async {
      if (uid == null || uid != _uid() || generation != _generation) return;
      final all = await _readAll();
      if (checked.isEmpty) {
        all.remove(bidId);
      } else {
        all[bidId] = (items: checked, savedAt: _clock());
      }
      if (generation != _generation) return;
      if (all.isEmpty) return _storage.delete(_key);
      return _storage.write(
        _key,
        jsonEncode({
          'v': _formatVersion,
          'uid': uid,
          'parcels': {
            for (final MapEntry(:key, :value) in all.entries)
              key: {
                'savedAt': value.savedAt.toIso8601String(),
                'items': value.items.toList(),
              },
          },
        }),
      );
    });
  }

  /// Efface tout (déconnexion, changement de compte). Ne lève jamais.
  Future<void> forget() {
    _generation++;
    return _enqueue('forget', () => _storage.delete(_key));
  }

  /// Colis gardés de ce compte, sans ceux de plus de 7 jours.
  Future<Map<String, ({Set<String> items, DateTime savedAt})>>
  _readAll() async {
    final uid = _uid();
    final raw = uid == null ? null : await _storage.read(_key);
    if (raw == null) return {};
    final Object? json;
    try {
      json = jsonDecode(raw);
    } on FormatException {
      return {};
    }
    if (json is! Map<String, dynamic> ||
        json['v'] != _formatVersion ||
        json['uid'] != uid) {
      return {};
    }
    final parcels = json['parcels'];
    if (parcels is! Map<String, dynamic>) return {};
    final kept = <String, ({Set<String> items, DateTime savedAt})>{};
    for (final MapEntry(:key, :value) in parcels.entries) {
      if (value is! Map<String, dynamic>) continue;
      final savedAt = DateTime.tryParse('${value['savedAt']}');
      final items = value['items'];
      if (savedAt == null ||
          _clock().difference(savedAt) > maxAge ||
          items is! List) {
        continue;
      }
      kept[key] = (items: items.whereType<String>().toSet(), savedAt: savedAt);
    }
    return kept;
  }

  Future<void> _enqueue(String action, Future<void> Function() run) =>
      _last = _last.then((_) async {
        try {
          await run();
        } on Object catch (e) {
          debugPrint('ShoppingCartChecksVault.$action: ${e.runtimeType}');
        }
      });

  String? _uid() {
    final uid = _currentUid();
    return uid == null || uid.isEmpty ? null : uid;
  }
}
