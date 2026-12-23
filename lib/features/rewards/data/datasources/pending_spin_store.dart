import 'package:dony/features/rewards/data/models/wheel.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Clé d'un tour dont le résultat n'a pas encore été montré, gardée sur le
/// téléphone par compte et par roue : l'app fermée de force rejoue le même
/// tour à la prochaine ouverture. Un stockage en panne ne lève jamais, la clé
/// ne vit alors qu'en mémoire.
class PendingSpinStore {
  PendingSpinStore({Future<SharedPreferences> Function()? prefs})
    : _prefs = prefs ?? SharedPreferences.getInstance;

  final Future<SharedPreferences> Function() _prefs;

  static String storageKey(String account, WheelKind kind) =>
      'wheel_pending_spin_v1_${account}_${kind.wire}';

  Future<String?> read(String account, WheelKind kind) async {
    try {
      return (await _prefs()).getString(storageKey(account, kind));
    } on Object {
      return null;
    }
  }

  /// [key] `null` : résultat montré, ou tour refusé.
  Future<void> write(String account, WheelKind kind, String? key) async {
    try {
      final prefs = await _prefs();
      final name = storageKey(account, kind);
      await (key == null ? prefs.remove(name) : prefs.setString(name, key));
    } on Object {
      return;
    }
  }
}
