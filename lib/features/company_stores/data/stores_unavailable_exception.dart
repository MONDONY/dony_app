/// Le back ne propose pas les magasins (fonction éteinte ou déploiement plus
/// ancien) : il répond 404 `store-not-found` sur une route sans magasin
/// précis. Jamais affichée à l'utilisateur : l'écran concerné se masque.
class StoresUnavailableException implements Exception {
  const StoresUnavailableException({this.status});

  final int? status;

  @override
  String toString() => 'StoresUnavailableException(status: $status)';
}
