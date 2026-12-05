import 'package:dony/features/tracking/data/models/offline_queue_entry.dart';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

/// Gestes de la file hors ligne refusés pour de bon au rejeu (403
/// `wrong-store`, `storekeeper-kyc-required`, 404), rangés dans
/// `user_prefs` : l'écran de la file les montre jusqu'à « Compris ». Propre
/// au compte : vidé avec la box à la déconnexion.
class BlockedQueueNotices {
  const BlockedQueueNotices(this._box);

  final Box _box;

  /// Clé dans `user_prefs`.
  static const key = 'tracking_blocked_entries';

  List<BlockedQueueEntry> list() {
    final raw = _box.get(key);
    if (raw is! List) return const [];
    return [for (final item in raw) ?BlockedQueueEntry.fromJson(item)];
  }

  Listenable get changes => _box.listenable(keys: [key]);

  Future<void> add(BlockedQueueEntry entry) async {
    final known = list();
    if (known.contains(entry)) return;
    await _box.put(key, [
      for (final other in known) other.toJson(),
      entry.toJson(),
    ]);
  }

  /// L'utilisateur a lu le message : il disparaît.
  Future<void> dismiss(BlockedQueueEntry entry) => _box.put(key, [
    for (final other in list())
      if (other != entry) other.toJson(),
  ]);
}
