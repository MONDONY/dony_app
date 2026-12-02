/// Réponse d'un lot du trajet : « Remettre les N colis »
/// (`POST /tracking/announcements/{id}/handover-to-carrier`, champ
/// `handedOver`) ou « Je suis arrivé »
/// (`POST /tracking/announcements/{id}/arrived`, champ `arrived`).
///
/// [done] : colis passés à l'étape par cet appel ; [alreadyDone] : colis du
/// trajet qui y étaient déjà (rien de créé pour eux, le lot est rejouable) ;
/// [viaStore] : arrivée faite au magasin d'arrivée (une étape
/// `STORE_ARRIVAL` par colis), faux pour la remise et pour une arrivée sans
/// magasin. Une réponse illisible vaut zéro, sans casser.
class BatchResult {
  const BatchResult({
    required this.done,
    required this.alreadyDone,
    this.viaStore = false,
  });

  final int done;
  final int alreadyDone;
  final bool viaStore;

  /// Réponse de `handover-to-carrier` : `{handedOver, alreadyDone}`.
  factory BatchResult.fromHandoverJson(Object? json) =>
      _read(json, doneKey: 'handedOver');

  /// Réponse de `arrived` : `{arrived, alreadyDone, viaStore}`.
  factory BatchResult.fromArrivedJson(Object? json) =>
      _read(json, doneKey: 'arrived');

  static BatchResult _read(Object? json, {required String doneKey}) {
    final map = json is Map ? json : const {};
    int count(Object? raw) => raw is num ? raw.toInt() : 0;
    return BatchResult(
      done: count(map[doneKey]),
      alreadyDone: count(map['alreadyDone']),
      viaStore: map['viaStore'] == true,
    );
  }
}
