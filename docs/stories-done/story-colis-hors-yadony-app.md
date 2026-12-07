# Story : colis hors Yadony, côté app (lot 2)

Jumelle des PR back MONDONY/yadony-back#817 (lot 1, fusionnée, `185adb01c`, migrations V421 à V425) et #818 (rattachement par jeton et fiches assistant `colis-hors-yadony` FR et EN, fusionnée, `d5dd4504`). À fusionner APRÈS elles ; aucune des deux n'est déployée (staging et prod), et le drapeau back `YADONY_EXTERNAL_PARCELS_ENABLED` est éteint. L'app tolère l'ancien contrat : un back sans le lot, ou avec le drapeau éteint, ne montre rien de nouveau.

## Ce qui change pour l'utilisateur

Tout voyageur peut enregistrer un colis qu'on lui a confié en main propre, sans offre, sans paiement et sans code de retrait. Photo, poids, nature, nom et téléphone de l'expéditeur, nom et téléphone du destinataire sont obligatoires. Yadony n'envoie aucun SMS : le voyageur prévient depuis son propre téléphone.

### Écran du trajet (voyageur)

- Le détail du trajet porte `externalParcelCount` et `externalParcelKg`. Ils sont absents quand le drapeau est éteint ou que le lecteur n'est pas dans l'équipe du trajet : sans eux, rien n'est affiché ni appelé (`tripExternalParcelsOn`).
- Jauge de capacité : les kilos des colis hors Yadony sont comptés et dits à part.
- Carte « Colis » et bouton du bas « Ajouter un colis » (`canAddExternalParcel`, qui exclut aussi un trajet au kilo dont il ne reste aucun kilo libre, moins de 0,1 kg ; un trajet en capacité libre `KG_FREE` reste permis ; le bouton du pied et l'entrée du menu ⋮ suivent la même règle). Quand une action « À traiter » occupe déjà le pied, « Ajouter un colis » reste joignable par une entrée du menu ⋮ (`TripMenuEntry.addExternalParcel`).
- La création est permise sur un trajet `ACTIVE`, `FULL` ou `IN_PROGRESS`.

### Feuille « Colis dans le trajet » et liste « Colis »

- Les colis hors Yadony y figurent avec la pastille « Hors Yadony », le statut, le destinataire et le poids ; recherche par destinataire, expéditeur et numéro ; puce de filtre « Hors Yadony ».
- Gestes sur la carte : « J'ai livré » (colis arrivé, `POST /external-parcels/{id}/deliver`) et « Prévenir ». Un 409 `external-parcel-invalid-transition` relit la liste et dit « Colis déjà mis à jour ».
- **Détail du colis, vue voyageur** (corrigé à la relecture finale, F2) : toucher la carte ouvre la feuille `external-parcel/owner-detail` (`openExternalParcelOwnerDetail`) : photo, nature, poids, numéro, statut, expéditeur et destinataire avec leur téléphone. Pied collant, boutons empilés en pleine largeur selon les règles du back : « J'ai livré » et « Prévenir » (colis arrivé), « Rendu à l'expéditeur » (`return` : colis enregistré, remis ou arrivé), « Annuler le colis » (`cancel` : colis enregistré ou remis, et trajet `ACTIVE` ou `FULL` ; le back rend les kilos ; statut du trajet inconnu : pas proposé, et une note dit pourquoi quand le trajet est parti). Rendu et annulation demandent une confirmation (`DonyDialog` destructif). Le geste passe par `TripExternalParcelsCubit.act` (qui rend `true` si accepté), la feuille se ferme et le trajet est relu (les kilos changent). Un 409 garde le comportement des cartes. Sans cette feuille, rien ne permettait de rendre ni d'annuler un colis, et le back refuse d'annuler un trajet tant qu'un colis hors Yadony est vivant.
- Mesure : `external_parcel_action` (`deliver`, `return`, `cancel`) et `external_parcel_action_failed`.

### Formulaire « Nouveau colis » (`/announcements/:id/external-parcels/new`)

- Plein écran, quatre sections, bouton « Enregistrer le colis » fixé en bas. La photo part dès qu'elle est choisie (`POST /external-parcels/photos`) ; le serveur renvoie la clé jointe à la création.
- Poids : quatre chiffres, deux décimales, virgule ou point ; 422 `weight-exceeds-capacity` montre « Il reste X kg sur ce trajet » sous le champ. Nature : liste du catalogue ou saisie libre, plafonnée à 40 caractères comme le serveur, erreur sous le champ. Téléphones : sélecteur d'indicatif par champ, E.164.
- Pas de double enregistrement : `submit` est ignoré pendant l'envoi comme après l'enregistrement. Le retour est bloqué pendant l'envoi ; une saisie entamée demande confirmation par le dialogue de sortie de l'app (`DonyDialog.confirmDiscard`, rien n'est gardé en brouillon), pour la flèche comme pour le retour système.
- Un refus du serveur garde toute la saisie. Les refus qui désignent un champ (`invalid-phone`, `invalid-content-category`, `invalid-photo-key`) le marquent ; trajet non éligible, limite de 50 colis et fonction éteinte sont dits en bandeau.
- Mesure : `external_parcel_created` (tranche de poids), `external_parcel_create_failed`.

### Partage « Prévenir l'expéditeur » / « Prévenir le destinataire » (`external-parcel/share`)

- S'ouvre juste après l'enregistrement, puis à chaque « Prévenir » d'une carte de colis arrivé. Le message est rédigé par le serveur (`GET /external-parcels/{id}/share`) dans la langue de la requête.
- Trois gestes empilés dans le pied : WhatsApp (`wa.me` avec le numéro, repli sans conversation si le numéro n'est pas international), SMS (application SMS du téléphone), « Copier le lien ». 410 `external-parcel-anonymized` : état « colis clos ».
- Le formulaire se ferme sur `pop(true)` quand la feuille se ferme, même si elle échoue (le trajet se relit).
- Mesure : `external_parcel_shared` (`channel`, `moment`).

### Question bloquante « Avez-vous livré ce colis ? » (écran HY8, `confirmations/external-delivery`)

- Ligne `ASK_EXTERNAL_DELIVERY` de `GET /me/pending-confirmations` : ni déclaration ni offre, un `externalParcelId`. Trois boutons empilés « Livré », « Pas encore », « Rendu à l'expéditeur », qui partent sur `POST /external-parcels/{id}/delivery-answer`.
- Un 409 `external-parcel-invalid-transition` est traité comme une réponse périmée : la liste est relue. Aucune conversation (pas d'offre), seule la sortie Support.

### Notifications

- `EXTERNAL_DELIVERY_QUESTION` (`announcementId`, `count`) ouvre l'écran du trajet (`/announcements/{id}/trip`) et relit la liste de la fenêtre, qui s'ouvre par-dessus ; `EXTERNAL_PARCEL_UPDATE` et `EXTERNAL_PARCEL_RECIPIENT_UPDATE` (`externalParcelId`, `step`) ouvrent `/envois` (Mes colis) et le relisent au premier plan.

### Mes colis (expéditeur et destinataire rattachés)

- `GET /me/external-parcels` : cartes de colis hors Yadony parmi les envois, détail par feuille (`external-parcel/detail`) avec les étapes, et « Ouvrir le suivi » vers la page publique dans le navigateur. Un chargement (et non un écran vide) tient la place tant que la lecture est en cours.
- Mesure : `external_parcel_list_failed`, `external_parcel_detail_opened`, `external_parcel_tracking_opened`.

### Suivi : « Ajouter à mes colis »

- Un numéro `DON-…` inconnu de la recherche de Suivi › Suivre un colis est rattaché directement (`POST /me/external-parcels/claim {trackingNumber}`), sans bouton intermédiaire. Le serveur rend le même 403 `external-parcel-not-yours` pour tous les refus : l'écran dit « Aucun colis trouvé avec ce numéro pour votre compte. Vérifiez le numéro, ou demandez au voyageur de vérifier votre téléphone. » (texte neutre, Ruling 11) sans révéler si le numéro existe ; ouvert par un lien, le texte est « Ce colis n'est pas lié à votre numéro de téléphone. Demandez au voyageur de le vérifier. ». 429 : « Trop d'essais ». Succès : « Ajouté à vos colis » et « Voir mes colis ».
- Mesure : `external_parcel_claimed`, `external_parcel_claim_failed` (`via: number`).

### Lien de suivi

- `yadony://external-parcel?token=` (bouton « Ouvrir dans Yadony » de la page publique, seule entrée déclarée au système) et `https://yadony.com/c/{jeton}` (`www.` accepté, reconnu par l'app mais **pas** déclaré en App Link vérifié, Ruling 10) ouvrent Suivi et rattachent le colis (`POST /me/external-parcels/claim {token}`, jeton de 1 à 64 caractères). Le jeton est gardé 7 jours hors de toute route (`PendingExternalClaimStore`), consommé une seule fois, effacé à la déconnexion. Un visiteur sans compte retrouve Suivre après sa connexion.
- **Pas d'App Link `/c/`** (corrigé à la relecture finale, F3) : le filtre https vérifié `pathPrefix="/c/"` du manifeste Android est retiré. Il aurait ouvert l'app sur chaque lien de suivi, y compris « Ouvrir le suivi » de l'app elle-même et tout destinataire dont le téléphone ne correspond pas, au lieu de la page publique. Ne pas ajouter `/c/*` à l'AASA ni au filtre Android vérifié ; garder la règle `_redirects` `/c/*` vers le back. Coût : un toucher de plus (le bouton de la page).
- Mesure : `external_parcel_link_opened`, puis `external_parcel_claimed` / `external_parcel_claim_failed` avec `via: link`.

## Contrat back utilisé

`POST /announcements/{id}/external-parcels`, `GET /announcements/{id}/external-parcels`, `POST /external-parcels/photos`, `GET /external-parcels/{id}/share`, `POST /external-parcels/{id}/handover|arrive|deliver|return|cancel`, `POST /external-parcels/{id}/delivery-answer`, `GET /me/external-parcels`, `POST /me/external-parcels/claim` (`{trackingNumber}` ou `{token}`, #818), `GET /announcements/{id}` (+ `externalParcelCount`, `externalParcelKg`), `GET /me/pending-confirmations` (kind `ASK_EXTERNAL_DELIVERY`). Tout champ absent cache la fonction ; un 404 `feature-disabled` donne l'état « indisponible », jamais une erreur à l'écran, sauf pour qui a déjà ouvert le formulaire (« Fonction indisponible »).

## Décisions prises pendant l'exécution

- **Ruling 1** : le formulaire se termine sur `pop(true)` ; la feuille de partage est ajoutée à la tâche suivante, sans référence en avant.
- **Ruling 4** : une entrée « Ajouter un colis » dans le menu ⋮ du trajet, pour qu'une action « À traiter » qui occupe le pied ne masque pas la fonction. Coût : une ligne de menu.
- **Ruling 5** : les trajets au m³ ne sont pas filtrés (l'app n'a pas leur volume). Le 422 `external-parcel-trip-not-eligible` est dit par un message dans le formulaire. Coût : le bouton est visible sur un trajet au m³, qui explique le refus.
- **Ruling 6** : la question bloquante hors Yadony suit le même interrupteur `HANDOVER_CONFIRMATIONS_LIVE` que les autres écrans de la fenêtre. Lire la liste pose `users.pending_confirmations_seen_at`, qui pilote la validation d'office de 48 h des livraisons payées ; la lire pour les seuls colis hors Yadony changerait le parcours payant. Coût : la question n'apparaît pas tant que l'interrupteur est éteint. « J'ai livré » sur les cartes reste disponible sans lui.
- **Ruling 7** : tant que la lecture des colis hors Yadony est en cours et qu'aucun colis Yadony n'existe, Mes colis montre un chargement plutôt qu'un écran vide qui clignote. Coût : un court chargement sur un compte vide, drapeau éteint.
- **Ruling 8 (rattachement direct)** : rattachement direct d'un numéro `DON-…` inconnu dans Suivi, sans bouton « Ajouter à mes colis » intermédiaire. Aucun signal global du drapeau n'existe sans appel, et le back ne révèle rien avant le rattachement : une proposition visible aurait trahi le drapeau éteint. Deux coûts, à valider par le propriétaire : **(1) écart avec la maquette HY7** (le bouton intermédiaire n'existe pas) ; **(2) quota consommé** : chaque numéro `DON-…` inconnu saisi consomme un essai de la limite de 20 par compte (429), y compris la faute de frappe sur un numéro de colis Yadony payé.
- **Ruling 9** : les corrections notées pendant les relectures sont faites en une passe dans cette tâche (nature plafonnée à 40, `pop(true)` garanti, invariant de `PendingConfirmation`, photo de livraison, constante unique du 409, 405 du rattachement, texte du 404 `feature-disabled` des boutons de déclaration).
- **Ruling 10** : l'App Link https vérifié `/c/` est retiré du manifeste Android et `/c/*` n'entre pas dans l'AASA (voir « Lien de suivi »). Coût : un toucher de plus depuis la page publique.
- **Ruling 11** : le refus de rattachement (403 `external-parcel-not-yours`) a un texte neutre qui couvre aussi la faute de frappe sur un numéro de colis Yadony payé (conséquence du Ruling 8), et un texte propre pour un lien, sans « numéro saisi ». Coût : un message moins précis pour un vrai colis hors Yadony déclaré avec un autre téléphone.
- **Ruling 12** : `HANDOVER_CONFIRMATIONS_LIVE` devient une condition **obligatoire** avant d'allumer le drapeau (voir « Conditions avant d'allumer ») : le back pose la question « Avez-vous livré ? » toutes les 24 h, quel que soit l'interrupteur de l'app, et un colis arrivé resterait sans réponse possible.
- La fiche assistant et ses routes (`/tracking`, `/envois`) vivent dans la PR back #818 ; elles forment la liste blanche des boutons « Y aller ».

## Corrections de la relecture finale

- **F1** : Mes colis ne dit « Vos colis hors Yadony n'ont pas pu être chargés » qu'après une liste déjà reçue pendant la session (`MyExternalParcelsState.hasLoaded`) ; un compte sans colis hors Yadony dont la lecture échoue (drapeau éteint, délai dépassé, 5xx) revoit l'état vide d'avant. `MyExternalParcelsCubit.add` et `TripExternalParcelsCubit.replace` (sans appelant) sont retirés.
- **F2** : détail du colis pour le voyageur, avec « Rendu à l'expéditeur » et « Annuler le colis » (voir « Feuille « Colis dans le trajet » et liste « Colis » »).
- **F3** : App Link `/c/` retiré (Ruling 10).
- **F4** : `canAddExternalParcel` exclut un trajet au kilo sans kilo libre.
- **F5** : refus de rattachement neutre (Ruling 11).
- **F6** : poids de la carte par `formatWeightValue` ; formulaire sans double envoi, retour bloqué pendant l'envoi, dialogue de sortie ; anglais « Outside Yadony » partout et bouton « I delivered it » ; le titre de la ligne « Colis » ne compte pas les colis annulés (`externalParcelCount` les exclut, la liste les montre : commentaire dans `trip_parcels_line.dart`).

## Limites connues (non corrigées, relevées en relecture)

- Données : un `createdAt` illisible devient l'époque 1970 sans bruit ; la datasource contient du décodage ; le test d'envoi de photo prend un chemin relatif.
- Trajet : pas d'événement analytics au tap « Ajouter un colis » (le formulaire est tracé par sa route) ; la liste « Colis » n'a pas de « Réessayer » si la lecture des colis hors Yadony échoue ; l'événement d'échec part avant la vérification `isClosed` ; pas d'indicateur de chargement dans la feuille ; la puce « Hors Yadony » est à montrer au propriétaire ; une liste ouverte depuis un push peut n'avoir aucun colis hors Yadony ; un chargement reste en `loading` si l'exception n'est pas une `AppException` (le repository n'en lève pas d'autre) ; un second `load` rendu pendant le premier revient avant la relecture.
- Formulaire : le test « une ligne » ne détecte pas un `FittedBox.scaleDown` ; la feuille de choix de la photo n'a pas d'`analyticsName` ; le sélecteur de nature attrape `catch (_)` ; le `BlocBuilder` reconstruit tout le formulaire à chaque frappe.
- Partage : `Clipboard` non protégé ; la mesure est perdue si la feuille est fermée pendant `launcher.open` ; un 404 `feature-disabled` sur le partage affiche l'erreur générique.
- Confirmations : l'écran HY8 n'a pas été comparé visuellement à la maquette.
- Suivi : `reset()` est sans effet pendant un rattachement en cours, dont le résultat peut réapparaître.
- Lien : le jeton est pris avant l'appel réseau et perdu si l'appareil est hors ligne (rouvrir le lien) ; une invitation d'équipe et un colis en attente avant la connexion : la porte ne garde que la dernière route.
- Côté back (PR #818), quatre remarques mineures restent notées dans le registre.

## Conditions avant d'allumer

1. Déployer le back (#817 + #818) sur staging puis en prod ; le drapeau `YADONY_EXTERNAL_PARCELS_ENABLED` reste éteint jusqu'à la fin de la liste. Ne pas déployer l'app avant le back.
2. `DECLARED_PHONE_HASH_KEY` renseignée en prod : sans elle, créer un colis donne un 500.
3. yadony-web : règle `_redirects` `/c/*` vers le back. **Ne pas** ajouter `/c/*` à l'AASA ni au filtre Android vérifié (Ruling 10).
4. **Obligatoire** : `HANDOVER_CONFIRMATIONS_LIVE=true` dans le build de l'app avant d'allumer le drapeau back (Ruling 12). Le back pose la question « Avez-vous livré ? » toutes les 24 h ; sans l'interrupteur, l'app ne la montre pas et lire la liste n'est pas possible (Ruling 6). Décision d'allumage du propriétaire.
5. Un build de l'app contenant ce lot (le numéro de version est à décider avec le propriétaire ; aucune soumission en review sans lui).
6. Validation du propriétaire sur l'écart HY7 (rattachement direct sans bouton) et son coût de quota (Ruling 8), sur le texte neutre du refus (Ruling 11) et sur la puce « Hors Yadony » de la feuille.
7. Celles déjà listées dans la story back : heures locales sur `/c/`, photos orphelines (`RECONCILED_PREFIXES`), libellé du 409 (enum brut), numéro local SN sans `+`, trajet qui ne porte que des colis hors Yadony passé `COMPLETED` à l'arrivée, porteur qui ne voit plus la question au-delà de 90 jours mais reçoit encore le push, pool de connexions (lecture en `REQUIRES_NEW`).

## Tests

Widget tests de chaque écran (chargement, erreur, succès, 360 dp, FR et EN pour chaque bouton), bloc_test de chaque cubit et du bloc des confirmations, tests de la datasource, du repository, du lien profond et du magasin du jeton. Résultat de la suite complète et couverture : section suivante.

## Vérification (07/12/2026)

- `flutter analyze` : aucune remarque. `dart format --set-exit-if-changed lib/ test/ tool/` : rien. `dart run tool/check_hardcoded_strings.dart` : 0.
- `flutter test --coverage --exclude-tags golden` : 25 853 tests verts, 1 ignoré (déjà ignoré avant le lot), 0 échec.
- Couverture globale : 94,65 % (147 095 lignes couvertes sur 155 408), calculée comme le job `coverage` de la CI (awk sur `coverage/lcov.info`, une ligne est couverte dès qu'elle est exécutée), plancher 90 %. Fichiers du lot : de 95,8 % (formulaire) à 100 % ; seuls `external_parcel_draft.dart` (50 %, sérialisation) et `trip_external_parcels_state.dart` (71 %) sont plus bas.
