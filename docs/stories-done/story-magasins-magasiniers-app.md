# Story Magasins et magasiniers (Flutter)
**Date:** 2026-12-02 | **Status:** ✅ Complète côté app (branche `feature/magasins-magasiniers-app`, rien poussé ni fusionné ; le drapeau back est éteint)

## Résumé

Une société GP Pro peut déclarer des magasins (lieu de dépôt au départ, lieu de retrait à l'arrivée), inviter des magasiniers et des voyageurs dans « Mon équipe », choisir un magasin de départ et d'arrivée par trajet. Le magasinier reçoit, remet et livre les colis au guichet ; le voyageur d'équipe ne scanne rien. PR back jumelle : `yadony-back` branche `feature/magasins-magasiniers` (sur la PR société #805), contrat décrit dans `docs/stories-done/story-magasins-magasiniers-back.md` du back. Cette PR app se fusionne APRÈS la PR back.

Mots de l'interface (validés) : « Magasinier » / « magasinière », « Mes magasins », « Mon équipe », « Colis reçu », « Remettre ce colis », « Remettre les {n} colis », « Colis livré », « J'ai pris les colis », « Je suis arrivé », « À recevoir », « À livrer ». Seules les étapes de magasin (`step` `STORE_ARRIVAL` ou `storeName` présent) prennent le libellé du back (`stepLabel`, avec le nom du magasin) ; toutes les autres étapes gardent les libellés de l'app d'avant les magasins, car le back envoie `stepLabel` à tous, drapeau éteint compris.

## Fichiers créés / modifiés

- `lib/features/company_stores/` (`bloc/` + `data/` + `presentation/`) : magasins, équipe, activités d'un membre, invitation par lien, invitations reçues par pseudo.
- `lib/features/store_work/` : espace du magasinier (appartenances, bloc « Je travaille pour », colis du magasin, passages au guichet, livraison, WhatsApp, problème) et « Mes trajets à faire » du voyageur d'équipe.
- Modifiés : `lib/app/router.dart` (routes ci-dessous), `lib/app/invite_deep_link.dart` et `lib/app/app.dart` (liens d'invitation), `lib/core/network/api_client.dart` (`ForbiddenException.extensions`), `lib/core/error/error_catalog` (codes du contrat), `lib/core/services/analytics_events.dart`, `lib/core/di/injection.dart`, `lib/features/tracking/` (étape STORE_ARRIVAL, file hors ligne avec `kind`, libellés du back), `lib/features/matching/` (lieux d'une fiche colis, téléphone du magasin pour l'expéditeur), `lib/features/profile/` (lignes « Mes magasins » et « Mon équipe » de la section GP Pro de Moi, bannière des invitations), profil public d'une société (section MAGASINS), création de trajet (magasins et « Voyageur du trajet »).
- `lib/l10n/app_{fr,en}.arb` et `test/l10n/all_messages_catalog.g.dart` (régénéré).
- `CLAUDE.md` : lignes d'analytics des nouveaux événements.
- Fiches de l'assistant, côté back : `assistant/kb/{fr,en}/magasins-magasiniers.md` et routes ajoutées à `societe-voyageurs.md` (commit local sur la branche back).

## Comment ça fonctionne

### Écrans et routes (`lib/app/router.dart`)

| Route | Écran | Qui |
|-------|-------|-----|
| `/profile/stores` (+ `new`, `:id/edit`) | Mes magasins, formulaire d'un magasin | société |
| `/profile/team` (+ `:linkId/activity`) | Mon équipe, activités d'un membre | société |
| `/profile/invitations` | Invitations reçues par pseudo (`?linkId=` ouvre la feuille) | tout compte |
| `/invite`, `/invite/waiting`, `/invite/invalid` | Invitation par lien : aperçu, attente, lien invalide. Le jeton n'est jamais dans une route (`PendingInviteTokenStore`) | tout compte |
| `/work/stores/:storeId/parcels` | Colis du magasin (onglets À recevoir / À livrer, `?tab=`) | magasinier |
| `/tracking/store/:storeId` et `.../deliver/:bidId` | Suivi en mode magasin, livraison au destinataire | magasinier |
| `/work/carrier-trips` (+ `/:announcementId`) | Mes trajets à faire, Mon trajet | voyageur d'équipe |

Bloc « Je travaille pour {société} » dans Activités (tuiles « Colis à recevoir », « Colis à livrer », « Scanner un colis »). La barre du bas est inchangée.

### Flux

1. La société crée ses magasins (nom, adresse, horaires, téléphone facultatif), puis invite par lien WhatsApp (valable une fois et 7 jours) ou par pseudo. Une personne qui a accepté un lien apparaît dans « À confirmer » : la société confirme ou refuse.
2. À la création d'un trajet, la société choisit un magasin de départ et d'arrivée et, si elle veut, un voyageur du trajet.
3. Magasinier : « Colis reçu » (départ), « Remettre ce colis » ou « Remettre les {n} colis », « Colis reçu » (arrivée), puis « Colis livré » avec le code à 6 chiffres du destinataire. « Prévenir par WhatsApp » ouvre l'URL `wa.me` donnée par le back au toucher. « Signaler un problème » : abîmé, ouvert, mauvais colis, manquant, photo facultative.
4. Voyageur d'équipe : « J'ai pris les colis » et « Je suis arrivé », facultatifs (le premier qui appuie compte, lui ou le magasinier).

### Règles

- **Vie privée :** jamais de téléphone de client, de montant ni de nom complet pour le voyageur ou le magasinier (prénom et initiale seulement). Le numéro du destinataire n'arrive jamais dans l'app. Le téléphone d'un magasin n'est montré que dans la fiche colis de l'expéditeur.
- **Annulation de 10 s** (« Annuler ») pour « Colis reçu » et « Remettre ce colis » (et les lots) ; la livraison ne se défait pas (confirmation « Oui, livrer le colis »).
- **Code de livraison :** 3 essais, puis bloqué ; l'expéditeur en crée un nouveau. Le nombre d'essais restants est borné à 3.
- **Hors ligne :** DEPART, TRANSIT, STORE_ARRIVAL et les lots passent par la file Hive avec `offlineTimestamp` (les entrées existantes sans champ `kind` restent des scans `POST /tracking/events`) ; `confirm-delivery` n'entre jamais en file ; un colis absent de la liste se cherche avec le réseau. Refus définitif (403 `wrong-store`, `storekeeper-kyc-required`, 404) : l'entrée est retirée et le magasinier prévenu (« Non envoyés »).
- **Ancien back :** tout champ nouveau est facultatif ; une étape inconnue ne casse rien ; un 404 `store-not-found` (ou route absente) veut dire fonction absente : l'écran se referme ou la ligne est masquée, sans erreur.
- **Identité :** un magasinier doit être vérifié pour scanner ; il peut accepter une invitation avant et vérifie ensuite.

### Événements analytics (nommés dans `AnalyticsEvents`, émis par les BLoC)

`company_stores_viewed`, `company_stores_load_failed`, `company_store_saved`, `company_store_save_failed`, `company_store_form_invalid`, `company_store_archived`, `company_store_archive_failed` · `company_team_viewed`, `company_team_load_failed`, `company_team_member_invited`, `company_team_invite_failed`, `company_team_member_confirmed`, `company_team_member_rejected`, `company_team_member_removed`, `company_team_store_changed`, `company_team_invite_link_revoked`, `company_team_action_failed`, `company_team_activity_viewed`, `company_team_activity_load_failed`, `company_team_invite_link_shared`, `company_team_invite_link_failed` · `company_invite_link_opened`, `company_invite_preview_viewed`, `company_invite_invalid`, `company_invite_accepted`, `company_invite_kyc_required`, `company_invite_verify_tapped`, `company_invite_refused`, `company_invite_failed`, `company_invitation_banner_shown`, `company_invitation_answered`, `company_invitation_answer_failed` · `store_work_block_shown`, `store_work_parcels_opened`, `store_work_scan_opened`, `store_parcels_viewed`, `store_parcels_tab_changed`, `store_parcels_searched`, `store_parcels_load_failed`, `store_parcel_identified`, `store_parcel_identify_failed`, `store_passage_confirmed`, `store_passage_already_done`, `store_passage_refused`, `store_scan_name_search_opened`, `store_parcel_delivered`, `store_delivery_failed`, `store_recipient_notify_failed`, `store_parcel_issue_reported`, `store_parcel_issue_failed` · `carrier_trips_opened`, `carrier_trips_viewed`, `carrier_trips_load_failed`, `carrier_trip_opened`, `carrier_trip_action_tapped`, `carrier_trip_action_failed` · `trip_store_chosen`, `tracking_queue_entry_blocked`. Aucune donnée personnelle (ni nom, ni adresse, ni téléphone, ni numéro de colis).

### Appels API

Contrat complet dans la story back (`story-magasins-magasiniers-back.md`, sections API). Erreurs RFC 7807 traduites par `error_catalog` (codes `store-*`, `company-*`, `wrong-store`, `storekeeper-kyc-required`, `code-incorrect`, `parcel-issue-*`…).

### Fiches de l'assistant

Routes ajoutées en liste blanche (aucune ne porte de paramètre : le chargeur du back refuse `:`) : `/profile/stores`, `/profile/team`, `/announcements` (fiche `magasins-magasiniers`) ; `/profile/team`, `/profile/invitations`, `/work/carrier-trips` (fiche `societe-voyageurs`). Les routes paramétrées (`/work/stores/:storeId/parcels`, `/tracking/store/:storeId`) ne peuvent pas être des boutons « Y aller » : la fiche dit d'ouvrir Activités, bloc « Je travaille pour ». Les fiches ne servent qu'après le déploiement du back.

## Dépendances back (correctifs a à j)

Faits côté back sur la branche `feature/magasins-magasiniers` (commits `b842db637` à `f7f46cd09`, rien fusionné ni déployé) et branchés dans l'app (rapport `app-wiring-report.md`) ; l'app tolère toujours l'ancien back (champ absent = comportement d'avant, testé) :

- **(a) fait** : « À recevoir » du magasin de départ contient les colis `HANDED_OVER` sans `TRANSIT` ; chaque ligne porte `side` (`DEPARTURE`/`ARRIVAL`), `announcementId`, `tripParcelCount` (côté départ seulement). App : pastille « Reçu, à remettre » (au lieu d'« En route »), le scan ou le numéro ouvre « Remettre ce colis » sans lire les étapes, et « Remettre les {n} colis » en second bouton empilé quand `announcementId` est donné et `tripParcelCount` > 1 (lot `handover_batch`, file hors ligne, 10 s, dédoublonnage `hasQueuedBatch`).
- **(b) fait** : `GET /tracking/{bidId}/events` et `GET /tracking/search` : 403 `wrong-store` + `expectedStoreName` (magasinier d'un autre magasin de la société) → « Mauvais magasin » avec le nom ; 403 générique → sans nom.
- **(c), (d) faits** côté back : instructions de retrait gardées par `mark-arrived` et `/arrived` sans instructions (rien à faire dans l'app).
- **(e) fait** : 403 `storekeeper-kyc-required` sur ces lectures → « Vérifier mon identité ».
- **(f) fait** : `code-incorrect` porte `remainingAttempts`, lu en priorité (borné à 3, replis texte puis décompte local gardés).
- **(g) fait** côté back : `/me/carrier-assignments` servie si magasins ou écrans du porteur allumés, 404 `announcement-not-found` les deux éteints.
- **(h) fait** : page `/i/{token}` avec « Ouvrir dans Yadony » (`yadony://invite?token=`), déjà lu par `invite_deep_link.dart`.
- **(j) fait** : « Refuser » de l'aperçu appelle `POST /company/invite-links/by-token/{jeton}/refuse` (204, lien révoqué) ; 404 (ancien back ou magasins éteints), 410 ou panne : refus local comme avant. Jeton masqué (`by-token/:token/refuse`) dans les journaux et Sentry.
- **Reste à faire, web (i)** `yadony-web` : AASA et `assetlinks` doivent couvrir `/i/*` ; `app.public-base-url` = yadony.com.
- **PR jumelles** : la PR app cite la PR back et se fusionne après elle.
- Ordre d'allumage : le drapeau `carrier-ui` doit s'allumer avec celui des magasins (le champ « Voyageur du trajet » suit `GET /company/members`). Les étapes du suivi ne prennent `stepLabel` du back que pour les étapes de magasin : les autres libellés ne changent pour personne au déploiement du back.

## Points notés pour la relecture finale

- Une sortie d'écran pendant les 10 s envoie le geste aussitôt (`SuiviValidationCubit.close`, hérité).
- Le champ « Pour bien le trouver » de la maquette 3 est abandonné (le back n'a pas ce champ) ; fuseau du magasin déduit du pays (US/CA par longitude), approximatif près des frontières ; sélecteur de fuseau reporté.
- `kCarrierWeeklyTripLimit = 3` miroir du défaut du back ; le serveur dit la vraie limite.
- Lancement de la sonde de détail du premier trajet à chaque chargement d'Activités pour un voyageur d'équipe (une requête de plus) ; un voyageur d'équipe sans trajet avec drapeau éteint voit la ligne (voir back (g)).
- `CompanyInvitationsScreen` lit l'identité en direct à l'ouverture de chaque feuille (une feuille déjà ouverte garde la valeur lue à son ouverture).
- Phrase de paiement de la maquette 26 et contrôle du magasin avant ARRIVED vers « livrer » : en attente du propriétaire.
- Pas de bouton Itinéraire/Appeler mesuré (rien à envoyer).
- Rollback du back avec un lot en file : l'ancienne app rejoue sans fin (se vide à la réinstallation).

## Critères d'acceptation couverts

Mes magasins (liste, ajout, modification, archivage, horaires) · Mon équipe (invitation lien et pseudo, À confirmer, changement de magasin, retrait, activités) · invitation par lien et par pseudo reçue · magasin de départ et d'arrivée sur un trajet, voyageur du trajet · lieux et téléphone du magasin pour l'expéditeur, section MAGASINS du profil public · Colis du magasin, passages 1 à 4 au guichet, annulation 10 s, hors ligne, mauvais magasin, colis déjà reçu, identité requise · « Prévenir par WhatsApp », « Signaler un problème » · Mes trajets à faire, « J'ai pris les colis », « Je suis arrivé » · barre du bas inchangée (`main_shell_bottom_nav_test`, `router_screen_names_test`).

## Décisions techniques

- Une route poussée `/tracking/store/:storeId` pour le mode magasin, afin que la flèche de retour revienne toujours et que la branche Suivi reste intacte ; un magasinier pur qui ouvre l'onglet Suivi garde le mode magasin par défaut, un double rôle garde ses trajets.
- Le jeton d'invitation ne transite jamais par une route, Sentry ni PostHog ; il est effacé à la déconnexion.
- « Fonction absente » : 404 `store-not-found` ou route absente = masquer, jamais d'erreur.
- Pas de dégradé, textes via ARB FR et EN (vouvoiement, aucun tiret cadratin, « Yadony »), un bouton principal collé en bas (`stickyBottom`).
