# Colis hors Yadony : app (lot 2) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Dans l'app, un voyageur enregistre sur son trajet un colis confié en main propre (photo, poids, nature, nom et téléphone de l'expéditeur et du destinataire), le partage par WhatsApp, SMS de son téléphone ou lien copié, déclare « J'ai livré » ou répond à la question bloquante ; l'expéditeur et le destinataire retrouvent le colis dans Suivi et Mes colis.

**Architecture:** Nouvelle feature `lib/features/external_parcels/` (bloc / data / presentation) calquée sur `lib/features/store_work/`. Les écrans existants (Trajet, feuille « Colis dans le trajet », liste « Colis », Suivi, Mes colis, fenêtre bloquante) reçoivent des points d'entrée minces qui délèguent à cette feature. Le drapeau back se lit sans appel de plus : `externalParcelCount` présent sur la fiche du trajet = fonction allumée pour ce trajet et ce lecteur.

**Tech Stack:** Flutter, BLoC/Cubit + GetIt, Dio `ApiClient`, GoRouter, ARB FR/EN, bloc_test + mocktail. PR back jumelle : Spring Boot (rattachement par jeton + fiches assistant).

**Spec:** `dony-back/docs/superpowers/specs/2026-12-03-outils-societe-pro-design.md` (VALIDÉE 06/12, y compris les mises à jour du 06/12 (1), (2), (3)). Maquettes validées : https://claude.ai/artifact/DPZvHDAWhrMjs1TD2o7Qfz, page « Colis hors Yadony » (HY1 à HY9, HY1bFeuille). Contrat back : PR #817 fusionnée (squash 185adb01c), story `dony-back/docs/stories-done/story-colis-hors-yadony-back.md`.

## Global Constraints

- Répondre et écrire les textes en français ; tout texte visible passe par l'ARB, FR (`lib/l10n/app_fr.arb`, gabarit) ET EN (`app_en.arb`), clés camelCase préfixées par l'écran (`externalParcel…`), avec `@clé` décrivant le fichier ; `tool/check_hardcoded_strings.dart` à 0 ; régénérer `dart run tool/gen_l10n_catalog.dart`.
- Aucun tiret cadratin dans un texte d'interface. Marque « Yadony ».
- Libellés de bouton sur une ligne, 2 à 4 mots, vérifiés FR et EN à 360 dp ; deux boutons côte à côte seulement si les deux font ≈ 12 caractères, sinon empilés pleine largeur, le principal en haut.
- Pas de `setState`, pas de `Navigator.push` (GoRouter : `context.push`, `await context.push<bool>()` puis rechargement). BLoC en `registerFactory`, datasources et repositories en `registerLazySingleton` dans `lib/core/di/injection.dart`.
- Tout `DonyButton` d'un `DonyBottomSheet` va dans `stickyBottom` (ou `footer`), jamais dans `child` ; `analyticsName` obligatoire ; aucun `TextEditingController` disposé dans `whenComplete`.
- Analytics : `unawaited(_analytics.logEvent(...))`, aucune donnée personnelle (ni nom, ni téléphone, ni numéro DON) ; chaque nouvel événement ajouté à la table des événements de `dony_app/CLAUDE.md`.
- Pas de prix, paiement, annulation payante, avis ni litige sur un colis hors Yadony. Pas de code de retrait. Yadony n'envoie aucun SMS : bouton SMS = `smsUri(phone, body)` ouvert sur le téléphone ; WhatsApp = `whatsAppChatUri(phone, text)` (repli `whatsAppShareUri(text)`).
- Formulaire : photo, poids, nature, nom expéditeur, téléphone expéditeur, nom destinataire, téléphone destinataire, **tous obligatoires** ; pas de prix.
- Ancien contrat toléré : un back sans le lot 1 ou avec le drapeau éteint ne montre rien de nouveau (champ absent = fonction cachée ; 404 `feature-disabled` = état « indisponible », jamais une erreur affichée).
- Tests : bloc_test pour chaque Cubit/Bloc, widget test pour chaque écran ou carte (états chargement, erreur, succès) ; couverture globale ≥ 90 % (cliquet CI `MIN_COVERAGE: '90'`) ; `flutter analyze` propre ; `dart format --set-exit-if-changed lib/ test/ tool/`.
- Jamais deux commandes `flutter` en même temps. Aucun build .ipa/.aab/.apk.
- Commits sans `Co-Authored-By` ni signature Claude ; se terminent par `Claude-Session: https://claude.ai/code/session_01BMTrmyjrG9csjbD6YHU1wi`.

## Contrat back utilisé (lot 1, plus la tâche B1)

| Appel | Réponse |
|---|---|
| `POST /external-parcels/photos?announcementId={id}` multipart `file` | `{key, url}` |
| `POST /announcements/{id}/external-parcels` `{photoKey, weightKg, contentCategory, senderName, senderPhone, recipientName, recipientPhone}` | 201 `ExternalParcelResponse` |
| `GET /announcements/{id}/external-parcels` | `[ExternalParcelResponse]` |
| `GET /external-parcels/{id}/share` | `{trackingUrl, appUrl, senderMessage, recipientArrivalMessage, senderPhone, recipientPhone}` ; 410 `external-parcel-anonymized` |
| `POST /external-parcels/{id}/handover|arrive|deliver|return|cancel` | `ExternalParcelResponse` ; 409 `external-parcel-invalid-transition` |
| `POST /external-parcels/{id}/delivery-answer` `{answer: DELIVERED|NOT_YET|RETURNED}` | `ExternalParcelResponse` |
| `POST /me/external-parcels/claim` `{trackingNumber}` ou (B1) `{token}` | `MyExternalParcelResponse` ; 403 `external-parcel-not-yours` (toutes les refus) ; 429 |
| `GET /me/external-parcels` | `[MyExternalParcelResponse]` |
| `GET /announcements/{id}` | + `externalParcelCount` (int) et `externalParcelKg` (nombre), **absents** si drapeau éteint ou lecteur hors équipe |
| `GET /me/pending-confirmations` | ligne `kind: ASK_EXTERNAL_DELIVERY`, `externalParcelId`, `declarationId` et `bidId` nuls, `counterpartName` = expéditeur, `recipientName`, `trackingNumber`, `parcelSummary`, `tripLabel`, `snoozedUntil` |
| Push | `EXTERNAL_DELIVERY_QUESTION` data `{announcementId, count}` ; `EXTERNAL_PARCEL_UPDATE` et `EXTERNAL_PARCEL_RECIPIENT_UPDATE` data `{type, externalParcelId, step}` |
| Erreurs création | 422 `weight-exceeds-capacity` (extension `remainingKg`), `external-parcel-trip-not-eligible`, `external-parcel-trip-limit`, `invalid-phone`, `invalid-content-category`, `invalid-photo-key` |

`ExternalParcelResponse` : `id, announcementId, trackingNumber, status, weightKg, contentCategory, photoUrl, senderName, senderPhone, recipientName, recipientPhone, createdAt, arrivedAt, deliveredAt`. `MyExternalParcelResponse` : `id, trackingNumber, role (SENDER|RECIPIENT), status, departureCity, arrivalCity, departureAt, weightKg, contentCategory, photoUrl, counterpartFirstName, travelerFirstName, trackingUrl, steps[{type, label, occurredAt}]`. Statuts : `AT_DEPARTURE_STORE, WITH_TRAVELER, ARRIVED, DELIVERED, RETURNED, CANCELLED`. Création possible sur un trajet `ACTIVE`, `FULL` ou `IN_PROGRESS`.

## Review Focus

1. **Drapeau éteint ou back ancien** : `externalParcelCount` absent → aucun bouton « Ajouter un colis », aucun segment « Hors Yadony », aucun appel `/external-parcels` ; un 404 `feature-disabled` sur `/me/external-parcels` laisse Mes colis et Suivi exactement comme aujourd'hui. Tests dans les tâches 2, 3 et 8.
2. **Poids trop grand** : 422 `weight-exceeds-capacity` affiche « Il reste N kg sur ce trajet » sous le champ poids, le formulaire garde toutes les saisies et la photo déjà envoyée. Test tâche 4.
3. **Téléphone non international** (ex. `77 123 45 67` sans indicatif) : le champ impose l'indicatif (`DialCodePicker`) et envoie du E.164 ; `whatsAppChatUri` qui rend `null` bascule sur `whatsAppShareUri`. Tests tâches 4 et 5.
4. **Fenêtre bloquante avec une ligne sans `bidId`** : une ligne `ASK_EXTERNAL_DELIVERY` est décodée, affichée, répondue ; les regroupements par `bidIds`/`declarationIds` ne plantent pas sur un identifiant nul ; un `kind` inconnu reste ignoré. Tests tâche 6.
5. **Rattachement refusé** (numéro d'un autre, numéro inconnu, trop d'essais) : un seul message, « Ce colis n'est pas lié à votre numéro. Demandez au voyageur de vérifier le numéro saisi. », 429 → message de patience ; jamais de détail qui révèle si le numéro existe. Tests tâches 8 et 10.

---

## Tâche B1 (dépôt yadony-back, PR jumelle, à fusionner AVANT l'app) : rattachement par jeton + fiche assistant

Worktree back : `dony-back/.claude/worktrees/colis-hors-yadony-app`, branche `feature/colis-hors-yadony-app` depuis `origin/main`.

**Files:**
- Modify: `src/main/java/com/yadony/api/externalparcels/dto/ClaimExternalParcelRequest.java`
- Modify: `src/main/java/com/yadony/api/externalparcels/MyExternalParcelsService.java` (méthode de rattachement)
- Create: `src/main/resources/assistant/kb/fr/colis-hors-yadony.md`, `src/main/resources/assistant/kb/en/colis-hors-yadony.md`
- Test: `src/test/java/com/yadony/api/externalparcels/ExternalParcelControllerIntegrationTest.java` (ou le test du service de rattachement existant), test de la base de connaissances existant (`KnowledgeBase…Test`)

**Interfaces:**
- Produces: `POST /me/external-parcels/claim` accepte `{"trackingNumber": "DON-…"}` (inchangé) **ou** `{"token": "<publicToken>"}` ; exactement un des deux, sinon 400 `validation`. Mêmes règles que le numéro (téléphone vérifié égal, fenêtre 90 j / 30 j, 20 essais par heure et par compte, 403 `external-parcel-not-yours` pour tout refus).

- [ ] **Step 1: Tests qui échouent** : `claimByToken_attachesWhenVerifiedPhoneMatches` (rôle RECIPIENT rendu), `claimByToken_unknownToken_is403NotYours`, `claimByToken_otherPhone_is403NotYours`, `claim_bothFieldsOrNone_is400`, `claimByToken_countsInHourlyLimit`.
- [ ] **Step 2:** `./mvnw test -Dtest=<classes>` → FAIL.
- [ ] **Step 3:** `ClaimExternalParcelRequest(@Size(max=40) String trackingNumber, @Size(max=64) String token)` + `@AssertTrue isExactlyOne()` ; le service retrouve le colis par `public_token` puis applique le même chemin que par numéro (pas de seconde copie des règles).
- [ ] **Step 4:** Fiches : copier le texte FR et EN de la section « Fiche assistant à publier à l'allumage » de la story, et ajouter en en-tête `routes` : `/tracking` (« Ouvrir Suivi » / « Open Tracking ») et `/envois` (« Voir mes colis » / « See my parcels »). Ajouter à la fiche une phrase : « Le lien reçu ouvre aussi l'app : le colis s'ajoute à vos colis si votre téléphone vérifié est celui donné au voyageur. » (EN équivalent).
- [ ] **Step 5:** `./mvnw test -Dtest=<classes>` puis suite complète une fois → PASS, couverture ≥ 90 %.
- [ ] **Step 6:** Commit `feat(externalparcels): rattachement par jeton du lien et fiche assistant`, PR jumelle (description : lien vers la PR app une fois ouverte), fusion après CI verte, avant la PR app.

---

## Tâche 1 : couche données `external_parcels`

**Files:**
- Create: `lib/features/external_parcels/data/models/external_parcel.dart` (`ExternalParcel`, `ExternalParcelStatus`)
- Create: `lib/features/external_parcels/data/models/my_external_parcel.dart` (`MyExternalParcel`, `ExternalParcelRole`, `ExternalParcelStep`)
- Create: `lib/features/external_parcels/data/models/external_parcel_share.dart` (`ExternalParcelShare`)
- Create: `lib/features/external_parcels/data/models/external_parcel_draft.dart` (`ExternalParcelDraft`)
- Create: `lib/features/external_parcels/data/datasources/external_parcel_datasource.dart`
- Create: `lib/features/external_parcels/data/repositories/external_parcel_repository.dart`
- Modify: `lib/core/di/injection.dart` (près du bloc store_work, l. ~1162)
- Test: `test/features/external_parcels/data/**`

**Interfaces:**
- Produces:
  - `enum ExternalParcelStatus { atDepartureStore, withTraveler, arrived, delivered, returned, cancelled, unknown }` avec `wire` et `static fromWire(String?)` (inconnu → `unknown`), getters `isOpen` (atDepartureStore|withTraveler|arrived) et `isClosed`.
  - `class ExternalParcel extends Equatable { String id; String announcementId; String trackingNumber; ExternalParcelStatus status; double weightKg; String contentCategory; String? photoUrl; String senderName; String senderPhone; String recipientName; String recipientPhone; DateTime createdAt; DateTime? arrivedAt; DateTime? deliveredAt; static ExternalParcel? fromJson(Map<String,dynamic>) }` (null si `id`/`trackingNumber` manquent ; dates UTC).
  - `enum ExternalParcelRole { sender, recipient }` ; `class ExternalParcelStep { String type; String label; DateTime occurredAt; }` ; `class MyExternalParcel extends Equatable { id, trackingNumber, role, status, departureCity, arrivalCity, DateTime? departureAt, weightKg, contentCategory, photoUrl, counterpartFirstName, travelerFirstName, trackingUrl, List<ExternalParcelStep> steps; static MyExternalParcel? fromJson }`.
  - `class ExternalParcelShare { trackingUrl, appUrl, senderMessage, recipientArrivalMessage, senderPhone, recipientPhone }`.
  - `class ExternalParcelDraft { String photoKey; double weightKg; String contentCategory; String senderName; String senderPhone; String recipientName; String recipientPhone; Map<String,dynamic> toJson() }` (téléphones déjà en E.164).
  - `ExternalParcelRepository` : `Future<String> uploadPhoto(String announcementId, String path)` (rend `key`), `Future<ExternalParcel> create(String announcementId, ExternalParcelDraft)`, `Future<List<ExternalParcel>> listForTrip(String announcementId)`, `Future<ExternalParcelShare> share(String parcelId)`, `Future<ExternalParcel> transition(String parcelId, ExternalParcelAction action)` avec `enum ExternalParcelAction { handover, arrive, deliver, returnToSender, cancel }` (chemins `handover|arrive|deliver|return|cancel`), `Future<ExternalParcel> answerDelivery(String parcelId, ExternalDeliveryAnswer answer)` avec `enum ExternalDeliveryAnswer { delivered('DELIVERED'), notYet('NOT_YET'), returned('RETURNED') }`, `Future<MyExternalParcel> claimByNumber(String trackingNumber)`, `Future<MyExternalParcel> claimByToken(String token)`, `Future<List<MyExternalParcel>> mine()`.
  - Erreurs : le repository laisse passer les `AppException` de `mapHttpError` (via `unwrapDioError`), sans les réécrire.

- [ ] **Step 1: Tests qui échouent** : `external_parcel_test.dart` (décode la réponse complète ; statut inconnu → `unknown` ; `id` absent → null ; `weightKg` en chaîne `"12.50"` ou nombre → 12.5) ; `my_external_parcel_test.dart` (rôle, étapes triées par `occurredAt`) ; `external_parcel_repository_test.dart` avec `recording_dio.dart` : chaque méthode appelle le bon verbe et le bon chemin, `uploadPhoto` envoie `FormData` champ `file` et le query `announcementId`, `claimByToken` envoie `{"token": …}`, `answerDelivery` envoie `{"answer":"NOT_YET"}`.
- [ ] **Step 2:** `flutter test test/features/external_parcels/data` → FAIL.
- [ ] **Step 3:** Implémenter ; datasource sans logique (modèle `StoreWorkDatasource`), upload calqué sur `TrackingRepository.uploadTrackingPhoto` (`tracking_repository.dart:171`) ; enregistrer datasource et repository dans GetIt.
- [ ] **Step 4:** `flutter test test/features/external_parcels/data` → PASS.
- [ ] **Step 5:** Commit `feat(external-parcels): modèles, datasource et repository`.

---

## Tâche 2 : fiche du trajet, compteurs, jauge, carte « Colis » et bouton du bas

**Files:**
- Modify: `lib/features/matching/data/models/announcement_model.dart` (+ `.g.dart` par build_runner)
- Create: `lib/features/external_parcels/presentation/utils/trip_external_parcels.dart`
- Modify: `lib/features/matching/presentation/utils/trip_capacity.dart`, `lib/features/matching/presentation/widgets/trip_suitcase_gauge.dart`
- Modify: `lib/features/matching/presentation/widgets/trip_owner/trip_parcels_line.dart`
- Modify: `lib/features/matching/presentation/widgets/trip_owner/trip_owner_sticky_bar.dart` (+ son rendu du bouton)
- Test: `test/features/matching/data/models/announcement_model_test.dart`, `test/features/external_parcels/presentation/utils/trip_external_parcels_test.dart`, tests existants de `trip_capacity`, `trip_suitcase_gauge`, `trip_parcels_line`, `trip_owner_sticky_bar`

**Interfaces:**
- Consumes: rien des tâches précédentes.
- Produces:
  - `AnnouncementModel` : `final int? externalParcelCount;` `final double? externalParcelKg;` (**nullable, sans `defaultValue`** : l'absence est le signal « fonction éteinte »).
  - `bool tripExternalParcelsOn(AnnouncementModel trip)` → `trip.externalParcelCount != null`.
  - `bool canAddExternalParcel(AnnouncementModel trip)` → `tripExternalParcelsOn(trip)` && statut ∈ {`ACTIVE`,`FULL`,`IN_PROGRESS`} && trajet au kilo (pas au m³, même test que celui qui cache les kilos d'un bateau/route au volume dans `TripCapacity`) && pas un trajet dédié (même champ que l'app lit déjà pour un trajet issu d'une négociation ; s'il n'existe pas côté app, ne pas filtrer : le back répond 422 `external-parcel-trip-not-eligible`, géré tâche 4).
  - `TripCapacity` : nouveau champ `double externalKg` (0 si absent), pris dans la part réservée : `reservedKg` reste celui du back (qui inclut déjà les kilos hors Yadony réservés), la jauge découpe `externalKg` de la part réservée.
  - `TripFooterButton.addExternalParcel`.

- [ ] **Step 1: Tests qui échouent** :
  - modèle : JSON sans les deux champs → `null` ; avec `{"externalParcelCount":2,"externalParcelKg":7.5}` → 2 et 7.5.
  - `canAddExternalParcel` : vrai ACTIVE/FULL/IN_PROGRESS au kilo avec count 0 ; faux si count null, si COMPLETED, CANCELLED, DRAFT, si trajet au m³.
  - jauge : légende « Restant », « Hors Yadony », « Réservé » quand `externalKg > 0` (couleur du segment : `DonyColors` orange existant le plus proche de `#D96A3A`, couleur unie) ; légende inchangée quand 0 ou absent.
  - carte « Colis » (`tripParcelsLineFor`) : 1 réservé + 2 hors Yadony → titre « 3 colis · 5,00 € » (le gain ne compte que les colis Yadony), sous-titre contient « 2 hors Yadony » ; 0 colis Yadony + 2 hors Yadony → carte affichée, « 2 colis », sans montant ; `externalParcelCount` null → rendu actuel à l'identique.
  - pied (`tripFooterFor`) : nouvelle règle insérée **entre la règle 2 et la règle 3** : si `canAddExternalParcel(trip)` → `(primary: addExternalParcel, secondary: null)` (« Modifier » et « Partager l'affiche » restent dans le menu ⋯, `trip_owner_options_sheet.dart`) ; règles 1 et 2 inchangées et prioritaires ; count null → résultat actuel à l'identique (tous les tests existants restent verts).
  - widget : le bouton affiche « Ajouter un colis » (icône +, pleine largeur), tient sur une ligne en FR et EN à 360 dp, et appelle `context.push('/announcements/$id/external-parcels/new')` puis recharge la fiche (`AnnouncementDetailRequested`) si le retour vaut `true`.
- [ ] **Step 2:** `flutter test <fichiers ci-dessus>` → FAIL.
- [ ] **Step 3:** Implémenter ; `flutter pub run build_runner build --delete-conflicting-outputs` ; ARB : `tripFooterAddExternalParcel` (« Ajouter un colis » / « Add a parcel »), `listingSuitcaseGaugeExternal` (« Hors Yadony » / « Outside Yadony »), `tripParcelsLineExternal` (« {count} hors Yadony », pluriel ICU ; EN « {count} outside Yadony »).
- [ ] **Step 4:** Tests → PASS ; `flutter analyze`.
- [ ] **Step 5:** Commit `feat(external-parcels): compteurs du trajet, jauge et bouton Ajouter un colis`.

---

## Tâche 3 : colis hors Yadony dans la feuille « Colis dans le trajet » et la liste « Colis »

**Files:**
- Create: `lib/features/external_parcels/bloc/trip_external_parcels_cubit.dart` (+ state)
- Create: `lib/features/external_parcels/presentation/widgets/external_parcel_card.dart`
- Create: `lib/features/external_parcels/presentation/widgets/external_badge.dart`
- Modify: `lib/features/matching/presentation/widgets/trip_owner/trip_activity_sheets.dart` (`_ParcelsContent`, l. ~385)
- Modify: `lib/features/matching/presentation/screens/bid_list_screen.dart` (`_AcceptedList`, l. 369-470)
- Modify: `lib/app/router.dart` (providers des routes `/announcements/:id/trip` l. ~1598 et `/announcements/:id/bids` l. ~1575)
- Test: `test/features/external_parcels/bloc/trip_external_parcels_cubit_test.dart`, `test/features/external_parcels/presentation/widgets/external_parcel_card_test.dart`, tests existants de la feuille et de `bid_list_screen`

**Interfaces:**
- Consumes: `ExternalParcelRepository.listForTrip/transition`, `tripExternalParcelsOn` (tâche 2).
- Produces:
  - `TripExternalParcelsCubit(ExternalParcelRepository, AnalyticsService)` : `Future<void> load(String announcementId)`, `Future<void> act(String parcelId, ExternalParcelAction action)`, `void replace(ExternalParcel parcel)`. State : `enum TripExternalParcelsStatus { idle, loading, loaded, unavailable, failure }`, `List<ExternalParcel> parcels`, `String? busyId`, `Object? error` ; 404 → `unavailable` avec liste vide.
  - `ExternalParcelCard({required ExternalParcel parcel, required bool busy, String query = '', VoidCallback? onDelivered, VoidCallback? onNotify, VoidCallback? onTap})`.
  - `ExternalBadge()` : pastille « HORS YADONY » (maquette HY1bFeuille).

- [ ] **Step 1: Tests qui échouent** :
  - cubit : `load` émet loading puis loaded ; 404 → unavailable ; autre erreur → failure ; `act(deliver)` met `busyId`, remplace le colis rendu, `busyId` nul ; 409 `external-parcel-invalid-transition` → recharge la liste et garde l'erreur pour un message ; événements analytics `external_parcel_action` `{action}` sans donnée personnelle.
  - carte : montre photo, « Vêtements · 12 kg », nom du destinataire, badge « HORS YADONY », étape (« Remis au voyageur », « Arrivé », « Livré », « Rendu à l'expéditeur ») ; aucun montant ; statut ARRIVED → boutons « J'ai livré » et « Prévenir » (côte à côte : libellés courts) ; autre statut → aucun bouton ; la recherche (`query`) met en évidence le nom ou le numéro.
  - feuille et liste : quand `TripExternalParcelsCubit` a des colis, ils apparaissent après les colis Yadony, avec le badge ; filtre « Actifs » = `isOpen`, « Clôturés » = `isClosed` ; la recherche filtre aussi par nom du destinataire, nom de l'expéditeur et numéro ; `unavailable` ou liste vide → rendu actuel à l'identique ; le compteur de la feuille additionne les deux types.
- [ ] **Step 2:** `flutter test <fichiers>` → FAIL.
- [ ] **Step 3:** Implémenter ; le cubit n'est créé (et `load` appelé) sur les deux routes que si la fiche du trajet dit `tripExternalParcelsOn` ; « J'ai livré » → `act(deliver)` ; « Prévenir » → `openExternalParcelShare(context, parcel, arrival: true)` (tâche 5 : tant qu'elle n'existe pas, laisser le bouton derrière un `onNotify` nul qui le masque). ARB : `externalParcelBadge`, `externalParcelStep…` (une clé par statut), `externalParcelDelivered` (« J'ai livré » / « Delivered »), `externalParcelNotify` (« Prévenir » / « Notify »).
- [ ] **Step 4:** Tests → PASS.
- [ ] **Step 5:** Commit `feat(external-parcels): colis hors Yadony dans la feuille et la liste du trajet`.

---

## Tâche 4 : formulaire « Nouveau colis »

**Files:**
- Create: `lib/features/external_parcels/bloc/external_parcel_form_cubit.dart` (+ state)
- Create: `lib/features/external_parcels/presentation/screens/external_parcel_form_screen.dart`
- Create: `lib/features/external_parcels/presentation/widgets/phone_with_dial_code_field.dart`
- Modify: `lib/app/router.dart` (route `/announcements/:id/external-parcels/new`, hors shell, après l. ~1630)
- Test: `test/features/external_parcels/bloc/external_parcel_form_cubit_test.dart`, `test/features/external_parcels/presentation/screens/external_parcel_form_screen_test.dart`

**Interfaces:**
- Consumes: `ExternalParcelRepository.uploadPhoto/create`, `ExternalParcelDraft` (tâche 1), `DonyMediaService.pick`, `ContentCategorySelector` (`lib/features/content_categories/presentation/content_category_selector.dart`), `DialCodePicker` + `toE164` (`lib/core/phone/phone_country.dart`), `phone_validation.dart`.
- Produces:
  - Route `/announcements/:id/external-parcels/new` → `ExternalParcelFormScreen(announcementId)` ; `context.pop(true)` après création (le trajet recharge).
  - `ExternalParcelFormCubit(ExternalParcelRepository, DonyMediaService, AnalyticsService, {required String announcementId})` : `pickPhoto(ImageSource)`, `weightChanged(String)`, `categoryChanged(String)`, `senderNameChanged`, `senderPhoneChanged(String dialCode, String local)`, `recipientNameChanged`, `recipientPhoneChanged(String dialCode, String local)`, `submit()`. State : photo (`path`, `key`, `uploading`), champs, `Map<ExternalParcelField, String> fieldErrors` (`enum ExternalParcelField { photo, weight, category, senderName, senderPhone, recipientName, recipientPhone }`), `double? remainingKg`, `submitting`, `ExternalParcel? created`, `Object? error`.
  - Le bouton reste actif ; à l'appui, champs manquants → erreurs sous chaque champ, pas d'appel.

- [ ] **Step 1: Tests qui échouent** :
  - cubit : la photo s'envoie dès qu'elle est choisie (`uploadPhoto`) ; `MediaFileTooLargeException` → erreur sur photo ; `submit` sans photo ou un champ vide → `fieldErrors` sur chaque champ manquant, aucun `create` ; poids `0`, `-1`, `abc` → erreur poids ; poids `12,5` (virgule) → 12.5 ; téléphone local `771234567` avec `+221` → `+221771234567` ; numéro invalide → erreur sur le champ ; succès → `created` rempli, événement `external_parcel_created` `{weight_bucket}` ; 422 `weight-exceeds-capacity` avec `remainingKg: 4.5` → `fieldErrors[weight]` et `remainingKg` 4.5, saisies et `photo.key` conservées ; 422 `invalid-phone` → erreur sur les deux téléphones ; 422 `external-parcel-trip-not-eligible` ou `external-parcel-trip-limit` → `error` (message global) ; 404 `feature-disabled` → `error`.
  - écran (maquette HY2) : sections « Photo du colis », « Colis » (poids, nature), « Expéditeur » (nom, téléphone), « Destinataire » (nom, téléphone), astérisques (`requiredLabel: true`) ; bouton fixé en bas « Enregistrer le colis » ; message « Il reste 4,5 kg sur ce trajet » ; après succès, ouvre la feuille de partage (tâche 5) puis `pop(true)` ; aucun débordement à 360 dp FR et EN, `tester.takeException()` nul.
- [ ] **Step 2:** `flutter test <fichiers>` → FAIL.
- [ ] **Step 3:** Implémenter ; formulaire avec `CaSectionCard` / `CaSectionLabel` / `DonyTextField` ; contrôleurs de texte dans le `State` de l'écran ; le champ téléphone compose `DialCodePicker` et un `DonyTextField` (exemple `_PhoneInputStep`, `add_contact_sheets.dart:548`), indicatif par défaut = pays du téléphone du compte. ARB `externalParcelForm…`.
- [ ] **Step 4:** Tests → PASS.
- [ ] **Step 5:** Commit `feat(external-parcels): formulaire Nouveau colis`.

---

## Tâche 5 : partage (WhatsApp, SMS du téléphone, copier le lien)

**Files:**
- Create: `lib/features/external_parcels/bloc/external_parcel_share_cubit.dart`
- Create: `lib/features/external_parcels/presentation/widgets/external_parcel_share_sheet.dart`
- Modify: `external_parcel_card.dart` (« Prévenir »), `external_parcel_form_screen.dart` (après création)
- Test: `test/features/external_parcels/bloc/external_parcel_share_cubit_test.dart`, `test/features/external_parcels/presentation/widgets/external_parcel_share_sheet_test.dart` (avec `test/helpers/recording_url_launcher.dart`)

**Interfaces:**
- Consumes: `ExternalParcelRepository.share`, `whatsAppChatUri`, `whatsAppShareUri`, `smsUri`, `ContactLinkLauncher.open` (`lib/core/utils/contact_links.dart`), `Clipboard.setData`.
- Produces: `Future<void> openExternalParcelShare(BuildContext context, ExternalParcel parcel, {required bool arrival})` : `DonyBottomSheet.show(analyticsName: 'external-parcel/share', …)`.

- [ ] **Step 1: Tests qui échouent** :
  - cubit : charge `share` ; 410 `external-parcel-anonymized` → état `gone` ; erreur réseau → `failure` avec « Réessayer ».
  - feuille (maquettes HY3 et HY6) : `arrival: false` → titre « Prévenir l'expéditeur », destinataire du geste = `senderPhone`, message = `senderMessage` ; `arrival: true` → « Prévenir le destinataire », `recipientPhone`, `recipientArrivalMessage` ; trois boutons empilés dans `stickyBottom` : « WhatsApp », « SMS », « Copier le lien » ; WhatsApp ouvre `wa.me/<numéro sans +>?text=…` ; numéro non international → `whatsAppShareUri` ; SMS ouvre `sms:` avec `body` selon la plateforme ; Copier met `trackingUrl` dans le presse-papiers et affiche « Lien copié » ; `ContactLinkLauncher.open` qui rend `false` → snack « Impossible d'ouvrir l'app » ; analytics `external_parcel_shared` `{channel, moment}` (`moment` = `creation`|`arrival`), sans numéro ni texte.
- [ ] **Step 2:** `flutter test <fichiers>` → FAIL.
- [ ] **Step 3:** Implémenter (modèle `prevenir_destinataire_card.dart`) ; brancher sur la carte (« Prévenir ») et après la création. ARB `externalParcelShare…`.
- [ ] **Step 4:** Tests → PASS.
- [ ] **Step 5:** Commit `feat(external-parcels): partage WhatsApp, SMS et lien`.

---

## Tâche 6 : question bloquante « Avez-vous livré ? » (`ASK_EXTERNAL_DELIVERY`)

**Files:**
- Modify: `lib/features/handover_confirmation/data/models/pending_confirmation.dart`
- Modify: `lib/features/handover_confirmation/bloc/pending_screen.dart` (`kSupportedPendingKinds`, regroupements)
- Modify: `lib/features/handover_confirmation/bloc/pending_confirmation_bloc.dart` (`_planFor` l. ~419, `_answer`, `_onPush` l. ~153)
- Modify: `lib/features/handover_confirmation/bloc/pending_confirmation_event.dart` (`PendingAnswer`)
- Modify: `lib/features/handover_confirmation/presentation/pending_confirmation_host.dart` (switch l. 141-185)
- Create: `lib/features/handover_confirmation/presentation/screens/external_delivery_screen.dart`
- Modify: `lib/core/di/injection.dart` (le bloc reçoit `ExternalParcelRepository`)
- Test: `test/features/handover_confirmation/**` (dont `helpers/pending_fakes.dart`, `presentation/all_kinds_rendered_test.dart`), nouveau `presentation/screens/external_delivery_screen_test.dart`

**Interfaces:**
- Consumes: `ExternalParcelRepository.answerDelivery`, `ExternalDeliveryAnswer` (tâche 1).
- Produces:
  - `PendingConfirmationKind.askExternalDelivery('ASK_EXTERNAL_DELIVERY')`, `isQuestion` vrai.
  - `PendingConfirmation` : `declarationId` et `bidId` deviennent `String?` ; nouveau `String? externalParcelId` ; `fromJson` rend `null` si `kind` inconnu, ou si (kind ≠ askExternalDelivery et (`declarationId` ou `bidId` manquent)), ou si (kind = askExternalDelivery et `externalParcelId` manque).
  - `PendingAnswer.returned('returned')` ajouté (`delivered`, `notYet` existent).

- [ ] **Step 1: Tests qui échouent** :
  - modèle : ligne externe complète décodée ; externe sans `externalParcelId` → null ; ligne bid sans `bidId` → null (inchangé) ; kind inconnu → null.
  - écran (maquette HY8) : titre « Avez-vous livré ce colis ? », ligne colis (badge « HORS YADONY », `parcelSummary`, « Pour {recipientName} », `tripLabel`, numéro), trois boutons empilés « Livré », « Pas encore », « Rendu à l'expéditeur » ; aucun montant ni paiement.
  - bloc : réponse « Livré » → `answerDelivery(id, delivered)` puis ligne suivante ; « Pas encore » → `notYet`, la ligne sort jusqu'à `snoozedUntil` ; « Rendu » → `returned` ; erreur 409 → ligne retirée et liste rechargée ; plusieurs lignes externes du même trajet s'enchaînent une par une ; regroupement des écrans existants avec des identifiants nuls sans exception ; `_onPush` recharge sur `EXTERNAL_DELIVERY_QUESTION`.
  - `all_kinds_rendered_test.dart` couvre le nouveau kind.
- [ ] **Step 2:** `flutter test test/features/handover_confirmation` → FAIL.
- [ ] **Step 3:** Implémenter. L'interrupteur `kHandoverConfirmationsLive` ne doit **pas** cacher ce kind : la question hors Yadony suit le drapeau back seul (le back ne sert la ligne que drapeau allumé). Si la gate filtre tout quand l'interrupteur est éteint, laisser passer `askExternalDelivery` et le tester. ARB `externalDelivery…`.
- [ ] **Step 4:** `flutter test test/features/handover_confirmation` → PASS (tous les anciens tests aussi).
- [ ] **Step 5:** Commit `feat(confirmations): question Avez-vous livré pour les colis hors Yadony`.

---

## Tâche 7 : notifications push et boîte de réception

**Files:**
- Modify: `lib/features/notifications/notification_route_resolver.dart`
- Modify: `lib/features/notifications/foreground_push_refresh.dart`
- Modify: `lib/app/open_deep_link.dart` (`_idKeys` si nécessaire)
- Test: `test/features/notifications/notification_route_resolver_test.dart`, test de `foreground_push_refresh`

**Interfaces:**
- Produces: `resolveNotificationRoute('EXTERNAL_DELIVERY_QUESTION', {announcementId})` → `/announcements/$announcementId/trip` (UUID gardé) ; `EXTERNAL_PARCEL_UPDATE` et `EXTERNAL_PARCEL_RECIPIENT_UPDATE` → `/envois` ; identifiant invalide → `null`.

- [ ] **Step 1: Tests qui échouent** pour les trois types, avec UUID valide et invalide ; `ForegroundPushRefresh.forType('EXTERNAL_PARCEL_UPDATE')` rafraîchit Mes colis (même cible que les mises à jour de colis existantes) ; `EXTERNAL_DELIVERY_QUESTION` rafraîchit les confirmations en attente.
- [ ] **Step 2:** FAIL. **Step 3:** Implémenter. **Step 4:** PASS.
- [ ] **Step 5:** Commit `feat(notifications): routes des pushs colis hors Yadony`.

---

## Tâche 8 : Mes colis

**Files:**
- Create: `lib/features/external_parcels/bloc/my_external_parcels_cubit.dart`
- Create: `lib/features/external_parcels/presentation/widgets/external_shipment_card.dart`
- Create: `lib/features/external_parcels/presentation/widgets/external_parcel_detail_sheet.dart`
- Modify: `lib/features/matching/presentation/screens/mes_colis_screen.dart` (`MultiBlocProvider` l. 54), `shipment_list_screen.dart` (`_ShipmentListContent` l. ~127, rafraîchissement au même moment que `BidMyListAutoRefreshRequested`)
- Test: `test/features/external_parcels/bloc/my_external_parcels_cubit_test.dart`, widget tests carte + feuille, tests existants de `mes_colis_screen` / `shipment_list_screen`

**Interfaces:**
- Consumes: `ExternalParcelRepository.mine`, `MyExternalParcel` (tâche 1), `ShipmentStepper(currentStep)`.
- Produces: `MyExternalParcelsCubit(ExternalParcelRepository, AnalyticsService)` : `load()`, `void add(MyExternalParcel)` (utilisé par la tâche 9 après un rattachement) ; état `loading|loaded|unavailable|failure`, `List<MyExternalParcel>`.

- [ ] **Step 1: Tests qui échouent** :
  - cubit : 404 → unavailable (liste vide, aucune erreur affichée) ; `add` ajoute sans doublon (même `id` remplacé).
  - carte (maquette HY9) : badge « HORS YADONY », « Paris → Dakar », « Vêtements · 12 kg », « Pour Khady » (rôle expéditeur, `counterpartFirstName`) ou « De Moussa » (rôle destinataire), voyageur `travelerFirstName`, frise `ShipmentStepper` (étapes 1 remis, 2 en route, 3 arrivé, 4 livré) ; aucun prix, bouton de paiement, annulation, avis ou litige.
  - feuille détail : photo, étapes avec heure locale, bouton « Ouvrir le suivi » qui ouvre `trackingUrl` dans le navigateur (`ExternalUrlLauncher`).
  - liste : colis hors Yadony mêlés aux colis Yadony par date de départ, soumis aux filtres d'état existants (En route = ouvert, livrés = clos) ; `unavailable` → liste actuelle à l'identique.
- [ ] **Step 2:** FAIL. **Step 3:** Implémenter ; ARB `externalShipment…`. **Step 4:** PASS.
- [ ] **Step 5:** Commit `feat(external-parcels): colis hors Yadony dans Mes colis`.

---

## Tâche 9 : Suivi, « Ajouter à mes colis »

**Files:**
- Create: `lib/features/external_parcels/bloc/external_parcel_claim_cubit.dart`
- Create: `lib/features/external_parcels/presentation/widgets/external_claim_result.dart`
- Modify: `lib/features/tracking/bloc/suivi_cubit.dart` (`trackNumber` l. ~759 : sur 404 d'un numéro `DON-`, effet `SuiviOfferExternalClaim(number)`), `lib/features/tracking/presentation/screens/suivi_screen.dart` (traitement de l'effet, l. ~494), `lib/features/tracking/presentation/widgets/suivi_track_panel.dart`
- Test: `test/features/external_parcels/bloc/external_parcel_claim_cubit_test.dart`, tests existants de `suivi_cubit` et `suivi_screen`, widget test du résultat

**Interfaces:**
- Consumes: `ExternalParcelRepository.claimByNumber/claimByToken`, `MyExternalParcelsCubit.add` (via `EnvoisRefreshNotifier`, `lib/core/di/envois_refresh_notifier.dart`, si le cubit de Mes colis n'est pas monté).
- Produces: `ExternalParcelClaimCubit` : `claimNumber(String)`, `claimToken(String)` ; état `idle|claiming|claimed(MyExternalParcel)|notYours|tooMany|unavailable|failure`.

- [ ] **Step 1: Tests qui échouent** :
  - `trackNumber('DON-77B1MN3P')` qui reçoit 404 de `/tracking/search` → effet `SuiviOfferExternalClaim` ; numéro trouvé → comportement actuel ; 404 sur un texte qui n'est pas `DON-` → comportement actuel.
  - claim : 403 `external-parcel-not-yours` → `notYours` ; 429 → `tooMany` ; 404 `feature-disabled` → `unavailable` (le panneau garde son message actuel « numéro introuvable ») ; succès → `claimed`, `EnvoisRefreshNotifier` notifié, analytics `external_parcel_claimed` `{via: number|link}`.
  - panneau (maquette HY7) : carte résultat sous le champ, « Paris → Dakar », badge, résumé, bouton « Ajouter à mes colis » ; `notYours` → « Ce colis n'est pas lié à votre numéro. Demandez au voyageur de vérifier le numéro saisi. » ; `claimed` → « Ajouté à vos colis » + lien vers `/envois`.
- [ ] **Step 2:** FAIL. **Step 3:** Implémenter ; ARB `externalClaim…`. **Step 4:** PASS (anciens tests Suivi verts).
- [ ] **Step 5:** Commit `feat(suivi): ajouter un colis hors Yadony à mes colis`.

Note : un 404 de `/tracking/search` doit renvoyer à la proposition seulement si la recherche ne connaît pas le numéro. Le rattachement ne révèle rien : la carte de la maquette HY7 (trajet, résumé) n'est montrée **qu'après** un rattachement réussi. Avant, la proposition dit seulement « Ce numéro n'est pas un colis réservé sur Yadony. S'il vous a été confié hors Yadony, ajoutez-le à vos colis. » + bouton « Ajouter à mes colis ».

---

## Tâche 10 : lien `/c/{token}` et `yadony://external-parcel?token=`

**Files:**
- Create: `lib/app/external_parcel_deep_link.dart`
- Create: `lib/features/external_parcels/data/pending_external_claim_store.dart`
- Modify: `lib/app/app.dart` (`_handleDeepLink` ~l. 346, avant `handleOpenDeepLink`)
- Modify: `android/app/src/main/AndroidManifest.xml` (à côté des l. 194 et 210 : `<data android:scheme="yadony" android:host="external-parcel"/>` et `<data … android:pathPrefix="/c/"/>` dans le filtre https vérifié)
- Test: `test/app/external_parcel_deep_link_test.dart`

**Interfaces:**
- Consumes: `ExternalParcelClaimCubit.claimToken` (tâche 9).
- Produces: `bool isExternalParcelLink(Uri)`, `String? resolveExternalParcelToken(Uri)` (`yadony://external-parcel?token=X` et `https://yadony.com/c/X`, `www.` accepté ; jeton vide ou de plus de 64 caractères → null) ; `handleExternalParcelDeepLink(Uri)` range le jeton dans `PendingExternalClaimStore` (jamais dans la route) et envoie `/tracking?mode=track` par `_deepLinkGate.dispatch`, qui attend PIN et connexion ; à l'ouverture de Suivi, le jeton est consommé une fois (`claimToken`), puis effacé.

- [ ] **Step 1: Tests qui échouent** : résolution des deux formes, refus de `https://autre.com/c/X`, de `/c/` vide, de `yadony://invite?token=` ; le jeton n'apparaît dans aucune route ; consommé une seule fois ; utilisateur non connecté → la route attend la connexion (même chemin que l'invitation, `invite_deep_link.dart`).
- [ ] **Step 2:** FAIL. **Step 3:** Implémenter (modèle `lib/app/invite_deep_link.dart` + `PendingInviteTokenStore`). **Step 4:** PASS.
- [ ] **Step 5:** Commit `feat(deeplink): ouvrir un colis hors Yadony depuis son lien`.

Hors de ce dépôt, à signaler dans la PR : AASA de yadony-web avec `/c/*` et règle `_redirects` `/c/*` vers le back (condition d'allumage déjà notée).

---

## Tâche 11 : finitions et vérification

**Files:**
- Modify: `dony_app/CLAUDE.md` (table des événements analytics : `external_parcel_created`, `external_parcel_shared`, `external_parcel_action`, `external_parcel_claimed`, écrans `external-parcel/new`, `external-parcel/share`, `confirmations/external-delivery`)
- Modify: catalogue l10n (`dart run tool/gen_l10n_catalog.dart`)
- Create: `docs/stories-done/story-colis-hors-yadony-app.md` (ce qui est livré, PR back jumelle, conditions d'allumage restantes)

- [ ] **Step 1:** `flutter gen-l10n && dart run tool/gen_l10n_catalog.dart && dart run tool/check_hardcoded_strings.dart` → 0 chaîne en dur.
- [ ] **Step 2:** `flutter analyze` → aucune remarque ; `dart format --set-exit-if-changed lib/ test/ tool/` → rien.
- [ ] **Step 3:** `flutter test --coverage --exclude-tags golden` → tout vert ; couverture globale ≥ 90 % (même calcul que le job `coverage` de la CI).
- [ ] **Step 4:** Vérifier à 360 dp, FR et EN, que chaque nouveau bouton tient sur une ligne (widget tests des tâches 2, 3, 4, 5, 6, 8, 9).
- [ ] **Step 5:** Commit `docs: story colis hors Yadony app, événements analytics`. PR app : cite la PR back B1 et #817, se fusionne après B1, CI entièrement verte.
