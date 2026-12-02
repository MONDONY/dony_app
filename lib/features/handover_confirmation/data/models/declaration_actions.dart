/// Déclaration d'une étape du colis (`POST /tracking/{bidId}/declarations`).
enum DeclareAction {
  /// L'expéditeur a remis son colis au voyageur.
  handedOver('HANDED_OVER'),

  /// Le voyageur a livré le colis.
  delivered('DELIVERED'),

  /// L'expéditeur dit que le colis est arrivé.
  received('RECEIVED');

  const DeclareAction(this.wire);

  /// Valeur du fil.
  final String wire;

  /// Nom pour l'analytics (`handed_over`…).
  String get analytics => wire.toLowerCase();
}

/// Réponse à une déclaration ou à une question
/// (`POST /tracking/declarations/{id}/respond`).
enum RespondAction {
  notYet('NOT_YET'),
  confirm('CONFIRM'),
  deny('DENY'),
  contest('CONTEST'),
  withdraw('WITHDRAW'),
  correctToReceived('CORRECT_TO_RECEIVED'),
  acknowledge('ACKNOWLEDGE');

  const RespondAction(this.wire);

  /// Valeur du fil.
  final String wire;

  /// Nom pour l'analytics (`not_yet`…).
  String get analytics => wire.toLowerCase();
}
