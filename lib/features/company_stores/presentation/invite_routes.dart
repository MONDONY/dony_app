/// Routes de l'invitation à rejoindre une équipe. Aucune ne porte le jeton
/// du lien : il reste dans `PendingInviteTokenStore`, jamais dans une URL
/// que GoRouter, Sentry ou PostHog pourraient garder.
library;

/// Aperçu d'un lien d'invitation (écrans 20 à 23).
const String kInviteRoute = '/invite';

/// « En attente de la société » après l'acceptation (écran 24).
const String kInviteWaitingRoute = '/invite/waiting';

/// Lien expiré, déjà utilisé ou annulé (écran 25).
const String kInviteInvalidRoute = '/invite/invalid';

/// Invitations reçues par pseudo (écran 10). `?linkId=` ouvre la feuille de
/// cette invitation.
const String kCompanyInvitationsRoute = '/profile/invitations';

/// Paramètre de [kCompanyInvitationsRoute] : invitation à ouvrir.
const String kCompanyInvitationLinkParam = 'linkId';

/// Paramètre de [kInviteInvalidRoute] : pourquoi le lien ne s'ouvre pas.
const String kInviteInvalidReasonParam = 'reason';

/// Le back ne propose pas la fonction : texte neutre.
const String kInviteInvalidReasonUnavailable = 'unavailable';
