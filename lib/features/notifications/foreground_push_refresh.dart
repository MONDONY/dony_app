/// Ce qu'une push reçue application ouverte doit faire recharger.
///
/// Toutes les pushs rechargeaient le fil de notifications et les deux listes
/// de l'onglet Activités, y compris un simple message de chat, qui n'ajoute
/// rien au fil (push seule côté serveur, la messagerie a son propre compteur).
class ForegroundPushRefresh {
  const ForegroundPushRefresh({
    required this.notificationFeed,
    required this.activityIndicators,
    this.profile = false,
    this.referral = false,
    this.envois = false,
    this.vitrine = false,
  });

  /// Le fil et le compteur de la cloche (`NotificationsLoadRequested`).
  final bool notificationFeed;

  /// Demandes reçues et négociations actives de l'onglet Activités.
  final bool activityIndicators;

  /// Le profil du compte (`AuthProfileRefreshRequested`) : une coupure de
  /// messagerie posée par un administrateur doit apparaître dans les
  /// conversations sans relancer l'app (FLUTTER-CT/CV).
  final bool profile;

  /// L'écran Parrainage (`ReferralLoadRequested`) : une récompense vient de
  /// se débloquer, sa carte doit apparaître sans relancer l'écran.
  final bool referral;

  /// Mes colis (`EnvoisRefreshNotifier`) : un colis hors Yadony vient de
  /// changer d'étape, la liste doit le montrer sans relancer l'écran.
  /// « Ma vitrine » : affiche validée ou refusée par l'équipe.
  final bool vitrine;

  final bool envois;

  /// [type] est le champ `type` des données de la push, `null` s'il manque :
  /// on recharge alors tout, faute de savoir.
  factory ForegroundPushRefresh.forType(String? type) => switch (type) {
    'NEW_MESSAGE' => const ForegroundPushRefresh(
      notificationFeed: false,
      activityIndicators: false,
    ),
    'MESSAGING_MUTED' => const ForegroundPushRefresh(
      notificationFeed: true,
      activityIndicators: false,
      profile: true,
    ),
    // Décision de l'équipe sur la demande GP Pro : le statut et le badge du
    // profil changent, ils doivent suivre sans relancer l'app.
    'GP_PRO_APPROVED' ||
    'GP_PRO_REJECTED' ||
    'GP_PRO_REVOKED' => const ForegroundPushRefresh(
      notificationFeed: true,
      activityIndicators: false,
      profile: true,
    ),
    'SUPPORT_MESSAGE' => const ForegroundPushRefresh(
      notificationFeed: true,
      activityIndicators: false,
    ),
    // Push seule côté serveur : aucune ligne dans le fil, rien à recharger.
    'WHEEL_READY' => const ForegroundPushRefresh(
      notificationFeed: false,
      activityIndicators: false,
    ),
    'REFERRAL_REWARD_AVAILABLE' => const ForegroundPushRefresh(
      notificationFeed: true,
      activityIndicators: false,
      referral: true,
    ),
    // Colis hors Yadony : ni demande ni négociation, donc pas de compteur
    // d'activité ; Mes colis suit. La question de livraison n'a pas de cas
    // propre : la fenêtre des confirmations écoute déjà les pushs.
    'EXTERNAL_PARCEL_UPDATE' ||
    'EXTERNAL_PARCEL_RECIPIENT_UPDATE' => const ForegroundPushRefresh(
      notificationFeed: true,
      activityIndicators: false,
      envois: true,
    ),
    'VITRINE_POSTER_APPROVED' ||
    'VITRINE_POSTER_REJECTED' => const ForegroundPushRefresh(
      notificationFeed: true,
      activityIndicators: false,
      vitrine: true,
    ),
    _ => const ForegroundPushRefresh(
      notificationFeed: true,
      activityIndicators: true,
    ),
  };
}
