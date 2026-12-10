# Profil du voyageur pro : la vitrine

Maquettes (33 écrans) : https://claude.ai/artifact/LRbM63HvowJ9CtFNNwfpVy
Elles montrent encore les arrondis 26/24/32. Les valeurs à appliquer sont celles du nouveau style : cartes 23, champs 20, feuilles 30, boutons en pilule (app #916).

## But

Le profil d'un GP Pro devient sa page de vente. Un expéditeur y voit qui il est, ses prix, ses avis et ses départs, puis prend des kilos ou écrit sans quitter le profil.

## Ce qui existe déjà et qu'on garde

| Besoin | Existant |
|---|---|
| Photo, nom, note, avis, vérifications, délai de réponse | `GET` du profil public, `ProfilePublicScreen` |
| Trajets ouverts | `GET /users/{id}/open-listings`, `OpenListingsSection`, cartes `TravelerCard` |
| Magasins, entreprise déclarée | `ProfilePublicModel.stores`, `businessName` |
| S'abonner, signaler, bloquer | `TravelerSubscribeBloc`, menu du profil |
| Prix par article du voyageur | `traveler_price_grid_items`, écran `/profile/price-grid`, lisible par son propriétaire seulement |
| Demander des kilos | `/bids/new` (4 étapes) |
| Poser une question sur un trajet | `POST /conversations/inquiry` (identité vérifiée, 10 messages, trajet `ACTIVE` obligatoire) |

## Ce qui manque

1. L'affiche de couverture et la phrase d'accroche : aucun champ en base.
2. La lecture publique des prix par article.
3. Le nombre de trajets seul : `completedBidsCount` additionne trajets et envois.
4. Les boutons « Envoyer un colis » et « Écrire » sur le profil.
5. Une conversation sans trajet.
6. La vérification des affiches par l'équipe, dans l'admin.

## Décisions

- **Réservé aux GP Pro** (`gpPro`). Les autres profils gardent l'écran actuel.
- **Cartes de trajet actuelles**, sans changement.
- **Refusés par le propriétaire** : jaune, départs en forme de billet, écriture manuscrite ou italique, couverture haute, dégradés.
- **Affiche vérifiée par l'équipe avant publication** (proposition, à valider). Tant qu'elle n'est pas validée, l'ancienne reste affichée ; sans affiche, bandeau bleu marine.
- **Ni numéro ni lien** sur l'affiche et dans la phrase d'accroche. La phrase (40 caractères au plus) est contrôlée à l'enregistrement.
- **Message sans trajet** (proposition, à valider) : permis seulement vers un GP Pro, avec les règles actuelles des questions (identité vérifiée, 10 messages, texte seul, blocage respecté).
- **Prix** : le profil montre le prix payé par l'expéditeur selon la règle d'affichage en vigueur (`PriceGridService.displayPrice`), jamais le net du voyageur à un autre que lui. Les prix d'un trajet déjà publié sont figés sur ce trajet et font foi dans la demande.

## L'écran vu par un expéditeur

1. **Couverture** en bandeau bas (226), retour, s'abonner, partager, menu. La toucher ouvre l'affiche entière.
2. **Identité** : photo, nom, badge GP Pro, phrase d'accroche.
3. **Trois chiffres** : note et nombre d'avis, trajets réalisés, délai de réponse (masqué s'il n'est pas mesuré).
4. **Quatre onglets** : Trajets, Prix, Avis, Infos (vérifications, entreprise, magasins, langues, à propos).
5. **Barre du bas** : « Envoyer un colis » et « Écrire ».

« Envoyer un colis » : un seul trajet ouvert → la demande s'ouvre ; plusieurs → choix du trajet ; aucun → « S'abonner » pour être prévenu du prochain départ. Les articles touchés dans l'onglet Prix arrivent déjà remplis quand ils existent dans la grille du trajet choisi, sinon l'app le dit.

Cas prévus : nouveau pro sans affiche ni avis, aucun trajet, trajet complet, aucun avis, prix au kilo seulement, identité à vérifier, erreur de réseau, chargement. Sur son propre profil, le pro voit l'aperçu sans la barre du bas.

## Livraison en trois lots

### Lot A : le nouveau profil, vu par les clients
- **Back** : `GET /travelers/{id}/price-grid` (GP Pro seulement, prix affichés, blocage respecté) ; `completedTripsCount` dans le profil public. Affiche et phrase arrivent avec le lot B.
- **App** : nouvel écran, onglets, barre du bas, choix du trajet, articles déjà remplis, « Écrire » sur un trajet ouvert.
- **Partage du profil** : reporté, aucune page web publique du voyageur n'existe encore (le lien mènerait nulle part).
- L'app tolère un back plus ancien : sans prix publics, l'onglet Prix se masque ; sans trajets comptés, le chiffre se masque.

### Lot B : le pro prépare sa vitrine
- **Back** : table des affiches (image, cadrage, état `PENDING`/`APPROVED`/`REJECTED`, motif), envoi, vérification, notification, journal d'audit ; phrase d'accroche.
- **App** : « Ma vitrine » dans Moi (GP Pro), importer et cadrer une affiche, modèles prêts à l'emploi, phrase, accès aux prix par article, aperçu, partage.
- **Admin** : file « Affiches à vérifier », valider ou refuser avec motif.

### Lot C : écrire sans trajet
- **Back** : conversation de question rattachée au voyageur, sans annonce ; quota, blocages, notifications, modération et règles Firestore revus pour un trajet absent.
- **App** : « Écrire » reste possible quand aucun trajet n'est ouvert.
- Séparé, car il touche toute la messagerie.

Chaque lot : back fusionné avant l'app, textes français et anglais, tests et couverture d'au moins 90 %, fiches de l'assistant mises à jour dans la PR back.

## Hors périmètre

Page web publique du voyageur, espace Yadony Pro web, couleurs choisies par le pro, vidéos.

## Lot B : contrat (validé le 09/12)

Maquettes validées : https://claude.ai/artifact/KpU4hS5wtRJNrgx4BDKWWF. Décision du 09/12 : l'affiche PEUT contenir un numéro de téléphone (le motif `PHONE_NUMBER` reste accepté par le serveur pour compatibilité mais n'est plus proposé dans l'admin) ; liens et adresses de site restent refusés. La phrase d'accroche garde ses règles. Choix validés : la photo est gardée entière et placée par glissement (`focalY`, 0 = haut, 1 = bas), pas de recadrage ; pas de modèles d'affiche ; phrase d'accroche contrôlée automatiquement (pas de vérification humaine) ; l'ancienne affiche reste en ligne tant que la nouvelle n'est pas validée.

### Back (paquet `com.yadony.api.vitrine`)
- Migration `V427__traveler_vitrine.sql` (numéro à reprendre si pris) :
  - table `traveler_posters` : `id`, `user_id`, `storage_key`, `focal_y` numeric(4,3), CHECK entre 0 et 1, défaut 0.5 ;
  - `status` : `PENDING`, `APPROVED`, `REJECTED` ou `REPLACED` ;
  - `reject_reason` : `PHONE_NUMBER`, `LINK`, `INAPPROPRIATE`, `BLURRY` ou `OTHER` ;
  - `reviewed_by`, `reviewed_at`, dates de `BaseEntity` ;
  - index uniques partiels : une seule `PENDING` et une seule `APPROVED` par utilisateur ;
  - `users.tagline` varchar(40), nullable.
- Réservé aux GP Pro (`users.gp_pro`), sinon 403 `vitrine-gp-pro-only`.
- `GET /me/vitrine` renvoie `{tagline, livePoster, pendingPoster, rejectedPoster}` :
  - `livePoster` : `{url, focalY}` ;
  - `pendingPoster` : `{url, focalY, submittedAt}` ;
  - `rejectedPoster` : `{reason, reviewedAt}`, seulement si le dernier refus est plus récent que l'affiche en ligne et qu'aucune n'est en attente ;
  - chaque objet peut être null.
- `POST /me/vitrine/poster` (multipart : `file` et `focalY`, 5 Mo au plus, image validée et redimensionnée comme les autres images) :
  - crée une affiche `PENDING` ;
  - la `PENDING` précédente passe `REPLACED` et son fichier est supprimé ;
  - renvoie la même forme que `GET /me/vitrine`.
- `PUT /me/vitrine/tagline` avec `{tagline}` (null ou vide efface) :
  - 40 caractères au plus après trim ;
  - refus 422 `vitrine-tagline-contact` si la phrase contient un numéro (6 chiffres ou plus, espaces, points et tirets ignorés) ou un lien (`http`, `www.`, un nom de domaine, `@`) ;
  - renvoie la même forme que `GET /me/vitrine`.
- Profil public : `posterUrl`, `posterFocalY` et `tagline`, seulement pour un GP Pro et seulement l'affiche `APPROVED`.
- Admin, avec la même garde que la file GP Pro :
  - `GET /admin/vitrine/posters?status=PENDING` (paginé), éléments `{id, userId, displayName, businessName, imageUrl, focalY, submittedAt, liveImageUrl}` ;
  - `POST /admin/vitrine/posters/{id}/approve` : l'`APPROVED` précédente passe `REPLACED` ;
  - `POST /admin/vitrine/posters/{id}/reject` avec `{reason}` ;
  - 409 si l'affiche n'est plus `PENDING`.
- Événement `VitrinePosterReviewedEvent(userId, approved, reason)`, écouté par `notifications/` : push `VITRINE_POSTER_APPROVED` ou `VITRINE_POSTER_REJECTED`, textes FR et EN, motif lisible.
- Journal d'audit : `VITRINE_POSTER_SUBMITTED`, `VITRINE_POSTER_APPROVED`, `VITRINE_POSTER_REJECTED`, `VITRINE_TAGLINE_UPDATED`.
- Fiche assistant `profil-gp-pro` (FR et EN) : « Ma vitrine », affiche vérifiée, phrase.

### App
- « Ma vitrine » (`/profile/vitrine`) dans Moi, section GP Pro.
- Choix de la photo, puis écran « Placer l'affiche » (glissement vertical, aperçu du bandeau) et envoi.
- Feuille « Phrase d'accroche » ; états En vérification, Refusée et En ligne.
- Profil public : affiche dans le bandeau (cadrée par `focalY`), visionneuse au toucher, phrase sous le nom.
- Les notifications `VITRINE_POSTER_*` ouvrent `/profile/vitrine`.
- Tolère un back sans ces routes : un 404 donne « Bientôt disponible » ; sans `posterUrl`, le bandeau reste gris.

### Admin
- File « Affiches à vérifier » sur le modèle de `app/features/gp-pro` : liste, aperçu du bandeau, Valider, et Refuser avec motif.

## Lot C : contrat (validé le 09/12)

Maquettes validées : https://claude.ai/artifact/JHMKTkSPuxYbnwPGKa3BMo. La carte « Prêt à… » et l'état des 10 messages sont en bas, au-dessus de la saisie, pour une question sur un trajet comme pour une question à un GP Pro.

### Back (paquet `messaging/`)
- `POST /conversations/inquiry` accepte `{announcementId}` (inchangé) **ou** `{travelerId}`, l'un ou l'autre, sinon 400 `inquiry-target-invalid`. Avec `travelerId` :
  - mêmes contrôles qu'aujourd'hui : KYC du demandeur (403 `kyc-required`), sourdine (403 `messaging-muted`), blocage (même 404 qu'un compte inconnu, `user-not-found`) ;
  - soi-même : 403 `inquiry-own-profile` ;
  - voyageur qui n'est pas GP Pro : 422 `inquiry-traveler-not-gp-pro` ;
  - idempotent : une question déjà ouverte pour le couple (demandeur, voyageur) et sans annonce est rendue telle quelle, avec la même relance qu'aujourd'hui sur conflit d'index.
- Migration `V428` (numéro à reprendre si pris) :
  - `chk_conversations_inquiry_refs` devient `kind <> 'INQUIRY' OR asker_id IS NOT NULL` ;
  - nouvel index unique partiel `conversations_inquiry_traveler_active_idx` sur `(asker_id, traveler_id)`, avec `WHERE kind = 'INQUIRY' AND announcement_id IS NULL AND deleted_at IS NULL AND closed_at IS NULL`.
- Robustesse sans annonce : audit `INQUIRY_CREATED` (`travelerId` à la place d'`announcementId`), document parent Firestore créé sans `announcementId`, purge sans la chaîne « null ».
- Promotion (`InquiryPromotionListener`) : à la création d'une demande de l'expéditeur sur un trajet d'un voyageur, s'il n'y a pas de question liée à ce trajet, la question sans annonce entre ce couple est promue (`announcementId`, `bidId`, `kind = SENDER_TRAVELER`, `quotaLiftedAt`) et Firestore est mis à jour comme aujourd'hui. Il n'y a jamais deux fils.
- `ConversationResponse` : inchangé. Une question sans trajet a `kind = INQUIRY` et `announcementId = null`. L'app déduit le GP Pro de `otherParticipant` (`id`, `gpPro`).
- Fiche assistant `profil-gp-pro` (FR et EN) : écrire à un GP Pro sans départ ouvert, 10 messages, la conversation devient celle de la réservation.

### App
- `ConversationRepository.openTravelerInquiry(travelerId)` et `AskQuestionCubit.askTraveler(travelerId)` :
  - mêmes états qu'aujourd'hui ;
  - un back sans la route (400 ou 422 sans code connu, 404 ou 405 sans code) donne `Unsupported`, et la vitrine revient à « Aucun départ ouvert, abonnez-vous ».
- Vitrine : « Écrire » sans départ ouvert appelle `askTraveler`.
- `ChatScreen`, pour une question sans trajet :
  - bandeau « Question à un GP Pro · Voir son profil et ses départs », vers `/travelers/:id` ;
  - note sans « avant de réserver » ;
  - carte compacte « Prêt à envoyer un colis ? » + « Voir ses départs », en bas au-dessus de la saisie ;
  - une fois les 10 messages envoyés, message et bouton ensemble en bas.
  - La carte « Prêt à réserver ? » d'une question sur un trajet passe aussi en bas.
- Messages : la ligne de contexte affiche « Question à un GP Pro ».
