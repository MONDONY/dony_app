import 'package:dony/features/auth/presentation/screens/first_steps_screen.dart';
import 'package:dony/features/company_stores/presentation/invite_routes.dart';
import 'package:dony/features/kyc/presentation/kyc_return_route.dart';
import 'package:dony/features/ratings/presentation/rating_routes.dart';

// Résout la route GoRouter correspondant à un type + payload de notification —
// utilisé à la fois par le tap sur push (foreground/background/terminated) et
// par le tap dans la boîte de réception in-app, pour garantir que les deux
// atterrissent toujours au même endroit pour la même notification.
//
// Les IDs sont validés comme UUID avant d'être intégrés à une route, pour
// empêcher tout path traversal via un payload FCM ou un enregistrement
// notification forgé.

final RegExp _uuidRegex = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  caseSensitive: false,
);
bool _isUuid(String? v) => v != null && _uuidRegex.hasMatch(v);

/// Onglets du shell principal — atteints via `context.go` (remplace la pile)
/// plutôt que `context.push` (empile), pour rester cohérent avec la bottom nav.
const notificationShellTabs = {
  '/home',
  '/announcements',
  '/tracking',
  '/messages',
  '/profile',
};

/// `true` si [route] doit être atteinte via `context.go` plutôt que
/// `context.push`, d'après [notificationShellTabs].
bool isShellTabRoute(String route) => notificationShellTabs.contains(route);

String? resolveNotificationRoute(String? type, Map<String, dynamic> data) {
  String? field(String key) => data[key] as String?;

  final bidId = field('bidId');
  final announcementId = field('announcementId');
  final requestId = field('requestId');
  final threadId = field('threadId');
  final cancellationId = field('cancellationId');
  final packageRequestId = field('packageRequestId');
  final conversationId = field('conversationId');
  final alertId = field('alertId');

  return switch (type) {
    // Nouvelle demande d'envoi → cette demande, ouverte par-dessus « Demandes
    // reçues » sur « À traiter ». L'ancienne cible, la page de l'annonce,
    // montrait d'abord les demandes acceptées : la nouvelle y restait cachée
    // derrière un bouton. Repli sur l'annonce pour un payload sans bidId.
    'BID_CREATED' when _isUuid(bidId) => '/demandes?bid=$bidId',
    'BID_CREATED' when _isUuid(announcementId) =>
      '/announcements/$announcementId/bids',

    // Acceptation d'un achat en ligne (`parcelKind: SHOPPING` dans les
    // données, même valeur que la fiche du colis) : l'adresse du voyageur
    // s'ouvre, avec « Commander chez [marchand] ». Commande déjà passée ou
    // colis plus loin : cet écran renvoie de lui-même à la fiche. Sans ce
    // champ, la fiche s'ouvre comme pour tout colis.
    'BID_ACCEPTED' when _isUuid(bidId) && data['parcelKind'] == 'SHOPPING' =>
      '/shopping/adresse/$bidId',
    'BID_ACCEPTED' when _isUuid(bidId) => '/bids/$bidId',
    // Remise ou livraison à confirmer (yadony-back #809) : la fiche du colis,
    // même cible que le lien du back. La fenêtre des confirmations s'ouvre
    // d'elle-même par-dessus, la notification relit la liste.
    'HANDOVER_CONFIRMATION_PENDING' when _isUuid(bidId) => '/bids/$bidId',
    // Avis après livraison (yadony-back #833) : le back n'envoie qu'un bidId
    // (jamais de ratingRequestId, le colis peut grouper plusieurs avis). La
    // fiche du colis s'ouvre, puis la file des avis passe par-dessus. Même
    // cible que le lien du back (`bids/{id}?action=rate`).
    'DELIVERY_CONFIRMED' ||
    'RATING_REQUESTED' when _isUuid(bidId) => '/bids/$bidId?action=rate',
    // Demande d'avis sans colis exploitable : la file elle-même (un avis à
    // donner reste un avis à donner). DELIVERY_CONFIRMED sans bidId n'a, lui,
    // aucune cible.
    'RATING_REQUESTED' => '$kRatingQueueRoute?source=push',
    // Rappel d'avis : la file elle-même, aucun colis visé.
    'RATING_REMINDER' => '$kRatingQueueRoute?source=reminder',
    'PAYMENT_RELEASED' when _isUuid(bidId) => '/bids/$bidId',
    'DISPUTE_OPENED' when _isUuid(bidId) => '/bids/$bidId',
    'PARCEL_REFUSED' when _isUuid(bidId) => '/bids/$bidId',
    // Supplément de prix à la remise : la demande ouvre la fiche du colis sur
    // l'encart de l'expéditeur. Le refus (voyageur) et l'expiration (voyageur
    // et expéditeur, même type) l'y ouvrent aussi : la carte du voyageur porte
    // « Le colis ne correspond pas », celle de l'expéditeur dit que la
    // demande est expirée. Les autres suites (payé, retiré, remboursé, versé)
    // ouvrent la fiche.
    'BID_SUPPLEMENT_REQUESTED' ||
    'BID_SUPPLEMENT_DECLINED' ||
    'BID_SUPPLEMENT_EXPIRED' when _isUuid(bidId) =>
      '/bids/$bidId?action=supplement',
    'BID_SUPPLEMENT_PAID' ||
    'BID_SUPPLEMENT_WITHDRAWN' ||
    'BID_SUPPLEMENT_REFUNDED' ||
    'BID_SUPPLEMENT_PAID_OUT' when _isUuid(bidId) => '/bids/$bidId',
    // Modification d'un colis accepté : la demande, son rappel et l'acceptation
    // (paiement à finir) amènent la carte de la modification à l'écran ; les
    // issues (refus, annulation, expiration, colis non apporté, remboursement)
    // ouvrent simplement la fiche.
    'BID_AMENDMENT_REQUESTED' ||
    'BID_AMENDMENT_REMINDER' ||
    'BID_AMENDMENT_ACCEPTED' when _isUuid(bidId) =>
      '/bids/$bidId?action=amendment',
    'BID_AMENDMENT_DECLINED' ||
    'BID_AMENDMENT_CANCELLED' ||
    'BID_AMENDMENT_EXPIRED' ||
    'BID_AMENDMENT_NOT_BROUGHT' ||
    'BID_AMENDMENT_REFUNDED' when _isUuid(bidId) => '/bids/$bidId',
    'BID_EXPIRED' when _isUuid(bidId) => '/bids/$bidId',
    // Demande carte jamais payée, annulée à la date limite de dépôt puis
    // supprimée : le back n'envoie plus de bidId (back #459) mais le trajet,
    // ouvert sur sa fiche publique. Sans trajet, Mes envois (onglet Suivi).
    'BID_EXPIRED' when _isUuid(announcementId) => '/traveler/$announcementId',
    'BID_EXPIRED' => '/tracking',
    'CONFIRMATION_CODE_READY' when _isUuid(bidId) => '/bids/$bidId',
    // Code de retrait bloqué après trop d'essais (FLUTTER-G1) : la fiche du
    // colis propose « Générer un nouveau code ».
    'CONFIRMATION_CODE_BLOCKED' when _isUuid(bidId) => '/bids/$bidId',
    // Le voyageur demande un nouveau code (FLUTTER-G2, back #461) : la fiche
    // du colis ouvre directement la régénération.
    'CONFIRMATION_CODE_REQUESTED' when _isUuid(bidId) =>
      '/bids/$bidId?action=new-code',
    'DELIVERY_NOSHOW_REPORTED' when _isUuid(bidId) => '/bids/$bidId',
    // Expéditeur : la déclaration d'absence qui le visait a été levée par le
    // scan de départ du voyageur (colis remis), plus rien à contester.
    'SENDER_NOSHOW_WITHDRAWN' when _isUuid(bidId) => '/bids/$bidId',
    // Demande annulée par l'expéditeur avant paiement (yadony-back, voyageur).
    'BID_CANCELLED_BEFORE_PAYMENT' when _isUuid(bidId) => '/bids/$bidId',
    // Achat en ligne : la demande du client, qui montre ce qu'il paie puis
    // ouvre l'adresse du voyageur. Autre colis : le paiement lui-même.
    'MM_PAYMENT_PENDING'
        when _isUuid(bidId) && data['parcelKind'] == 'SHOPPING' =>
      '/bids/$bidId/negotiation',
    'MM_PAYMENT_PENDING' when _isUuid(bidId) =>
      '/bids/$bidId/mobile-money/awaiting',
    'HANDOVER_REMINDER_H2' when _isUuid(bidId) => '/bids/$bidId',
    'MOBILE_MONEY_PAYMENT_CONFIRMED'
        when _isUuid(bidId) && data['parcelKind'] == 'SHOPPING' =>
      '/shopping/adresse/$bidId',
    'MOBILE_MONEY_PAYMENT_CONFIRMED' when _isUuid(bidId) => '/bids/$bidId',
    'PARCEL_RETURNED' when _isUuid(bidId) => '/bids/$bidId',
    // Trajet annulé alors que le voyageur avait déjà le colis : la fiche du
    // colis porte le code de retour (FLUTTER-FK). Sans bidId, l'historique.
    'PARCEL_RETURN_REQUIRED' when _isUuid(bidId) => '/bids/$bidId',
    'PARCEL_RETURN_REQUIRED' => '/profile/shipments/history',
    // L'expéditeur a annulé un colis déjà remis : le voyageur ouvre la fiche
    // du colis pour le rendre et saisir le code de retour (back #447 et suivante).
    // Un back qui ne l'émet pas encore ne change rien ; sans bidId, pas de route.
    'PARCEL_RETURN_TO_SENDER' when _isUuid(bidId) => '/bids/$bidId',
    'RETURN_DEADLINE_WARNING' when _isUuid(bidId) => '/bids/$bidId',
    'RETURN_DEADLINE_EXPIRED' when _isUuid(bidId) => '/bids/$bidId',
    // Trajet arrivé : le détail du colis porte les instructions de retrait.
    // Sans bidId (back antérieur à #334), repli sur l'écran générique.
    'TRIP_ARRIVED' when _isUuid(bidId) => '/bids/$bidId',
    'TRIP_RESCHEDULED' ||
    'TRIP_RESCHEDULE_KEPT' ||
    'TRIP_RESCHEDULE_WITHDRAWN' when _isUuid(bidId) => '/bids/$bidId',

    // Achat en ligne, plus de 24 h sans accord du voyageur (yadony-back,
    // lot 4) : la demande du client, où il peut en choisir un autre.
    'SHOPPING_REPLY_OVERDUE' when _isUuid(bidId) => '/bids/$bidId/negotiation',

    // Colis achat en ligne (yadony-back, lot 1) : la fiche du colis, même
    // cible que le lien `bids/{id}` du back. Aucun de ces types n'est
    // critique (pas d'ACK). Sans bidId valide, aucune route.
    'SHOPPING_FIRST_ORDER' ||
    'SHOPPING_RECEIVED' ||
    'SHOPPING_PROBLEM' ||
    'SHOPPING_DEFERRED' ||
    'SHOPPING_DEFERRED_TRAVELER' ||
    'SHOPPING_WAIT_CHOSEN' ||
    'SHOPPING_NEXT_TRIP' ||
    'SHOPPING_REMINDER' ||
    'SHOPPING_DEFERRAL_EXPIRED' ||
    'SHOPPING_DEFERRAL_EXPIRED_TRAVELER' ||
    'SHOPPING_STRAY_ARRIVAL' when _isUuid(bidId) => '/bids/$bidId',

    // Destinataire avec l'app (lot 2) : son écran « Colis à recevoir », qui
    // porte la confirmation puis les étapes et le code de retrait.
    'RECIPIENT_PARCEL_INCOMING' ||
    'RECIPIENT_PARCEL_DEPARTED' ||
    // Code de retrait prêt (lien confirmé après la remise) : même écran.
    'RECIPIENT_CODE_READY' ||
    'RECIPIENT_PARCEL_ARRIVED' ||
    'RECIPIENT_PARCEL_DELIVERED' ||
    'RECIPIENT_PARCEL_CANCELLED' ||
    'RECIPIENT_PARCEL_RESCHEDULED' ||
    // Le voyageur a modifié ses instructions de retrait après l'arrivée.
    'RECIPIENT_PICKUP_UPDATED' when _isUuid(bidId) => '/receptions/$bidId',
    // Expéditeur : le destinataire a confirmé ou refusé, le détail d'envoi
    // le dit dans l'encart « Prévenir … ».
    'RECIPIENT_CONFIRMED' ||
    'RECIPIENT_DECLINED' when _isUuid(bidId) => '/bids/$bidId',
    // Voyageur : l'expéditeur a changé de destinataire (lot 3A), le détail
    // du colis montre le nouveau.
    'RECIPIENT_CHANGED' when _isUuid(bidId) => '/bids/$bidId',
    // Expéditeur et voyageur : le destinataire s'est retiré du colis
    // (FLUTTER-9F), le détail permet de changer de destinataire.
    'RECIPIENT_WITHDRAWN' when _isUuid(bidId) => '/bids/$bidId',
    // Expéditeur : le destinataire a refusé et le voyageur demande d'en
    // désigner un autre (FLUTTER-E8) ; le détail d'envoi ouvre le changement.
    'RECIPIENT_REPLACEMENT_REQUESTED' when _isUuid(bidId) => '/bids/$bidId',
    // Ancien destinataire : il n'a plus accès au colis, on l'emmène sur
    // l'onglet Suivi (sa liste « Colis à recevoir », à jour).
    'RECIPIENT_PARCEL_REASSIGNED' => '/tracking',
    // Destinataire Yadony par invitation (lot 4). L'invité répond à la
    // demande ; l'expéditeur retrouve l'entrée « Dans Yadony » de son carnet ;
    // un colis d'un expéditeur autorisé est rattaché sans confirmation.
    'RECIPIENT_INVITATION' => '/recipient-invitations',
    'RECIPIENT_INVITATION_ACCEPTED' => '/profile/recipients',
    // Refus de l'invité : l'invitation disparaît des envoyées, le carnet
    // (rechargé à l'ouverture de l'écran) est la bonne destination.
    'RECIPIENT_INVITATION_DECLINED' => '/profile/recipients',
    // L'expéditeur l'a retiré de son carnet : il retrouve ses expéditeurs
    // autorisés, à jour (FLUTTER-8Z).
    'RECIPIENT_INVITATION_REMOVED' => '/recipient-invitations',
    'RECIPIENT_PARCEL_ANNOUNCED' when _isUuid(bidId) => '/receptions/$bidId',

    'KYC_VERIFIED' => '/kyc/status',
    'KYC_ACTION_REQUIRED' => kKycVerifyRoute,
    'DISPUTE_UPDATED' => '/disputes',
    'DISPUTE_RESOLVED' => '/disputes',

    // Offre refusée → alternatives rematch si le back en a trouvé
    'BID_REJECTED' when _isUuid(cancellationId) =>
      '/cancellations/$cancellationId/rematch',
    'BID_REJECTED' when _isUuid(bidId) => '/bids/$bidId',

    // Trajet annulé → rematch si dispo, sinon le bid concerné (le back le
    // joint désormais à chaque colis, FLUTTER-F7), sinon (back antérieur,
    // aucun id) l'historique des envois
    'TRIP_CANCELLED' when _isUuid(cancellationId) =>
      '/cancellations/$cancellationId/rematch',
    'TRIP_CANCELLED' when _isUuid(bidId) => '/bids/$bidId',
    'TRIP_CANCELLED' => '/profile/shipments/history',

    // Négociation du prix d'un TRAJET (bid_negotiation_*) : le back envoie un
    // bidId, jamais de threadId, et le préfixe `negotiation` ci-dessous ne
    // matche pas « bid_negotiation… ». Sans ces deux lignes, la proposition,
    // la contre-offre et l'acceptation du voyageur ouvraient une notification
    // inerte, alors qu'elles attendent toutes une réponse dans le fil.
    'bid_negotiation_message' when _isUuid(bidId) => '/bids/$bidId/negotiation',
    'bid_negotiation_expired' when _isUuid(bidId) => '/bids/$bidId/negotiation',
    // Prix accepté en espèces, commission Yadony à régler (FLUTTER-H7,
    // yadony-back) : le fil porte le bouton « Régler les frais de service ». Un back
    // antérieur envoie encore BID_CREATED pour ce cas, qui reste routé plus
    // haut vers la demande.
    'BID_NEGOTIATION_COMMISSION_DUE' when _isUuid(bidId) =>
      '/bids/$bidId/negotiation',

    // Négociation — les deux parties naviguent vers le thread, quel que soit le
    // sous-type. Le préfixe couvre d'un coup tous les `negotiation*` émis par le
    // back (offre, contre-offre, attente de trajet, de paiement ou de commission,
    // renoncement, expiration) : un nouveau type serveur mène désormais au fil
    // sans qu'il faille penser à l'inscrire ici. C'est cet oubli qui laissait
    // `negotiation_commission_declined` et `negotiation_commission_expired`
    // ouvrir une notification inerte, alors qu'elles annoncent justement à
    // l'utilisateur que son accord vient de tomber.
    //
    // `negotiation_deposit_pending` et `negotiation_deposit_reverted` (dépôt
    // mobile money en cours, puis renoncé) passent volontairement par ce même
    // préfixe et ouvrent le FIL, jamais l'écran d'attente : le back envoie le
    // même type à l'expéditeur et au voyageur, et rediriger le voyageur vers
    // l'écran d'attente y déclencherait une initiation de paiement interdite.
    final String t when t.startsWith('negotiation') && _isUuid(threadId) =>
      '/negotiations/$threadId',
    'request_accepted' when _isUuid(threadId) => '/negotiations/$threadId',

    // Demande expirée avant toute négociation → pas de thread, retour à la demande
    'request_expired' when _isUuid(packageRequestId) =>
      '/package-requests/$packageRequestId',

    // Voyageur invité à répondre à une demande (par un voyageur PRO, ou par
    // l'expéditeur lui-même depuis « Ma demande ») → même écran que PACKAGE_MATCH
    'TRAVELER_INVITE' || 'SENDER_INVITE' when _isUuid(requestId) =>
      '/package-requests/$requestId/public',

    // Voyageur abonné → détail de l'annonce publiée
    'TRAVELER_NEW_ANNOUNCEMENT' when _isUuid(announcementId) =>
      '/traveler/$announcementId',
    // Expéditeur → détail du trajet qui matche son alerte
    // Alerte prix d'un billet d'avion (scheduler 6 h du back) : les vols
    // trouvés par cette alerte. Sans identifiant valide, la liste des
    // alertes.
    'FLIGHT_PRICE_ALERT' when _isUuid(alertId) =>
      '/flights/alerts/$alertId/offers?source=notification',
    'FLIGHT_PRICE_ALERT' => '/flights/alerts',
    'CORRIDOR_ALERT' when _isUuid(announcementId) =>
      '/traveler/$announcementId',
    // FLUTTER-JH : de la place s'est libérée sur un trajet complet suivi →
    // son détail, d'où l'on fait sa demande.
    'TRIP_SPACE_FREED' when _isUuid(announcementId) =>
      '/traveler/$announcementId',
    // Suggestion selon les recherches (back #703) : un trajet publié sur un
    // corridor cherché sans résultat → son détail, d'où l'on réserve.
    'SEARCH_SUGGESTION' when _isUuid(announcementId) =>
      '/traveler/$announcementId',
    // Voyageur → détail du colis qui matche son alerte (push instantané)
    'CORRIDOR_ALERT' when _isUuid(requestId) =>
      '/package-requests/$requestId/public',
    // Digest quotidien : plusieurs matchs, pas d'élément unique → les
    // correspondances de l'alerte.
    'CORRIDOR_ALERT' when _isUuid(alertId) =>
      '/corridor-alerts/$alertId/matches',
    // Voyageur → détail du colis qui matche un de ses trajets
    'PACKAGE_MATCH' when _isUuid(requestId) =>
      '/package-requests/$requestId/public',

    // Voyageur → rappel sur son propre trajet en cours
    'TRIP_IN_PROGRESS' when _isUuid(announcementId) =>
      '/announcements/$announcementId/trip',
    // Voyageur → rappels de suivi (« Es-tu parti ? », « Es-tu arrivé ? ») :
    // même écran du trajet, d'où il confirme départ ou arrivée.
    'TRIP_DEPARTURE_PROMPT' || 'TRIP_ARRIVAL_PROMPT'
        when _isUuid(announcementId) =>
      '/announcements/$announcementId/trip',

    // Nouveau message → conversation précise ; repli sur la liste si l'id manque
    'NEW_MESSAGE' when _isUuid(conversationId) =>
      '/conversations/$conversationId',
    'NEW_MESSAGE' => '/messages',
    // Appel audio manqué : la conversation, d'où l'on peut rappeler.
    'CALL_MISSED' when _isUuid(conversationId) =>
      '/conversations/$conversationId',
    'CALL_MISSED' => '/messages',

    // Automatisations voyageur — même cible que la notif métier équivalente :
    // une alerte de capacité parle d'un trajet à moi, une offre de dernière
    // minute d'une offre reçue. Sans ces trois lignes, le tap ne menait nulle
    // part et la notification restait un cul-de-sac dans la boîte de réception.
    'automation_capacity_free' when _isUuid(announcementId) =>
      '/announcements/$announcementId/trip',
    'automation_last_minute' when _isUuid(bidId) => '/bids/$bidId',
    // Expéditeur fidèle → détail du trajet publié, comme CORRIDOR_ALERT
    'automation_loyal_sender' when _isUuid(announcementId) =>
      '/traveler/$announcementId',

    // Colis hors Yadony (lot 2 app). Question « Avez-vous livré ? » : l'écran
    // Trajet du voyageur, où il voit ses colis (le deeplink du back vise la
    // fiche publique `traveler/{trajet}`, voir `routeForNotification`). La
    // fenêtre des confirmations s'ouvre d'elle-même par-dessus.
    'EXTERNAL_DELIVERY_QUESTION' when _isUuid(announcementId) =>
      '/announcements/$announcementId/trip',
    // Étape franchie d'un colis hors Yadony (voyageur → expéditeur, ou →
    // destinataire) : Mes colis, qui liste les deux rôles. Le back ne pose
    // aucun deeplink ; l'identifiant du colis est validé, pas intégré.
    'EXTERNAL_PARCEL_UPDATE' || 'EXTERNAL_PARCEL_RECIPIENT_UPDATE'
        when _isUuid(field('externalParcelId')) =>
      '/envois',

    'ACCOUNT_SUSPENDED' => '/account/disabled',
    // Relance d'un onboarding Connect abandonné : la seule action utile est de
    // le reprendre, on ouvre donc directement l'écran d'inscription.
    'STRIPE_ONBOARDING_INCOMPLETE' => '/connect/onboarding/intro',
    // Relance « première action » après KYC : les premiers pas adaptés à
    // l'intention (trajets ou colis de la ligne).
    'FIRST_ACTION_REMINDER' => firstStepsRoute,
    'CARD_EXPIRING' => '/payments/commission-method',
    // Recharge mobile money confirmée ou refusée (types en minuscules, tels
    // qu'envoyés par le back) : le portefeuille montre le solde et la ligne
    // de la recharge.
    'wallet_topup_confirmed' || 'wallet_topup_failed' => '/payments/wallet',
    // Suivi du virement Stripe vers la banque (arrivé, échoué, en cours…) :
    // « Mon argent » montre l'étape de chaque colis. Préfixe plutôt que liste
    // fermée, le back pourra ajouter une étape sans casser le routage.
    final String t when t.startsWith('BANK_PAYOUT_') => '/payments/money',
    // Un filleul a fait son premier envoi : la récompense est à choisir sur
    // l'écran Parrainage (yadony-back #528).
    'REFERRAL_REWARD_AVAILABLE' => '/profile/referral',
    // Rappel choisi par la personne : ses tours sont de nouveau jouables.
    'WHEEL_READY' => '/profile/wheel',
    // Bienvenue du filleul (yadony-back #774) : le code de parrainage et la
    // réduction de -5 % sur le premier envoi sont dans le texte ; la
    // notification mène au début de l'envoi d'un colis. Le type suffit, le
    // champ `route` de la push n'est pas lu.
    'REFERRAL_WELCOME' => '/parcels/send-intro',
    // Affiche de « Ma vitrine » validée ou refusée par l'équipe (lot B du
    // profil du voyageur pro) : l'écran dit l'état et le motif.
    'VITRINE_POSTER_APPROVED' ||
    'VITRINE_POSTER_REJECTED' => '/profile/vitrine',
    // Décision de l'équipe sur la demande GP Pro (yadony-back #560) : l'écran
    // GP Pro montre le badge, le motif d'un refus ou d'un retrait.
    'GP_PRO_APPROVED' ||
    'GP_PRO_REJECTED' ||
    'GP_PRO_REVOKED' ||
    // « Confirmez votre statut » (yadony-back lot 4) : le voyageur répond
    // Particulier ou GP Pro depuis l'écran GP Pro.
    'TRAVELER_STATUS_CONFIRMATION' => '/profile/gp-pro',

    // Déclaration DAC7 (yadony-back lot 3b) : la demande d'informations
    // fiscales et le récapitulatif annuel ouvrent le même écran, d'où le
    // voyageur renseigne ou relit (forme masquée) ses informations. Jamais
    // bloquant : l'écran se ferme seul si le voyageur n'est pas concerné.
    // Collecte ciblée (yadony-back #730) : `scope: RESIDENCE_COUNTRY` = demande
    // du pays seul (l'écran le demande d'après le statut lu, le paramètre ne
    // sert qu'à l'analytique).
    'TAX_INFO_REQUEST' when field('scope') == 'RESIDENCE_COUNTRY' =>
      '/profile/tax-info?scope=residence',
    'TAX_INFO_REQUEST' || 'TAX_STATEMENT' => '/profile/tax-info',

    // Message de l'équipe support → détail du ticket si l'id est valide,
    // sinon la liste des tickets.
    'SUPPORT_MESSAGE' when _isUuid(field('ticketId')) =>
      '/support/tickets/${field('ticketId')}',
    'SUPPORT_MESSAGE' => '/support',

    // Invitation par pseudo à rejoindre l'équipe d'une société (yadony-back
    // #805) : l'écran des invitations ouvre la feuille de celle-ci.
    'COMPANY_INVITATION' when _isUuid(field('linkId')) =>
      '$kCompanyInvitationsRoute?$kCompanyInvitationLinkParam=${field('linkId')}',
    'COMPANY_INVITATION' => kCompanyInvitationsRoute,

    // PROMO et types inconnus : aucune cible connue, reste sur l'inbox
    _ => null,
  };
}
