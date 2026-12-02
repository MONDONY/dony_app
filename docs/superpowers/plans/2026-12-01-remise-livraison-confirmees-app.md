# Remise et livraison confirmées (app) : plan d'implémentation

> **Pour les agents :** SOUS-SKILL REQUIS : utiliser superpowers:subagent-driven-development (recommandé) ou superpowers:executing-plans pour exécuter ce plan tâche par tâche. Les étapes utilisent des cases `- [ ]`.

**Goal :** quand l'expéditeur ou le voyageur doit confirmer une remise ou une livraison, l'app affiche une fenêtre bloquante (11 écrans des maquettes) qui revient à chaque ouverture, et la fiche du colis porte les boutons « J'ai donné mon colis », « J'ai livré » et « Reçu ».

**Architecture :** nouvelle feature `lib/features/handover_confirmation/` (`bloc/` `data/` `presentation/`). Un `PendingConfirmationBloc` global (singleton GetIt) lit `GET /me/pending-confirmations` au lancement, à **chaque** reprise, à la réception d'un push concerné et après chaque réponse ; il calcule l'écran à montrer et porte les étapes internes (3, 3b, 2a, photos). `PendingConfirmationGate` est posé dans le `builder` de `MaterialApp.router`, comme `MaintenanceGate` : il recouvre l'app sans la démonter, se masque tant que l'écran du dessus est une sortie (conversation, messages, support) ou une porte (PIN, connexion, appel, mise à jour forcée), et réapparaît au retour. Les étapes sont des états du bloc, jamais des routes. Les boutons de la fiche colis passent par un `ParcelDeclarationCubit` (factory). Quatre lots livrables, tous éteints par l'interrupteur `kHandoverConfirmationsLive` jusqu'au dernier.

**Tech Stack :** Flutter, flutter_bloc + bloc_test + mocktail, GetIt, GoRouter 14, Dio (`ApiClient`), `DonyMediaService` (appareil photo système), ARB FR (modèle) + EN, PostHog via `AnalyticsService`.

**Spec :** `dony-back/docs/superpowers/specs/2026-11-30-remise-livraison-confirmees-design.md` (§ 5 parcours, § 6.3 app). Contrat : PR MONDONY/yadony-back#809, worktree `dony-back/.claude/worktrees/remise-livraison-confirmees` (`tracking/declaration/HandoverDeclarationController.java`, `PendingConfirmationsService.java`, `dto/*`). Maquettes : artefact https://claude.ai/artifact/Ux4RZbRP1qiumn6C89Dd6C (11 planches, `canvas.json`). Fiches de l'assistant : branche back `feature/remise-livraison-fiches` (commit 358790ede).

## Global Constraints

- Réponses, commentaires, messages de commit et textes en français. Marque visible : « Yadony ».
- Worktree `dony_app-worktrees/remise-livraison` créé depuis `origin/main` (la copie locale `dony_app` a 129 commits de retard). Premier geste : `flutter pub get` dans le worktree. Une branche par lot : `feature/confirmations-lot1-garde`, `-lot2-remise`, `-lot3-livraison`, `-lot4-litige`, chacune partant de la précédente. Jamais sur `main`, jamais de ligne `Co-Authored-By`.
- PR jumelles : chaque PR cite MONDONY/yadony-back#809 et ne se fusionne qu'après elle (ordre back → admin → app). Ancien contrat toléré : un 404 sur `GET /me/pending-confirmations` (`feature-disabled`, drapeau éteint, ou route absente) vaut « rien en attente » et masque tous les boutons de déclaration ; tout champ absent est facultatif (champ d'écran absent = ligne masquée ; `snoozedUntil` absent = question non reportée ; `declarations` absent de `GET /bids/{id}` = `[]`). Le contrat #809 est complet : plus aucune lecture `GET /bids/{id}` par colis pour la fenêtre.
- **Interrupteur** `kHandoverConfirmationsLive = bool.fromEnvironment('HANDOVER_CONFIRMATIONS_LIVE', defaultValue: false)` jusqu'à la Task 17. Raison : lire la liste pose `users.pending_confirmations_seen_at`, et le back valide alors d'office une livraison à 48 h en supposant que l'app sait afficher l'écran 7. Aucun build distribué ne lit la liste avant que les 6 `kind` aient leur écran. Recette d'un lot intermédiaire : `--dart-define=HANDOVER_CONFIRMATIONS_LIVE=true`.
- Fusion sur `main` = build staging automatique vers TestFlight et Play interne (workflow `Deploy stores`) : l'écrire dans chaque PR. Aucun autre build (`flutter build`, IPA, APK, AAB) sans accord explicite du propriétaire, demandé à chaque fois.
- BLoC uniquement (jamais `setState`), GoRouter uniquement (jamais `Navigator.push` ; le seul `Navigator` ajouté est celui de la fenêtre, à page unique déclarée par `pages:`), GetIt, Dio via `ApiClient`.
- Aucune nouvelle route GoRouter : la fenêtre vit hors du routeur. Ses écrans se mesurent par `AnalyticsService.logScreen('confirmations/...')`.
- Boutons : `DonyButton` jamais dans le `child` d'un `DonyBottomSheet` (toujours `stickyBottom`) ; dans la fenêtre, toujours dans la zone collante de `ConfirmationFrame`. Libellé sur une ligne, à sa taille normale, en FR et en EN, à 360 dp. Deux boutons côte à côte seulement pour « Pas reçu » / « Reçu » (« Not received » / « Received ») ; tous les autres s'empilent en pleine largeur, le principal en haut. Liens avec icône : `maxLines: 1`, `softWrap: false`, prénom coupé par `buttonFirstName`.
- Aucun tiret cadratin dans l'UI, aucun dégradé, couleurs lues dans le `ColorScheme`, cibles ≥ 44 pt, aucune icône camion.
- Textes par `context.l10n` ; `dart run tool/check_hardcoded_strings.dart` à 0. ARB modèle = `app_fr.arb`.
- Analytics : noms dans `AnalyticsEvents`, émis dans le bloc ou le cubit, `unawaited`, jamais de nom, de numéro de suivi ni d'identifiant dans les propriétés. Table des événements de `dony_app/CLAUDE.md` mise à jour (Task 17).
- Contenu de la fenêtre enveloppé dans `DonyReplayMask` (noms, photos, colis).
- Tests : `blocTest` pour bloc et cubit, tests de widget pour chaque écran (FR et EN, 360 dp). Couverture ≥ 90 % sur `lib/features/handover_confirmation/` et ≥ 90 % globale. Une seule commande Flutter à la fois ; la suite complète dépasse 600 s et part en arrière-plan : lire la fin de son fichier de sortie, ne jamais la relancer.
- Fiches de l'assistant (branche `feature/remise-livraison-fiches`) : elles citent « J'ai donné mon colis », « J'ai livré », « J'ai tout reçu », « Reçu », « Pas reçu », « Avez-vous remis votre colis ? », « Avez-vous livré ? » et les routes `/envois` et `/support`, présentes dans `router.dart`. Tout libellé changé ici se reporte dans les fiches FR et EN de cette branche.
- Valeurs de la spec : photo toujours facultative, pas de numéro de suivi demandé, « J'ai tout reçu » envoie la liste exacte affichée (tout ou rien), validation automatique 48 h après la déclaration (compteur affiché, jamais calculé autrement que par `autoConfirmAt`), deux sorties seulement (écrire à l'autre partie, support).

## Review Focus

1. **« Non, pas encore » en boucle.** Le back laisse la question `ASKED` dans la liste après `NOT_YET` : relue à la reprise suivante, la fenêtre reviendrait aussitôt. Attendu : la question (toujours listée par le back) disparaît jusqu'à `snoozedUntil` (instant UTC de la prochaine relance) puis revient ; aucun report local. Un back ancien sans `snoozedUntil` fait revenir la question à la reprise suivante (toléré). Tests : Task 2 `question_reportee_non_bloquante`, Task 6 `pas_encore_ferme_puis_revient_apres_snoozedUntil`.
2. **Relecture pendant l'écran photo.** Après « Reçu » ou « J'ai tout reçu », le colis quitte la liste ; un push ou une reprise relit la liste. Attendu : la fenêtre reste ouverte sur les photos jusqu'à « Terminer » ou « Passer ». Test : Task 8 `relecture_pendant_photos_garde_la_fenetre`.
3. **Fenêtre au mauvais moment.** Verrou PIN, connexion, onboarding, mise à jour forcée, appel audio entrant. Attendu : jamais recouverts (sinon le verrou est contourné ou l'appel inatteignable). Test : Task 4 `masquee_sur_les_portes_et_l_appel`.
4. **Réponse périmée.** Colis scanné ou livré par code entre-temps, autre appareil, « J'ai tout reçu » sur une liste changée. Attendu : 409/422 de péremption → liste relue, bandeau « la liste a changé », aucun écran figé. Tests : Task 7 `reponse_perimee_relit_la_liste`, Task 8 `confirm_all_liste_perimee_revient_a_la_liste`.
5. **Back ancien, drapeau éteint, réseau coupé.** Attendu : 404 → ni fenêtre ni bouton ; erreur passagère → la dernière liste connue reste (couper le réseau ne fait pas sortir de la fenêtre). Test : Task 3 `erreur_passagere_garde_la_liste`, `introuvable_rend_indisponible`.

## Décisions de ce plan (à valider par le propriétaire)

- Photo envoyée **après** la confirmation (`POST /tracking/declarations/{id}/photo`), y compris pour un seul colis : la remise est acquise même si l'envoi de la photo échoue.
- Écran 4 : appareil photo système (`DonyMediaService`) derrière un cadre visuel ; « Colis détecté » devient « Photo prise » (aucune reconnaissance d'image, § 8 de la spec). Pas de GPS : les points d'accès des déclarations n'en prennent pas.
- Données d'écran (date limite de dépôt, arrivée, destinataire « Prénom N. », lieu, poids, contenu, avatar) lues dans `GET /me/pending-confirmations` (#809, champs facultatifs par `kind`) ; ligne masquée quand le champ est absent, aucun appel `GET /bids/{id}` par colis. Avatars : photo `counterpartAvatarUrl` si présente, sinon initiales calculées depuis le nom (« Prénom N. » pour le destinataire). « Membre depuis » (écran 3b) retiré : l'app ne l'a nulle part.
- Textes neutres en genre (« prévenu·e », « l'a-t-elle », « payé ») réécrits ; lien de l'écran 5 raccourci en « Je ne l'ai pas encore remis » pour tenir sur une ligne.
- « J'ai tout reçu » masqué quand le trajet n'a qu'un colis en attente.
- Dialogues de confirmation pour « J'ai donné mon colis » (fiche et conversation) et pour « Reçu » spontané de l'expéditeur (versement irréversible).
- Pas de scarabée 🐞 dans la fenêtre (hors routeur, comme l'écran de maintenance) ; la sortie Support reste toujours visible.

---

## Fichiers

```
lib/features/handover_confirmation/
  data/models/pending_confirmation.dart        PendingConfirmationKind, PendingConfirmation.fromJson
  data/models/declaration_result.dart          DeclarationResult.fromJson
  data/models/declaration_actions.dart         DeclareAction, RespondAction (valeurs du fil)
  data/models/bid_declaration.dart             (Lot 4) BidDeclaration.fromJson
  data/repositories/handover_declaration_repository.dart
  bloc/pending_screen.dart                     PendingScreen, resolvePendingScreen, kSupportedPendingKinds
  bloc/pending_confirmation_event.dart / _state.dart / _bloc.dart
  bloc/parcel_declaration_cubit.dart / _state.dart
  presentation/pending_confirmation_gate.dart  GateRouting, règles d'emplacement, PendingConfirmationGate
  presentation/pending_confirmation_host.dart  PendingExits, écran selon l'état
  presentation/declaration_labels.dart         dates, élision, heures restantes
  presentation/widgets/confirmation_frame.dart, confirmation_exits.dart, parcel_line.dart, counterpart_line.dart, photo_slot.dart
  presentation/screens/ ask_handover_screen.dart (1), confirm_handover_list_screen.dart (2), confirm_handover_one_screen.dart (3),
    deny_handover_screen.dart (3b), certify_all_screen.dart (2a), handover_photos_screen.dart (4 et 2b),
    handover_denied_notice_screen.dart (5), ask_delivery_screen.dart (6), confirm_delivery_screen.dart (7), delivery_denied_screen.dart (8)
  presentation/parcel/declaration_card.dart, delivered_declaration_sheet.dart, chat_handover_link.dart
test/features/handover_confirmation/ (même arborescence) + helpers/gate_harness.dart
```

Fichiers existants modifiés : `lib/app/app.dart`, `lib/core/di/injection.dart`, `lib/core/error/error_catalog.dart`, `lib/core/services/analytics_events.dart`, `lib/l10n/app_fr.arb`, `lib/l10n/app_en.arb`, `lib/features/notifications/notification_route_resolver.dart`, `lib/features/matching/presentation/widgets/bid_detail/sender_detail_body.dart` et `traveler_detail_body.dart`, `lib/features/messaging/presentation/chat_screen.dart`, `lib/features/messaging/data/models/conversation_model.dart`, `lib/features/matching/data/models/bid_model.dart` (Lot 4), `CLAUDE.md`.

## Table des réponses (référence des Tasks 6 à 15)

| `PendingAnswer` | écran (`kind`, étape) | appel | suite en cas de succès |
|---|---|---|---|
| `handedOver` | 1 `ASK_SENDER_HANDOVER` | `declare(bidId, HANDED_OVER)` | relecture |
| `notYet` | 1 ou 6 (`ASK_*`) | `respond(id, NOT_YET)` | relecture : la question reste listée avec `snoozedUntil`, la garde la masque jusque-là |
| `received` | 2, étape `PendingConfirmOne` | `respond(id, CONFIRM)` | étape `PendingPhotos([cible])` (écran 4) |
| `notReceived` | 2, étape `PendingDenyOne` | `respond(id, DENY)` | relecture |
| `certifyAll` | 2, étape `PendingCertifyAll` | `confirmAll(announcementId, ids affichés)` | étape `PendingPhotos(cibles)` (écran 2b) |
| `acknowledge` | 5 `HANDOVER_DENIED_NOTICE` | `respond(id, ACKNOWLEDGE)` | relecture |
| `withdraw` | 5 ou 8 | `respond(id, WITHDRAW)` | relecture |
| `delivered` | 6 `ASK_TRAVELER_DELIVERY` | photo éventuelle envoyée, puis `declare(bidId, DELIVERED, photoKey)` | relecture |
| `received` | 7 `CONFIRM_DELIVERY` | `respond(id, CONFIRM)` | relecture |
| `notReceived` | 7 | `respond(id, DENY)` | relecture |
| `contest` | 8 `DELIVERY_DENIED` | `respond(id, CONTEST)` | relecture |

Erreurs : un code de `kStaleDeclarationCodes` (`declaration-not-open`, `declaration-list-stale`, `declaration-not-found`, `parcel-already-delivered`, `bid-not-accepted`, `bid-not-deliverable`) → étape `PendingOverview`, `listChanged: true`, relecture, pas de bandeau d'erreur. Toute autre `AppException` → `error` posé, étape inchangée, bouton réactivé.

---

## Lot 1 : garde et liste (branche `feature/confirmations-lot1-garde`)

### Task 1: modèles et dépôt des déclarations

**Files:**
- Create: `lib/features/handover_confirmation/data/models/pending_confirmation.dart`, `declaration_result.dart`, `declaration_actions.dart`, `data/repositories/handover_declaration_repository.dart`
- Modify: `lib/core/di/injection.dart` (près de `TrackingRepository`, l. ~1586)
- Test: `test/features/handover_confirmation/data/pending_confirmation_test.dart`, `handover_declaration_repository_test.dart`

**Interfaces:**
- Consumes: `ApiClient`, `TrackingRepository.uploadTrackingPhoto(String bidId, String filePath) → Future<String>` (`POST /storage/upload/tracking`, voyageur seulement), `parseServerDateTime` (`core/utils/server_date_time.dart`).
- Produces:
  - `enum PendingConfirmationKind { askSenderHandover('ASK_SENDER_HANDOVER'), confirmHandover('CONFIRM_HANDOVER'), handoverDeniedNotice('HANDOVER_DENIED_NOTICE'), askTravelerDelivery('ASK_TRAVELER_DELIVERY'), confirmDelivery('CONFIRM_DELIVERY'), deliveryDenied('DELIVERY_DENIED') }` avec `final String wire`, `static PendingConfirmationKind? fromWire(String?)`, `bool get isQuestion` (vrai pour les deux `ask*`), `String get analytics` (`ask_sender_handover`…).
  - `class PendingConfirmation extends Equatable` : `declarationId`, `kind`, `bidId`, `announcementId`, `tripLabel`, `counterpartName`, `counterpartInitials`, `parcelSummary` (String, `''` si absent), `trackingNumber`, `declaredAt`, `autoConfirmAt`, `declarationPhotoUrl` (String?/DateTime? UTC), `snoozedUntil` (DateTime? UTC, absent si nul), puis les 8 champs d'écran facultatifs (absent = masquer la ligne) : `handoverDeadline` (DateTime?, `ASK_SENDER_HANDOVER`), `weightKg` (double?), `contentCategory` (String?), `counterpartAvatarUrl` (String?) (`CONFIRM_HANDOVER`), `arrivalCity` (String?), `arrivalDate` (DateTime? lue en `YYYY-MM-DD`, jour calendaire sans heure ni fuseau, `ASK_TRAVELER_DELIVERY`), `recipientName` (String?, « Prénom N. », écrans 6, 7, 8), `deliveryPlace` (String?, écrans 6 et 7). Getter `String get recipientInitials`/`counterpartInitials` calculés depuis « Prénom N. » pour l'avatar du destinataire. `static PendingConfirmation? fromJson(Map<String, dynamic>)` rend `null` si `kind` inconnu ou si `declarationId`/`bidId` manque.
  - `enum DeclareAction { handedOver('HANDED_OVER'), delivered('DELIVERED'), received('RECEIVED') }`, `enum RespondAction { notYet('NOT_YET'), confirm('CONFIRM'), deny('DENY'), contest('CONTEST'), withdraw('WITHDRAW'), correctToReceived('CORRECT_TO_RECEIVED'), acknowledge('ACKNOWLEDGE') }`, chacun avec `wire` et `analytics` (snake_case minuscule).
  - `class DeclarationResult extends Equatable { id, bidId, stage, status, autoConfirmAt }` + `fromJson`.
  - `sealed class PendingFetch` ; `final class PendingFetchLoaded(List<PendingConfirmation> items)` ; `final class PendingFetchUnavailable()`.
  - `class HandoverDeclarationRepository(ApiClient api, TrackingRepository tracking)` :
    - `Future<PendingFetch> fetchPending()` → `GET /me/pending-confirmations` ; `NotFoundException` (après `unwrapDioError`) → `PendingFetchUnavailable` ; autre erreur relancée ; éléments illisibles ignorés.
    - `Future<DeclarationResult> declare(String bidId, DeclareAction action, {String? photoKey})` → `POST /tracking/{bidId}/declarations` `{action, photoKey?}`
    - `Future<DeclarationResult> respond(String declarationId, RespondAction action, {String? photoKey})` → `POST /tracking/declarations/{id}/respond`
    - `Future<List<DeclarationResult>> confirmAll(String announcementId, List<String> declarationIds)` → `POST /tracking/announcements/{announcementId}/declarations/confirm-all` `{declarationIds}`
    - `Future<void> attachPhoto(String declarationId, String photoKey)` → `POST /tracking/declarations/{id}/photo` (204)
    - `Future<String> uploadPhoto(String bidId, String filePath)` délègue à `TrackingRepository`.
  - DI : `getIt.registerLazySingleton<HandoverDeclarationRepository>(() => HandoverDeclarationRepository(getIt<ApiClient>(), getIt<TrackingRepository>()))`.

- [ ] **Step 1 : tests des modèles** : `kind_inconnu_rend_null`, `champs_facultatifs_absents_acceptes` (`parcelSummary` `''`, dates nulles), `dates_lues_en_utc` (`"2026-11-28T16:40:00"` → `DateTime.utc(2026, 11, 28, 16, 40)`), `snoozedUntil_lu_si_present`, `champs_d_ecran_lus` (les 8, `weightKg` entier ou décimal, `arrivalDate` `"2026-12-03"` lue comme jour sans décalage de fuseau), `champs_d_ecran_absents_acceptes` (chacun des 8 absent donne `null`, rien ne plante), `actions_rendent_leur_valeur_du_fil`.
- [ ] **Step 2 : tests du dépôt** avec `RecordingApi` (`test/helpers/recording_dio.dart`) et, pour reproduire la conversion de l'app, `api.dio.interceptors.add(InterceptorsWrapper(onError: (e, h) => h.next(e.copyWith(error: mapHttpError(e)))))` : `liste_lue_et_elements_illisibles_ignores`, `404_feature_disabled_rend_indisponible` (corps `{"code":"feature-disabled"}`), `404_sans_corps_rend_indisponible`, `500_est_relancee`, `declare_envoie_action_et_photo` (chemin et corps exacts), `respond_sans_photo_n_envoie_pas_photoKey`, `confirm_all_envoie_la_liste_dans_l_ordre`, `attach_photo_poste_la_cle`.
- [ ] **Step 3 : lancer** `flutter test test/features/handover_confirmation/data/` → ÉCHEC (fichiers absents).
- [ ] **Step 4 : implémenter** les modèles, le dépôt et l'enregistrement DI.
- [ ] **Step 5 : relancer** → PASSE.
- [ ] **Step 6 : commit** `feat(confirmations): modèles et dépôt des déclarations de remise et de livraison`.

### Task 2: écran à montrer

**Files:**
- Create: `lib/features/handover_confirmation/bloc/pending_screen.dart`
- Test: `test/features/handover_confirmation/bloc/pending_screen_test.dart`

**Interfaces:**
- Consumes: `PendingConfirmation` (Task 1).
- Produces:
  - `sealed class PendingScreen extends Equatable` ; `final class SinglePendingScreen(PendingConfirmation item)` ; `final class HandoverGroupScreen(String announcementId, List<PendingConfirmation> items)` ; getter `List<String> get bidIds`, `PendingConfirmationKind get kind`.
  - `const Set<PendingConfirmationKind> kSupportedPendingKinds = {}` (le Lot 2 ajoute les deux `kind` de la remise, le Lot 3 ceux de la livraison, le Lot 4 les deux derniers).
  -   - `PendingScreen? resolvePendingScreen(List<PendingConfirmation> items, {required Set<PendingConfirmationKind> supported, required DateTime now})` : retire les `kind` non pris en charge, puis les questions (`isQuestion`) dont `snoozedUntil` est après `now` (la ligne reste dans `items`, seule la garde la masque ; aucun report local) ; la tête est le premier restant (ordre du back, `declaredAt` croissant) ; si la tête est `confirmHandover`, l'écran groupe **tous** les `confirmHandover` restants du même `announcementId`, dans l'ordre reçu.

- [ ] **Step 1 : tests** : `liste_vide_rend_null`, `kind_non_pris_en_charge_ignore`, `tete_simple_rend_single`, `remises_du_meme_trajet_groupees_dans_l_ordre`, `remise_d_un_autre_trajet_non_groupee`, `question_reportee_non_bloquante` (`snoozedUntil` futur), `question_dont_le_report_est_passe_revient`, `report_ne_masque_pas_une_confirmation` (un `confirmDelivery` avec un report reste affiché).
- [ ] **Step 2 : lancer** `flutter test test/features/handover_confirmation/bloc/pending_screen_test.dart` → ÉCHEC.
- [ ] **Step 3 : implémenter.**
- [ ] **Step 4 : relancer** → PASSE.
- [ ] **Step 5 : commit** `feat(confirmations): choix de l'écran à confirmer`.

### Task 3: bloc des confirmations (chargement)

**Files:**
- Create: `lib/features/handover_confirmation/bloc/pending_confirmation_event.dart`, `pending_confirmation_state.dart`, `pending_confirmation_bloc.dart`
- Modify: `lib/core/services/analytics_events.dart`, `lib/core/di/injection.dart`
- Test: `test/features/handover_confirmation/bloc/pending_confirmation_bloc_test.dart`

**Interfaces:**
- Consumes: Task 1, Task 2, `DonyMediaService`, `AnalyticsService`, `NotificationService.foregroundPushStream`.
- Produces:
  - `const kHandoverConfirmationsLive = bool.fromEnvironment('HANDOVER_CONFIRMATIONS_LIVE', defaultValue: false);`
  - Étapes : `sealed class PendingStep extends Equatable` ; `PendingOverview()`, `PendingConfirmOne(String declarationId)`, `PendingDenyOne(String declarationId)`, `PendingCertifyAll()`, `PendingPhotos(List<PhotoTarget> targets)` (getter `busy`). `enum PhotoSlotStatus { empty, uploading, done, failed }` ; `class PhotoTarget extends Equatable { declarationId, bidId, counterpartName, parcelSummary, status, localPath }`.
  - `enum PendingAvailability { unknown, available, unavailable }` ; `enum PendingRefreshTrigger { launch, resume, push, action }` ; `enum PendingAnswer { handedOver, notYet, received, notReceived, certifyAll, acknowledge, withdraw, contest, delivered }` (getter `analytics`) ; `enum PendingExit { conversation, messages, support }`.
  - `class PendingConfirmationState extends Equatable` : `availability`, `items`, `screen` (`PendingScreen?`), `step` (défaut `PendingOverview`), `submitting`, `error` (`AppException?`), `listChanged`, `deliveryPhotoPath` ; `bool get blocking => screen != null || step is PendingPhotos`.
  - Événements (sealed `PendingConfirmationEvent`) : `PendingConfirmationsSessionStarted()`, `PendingConfirmationsResetRequested()`, `PendingConfirmationsRefreshRequested(PendingRefreshTrigger trigger)`, `PendingStepRequested(PendingStep step)`, `PendingAnswerSubmitted(PendingAnswer answer, {String? declarationId})`, `PendingPhotoRequested({String? declarationId})`, `PendingDeliveryPhotoRemoved()`, `PendingPhotosFinished()`, `PendingExitTapped(PendingExit exit)`.
  - `PendingConfirmationBloc(HandoverDeclarationRepository repository, DonyMediaService media, AnalyticsService analytics, {required Stream<Map<String, dynamic>> foregroundPushes, bool live = kHandoverConfirmationsLive, Set<PendingConfirmationKind> supported = kSupportedPendingKinds, DateTime Function() now = DateTime.now})`.
  - DI : `registerLazySingleton<PendingConfirmationBloc>` avec `foregroundPushes: getIt<NotificationService>().foregroundPushStream`.
  - `AnalyticsEvents` : `pendingConfirmationShown = 'pending_confirmation_shown'` ({kind, count}), `pendingConfirmationAnswered = 'pending_confirmation_answered'` ({kind, answer, count}), `pendingConfirmationFailed = 'pending_confirmation_failed'` ({kind, answer, error_code}), `pendingConfirmationExitTapped = 'pending_confirmation_exit_tapped'` ({kind, exit}), `declarationPhotoAdded = 'declaration_photo_added'` ({stage, surface}), `declarationPhotoFailed = 'declaration_photo_failed'` ({stage, error_code}), `parcelDeclarationSubmitted = 'parcel_declaration_submitted'` ({action, surface, with_photo}), `parcelDeclarationFailed = 'parcel_declaration_failed'` ({action, surface, error_code}).

Règles du chargement (la Task 3 n'implémente que celles-ci ; les réponses viennent aux Tasks 6 à 15) :
- Rien n'est lu tant que `live` est faux ou avant `SessionStarted` ; `ResetRequested` remet l'état initial.
- Une seule lecture à la fois (`Future<void>? _inFlight`, comme `MaintenanceCubit.check`).
- `PendingFetchLoaded` → `available`, `items`, `screen` recalculé ; une étape `PendingConfirmOne`/`PendingDenyOne`/`PendingCertifyAll` dont un identifiant a quitté la liste revient à `PendingOverview` avec `listChanged: true` ; `PendingPhotos` n'est jamais touchée.
- `PendingFetchUnavailable` → `unavailable`, liste vide, `screen` nul.
- Toute autre erreur → état inchangé (`AppLog.warn`).
- Push au premier plan : relecture si `type == 'HANDOVER_CONFIRMATION_PENDING'` ou si son `bidId` est celui d'un élément de la liste ; la relecture rend le nouveau `snoozedUntil` (ou son absence après la relance du back) ; abonnement annulé dans `close()`.
- `error` et `listChanged` sont remis à zéro à chaque `PendingStepRequested` et `PendingAnswerSubmitted`.
- À chaque nouvel `screen` (clé = `kind` + identifiants) : `pending_confirmation_shown` et `logScreen('confirmations/<écran>')` (`ask-handover`, `confirm-handover`, `handover-denied`, `ask-delivery`, `confirm-delivery`, `delivery-denied` ; étapes : `confirm-handover/one`, `/deny`, `/certify-all`, `photos`).
- `PendingExitTapped` → `pending_confirmation_exit_tapped` seulement.

- [ ] **Step 1 : tests** (`blocTest`, dépôt en `mocktail`, flux de push par `StreamController`, `now` fixe) : `interrupteur_eteint_aucune_lecture`, `avant_la_session_aucune_lecture`, `session_lit_la_liste_et_calcule_l_ecran`, `introuvable_rend_indisponible`, `erreur_passagere_garde_la_liste`, `deux_reprises_une_seule_lecture`, `push_du_type_relit`, `push_du_type_relit_le_nouveau_snoozedUntil`, `push_d_un_colis_de_la_liste_relit`, `push_sans_rapport_ignore`, `reset_vide_tout`, `etape_dont_l_element_disparait_revient_a_la_liste` (`listChanged` vrai), `etape_photos_survit_a_une_liste_vide` (`blocking` vrai), `aucune_lecture_de_colis` (le dépôt n'est appelé que pour la liste), `ecran_affiche_mesure_une_fois` (`pending_confirmation_shown` `{kind: confirm_handover, count: 2}`, aucune autre propriété).
- [ ] **Step 2 : lancer** `flutter test test/features/handover_confirmation/bloc/` → ÉCHEC.
- [ ] **Step 3 : implémenter** états, événements, bloc, noms d'événements, DI. Les gestionnaires de `PendingAnswerSubmitted`, `PendingPhotoRequested`, `PendingDeliveryPhotoRemoved` et `PendingPhotosFinished` sont déclarés et ne font rien tant qu'aucun écran ne les utilise (chaque lot ajoute ses lignes de la table des réponses).
- [ ] **Step 4 : relancer** → PASSE.
- [ ] **Step 5 : commit** `feat(confirmations): bloc des confirmations en attente`.

### Task 4: la fenêtre bloquante

**Files:**
- Create: `lib/features/handover_confirmation/presentation/pending_confirmation_gate.dart`, `pending_confirmation_host.dart`, `declaration_labels.dart`, `widgets/confirmation_frame.dart`, `widgets/confirmation_exits.dart`, `widgets/parcel_line.dart`, `widgets/counterpart_line.dart`
- Modify: `lib/l10n/app_fr.arb`, `lib/l10n/app_en.arb`
- Test: `test/features/handover_confirmation/presentation/pending_confirmation_gate_test.dart`, `confirmation_frame_test.dart`, `declaration_labels_test.dart`, `test/features/handover_confirmation/helpers/gate_harness.dart`

**Interfaces:**
- Consumes: Task 3, `isDeepLinkGateLocation` et `topRouteLocation` (`app/deep_link_gate.dart`), `ConversationOpenBloc` (`ConversationOpenRequested(bidId)` → `GET /conversations/bid/{bidId}`), `buttonFirstName`, `DonyReplayMask`, `DonyStatusBanner`, `ErrorCatalog.lookup`, `DonyAvatar`.
- Produces:
  - `class GateRouting { topLocation: String Function(), changes: Listenable, push: void Function(String, {Object? extra}), go: void Function(String) }` + `factory GateRouting.forRouter(GoRouter router)` (`topRouteLocation`, `routerDelegate`, `router.push`, `router.go`).
  - `bool isPendingGateExitLocation(String location)` : `/messages` et dessous, `/conversations/`, `/chat/`, `/support` et dessous, `/calls/`.
  - `bool shouldShowPendingGate(PendingConfirmationState state, String topLocation)` = `state.blocking && !isDeepLinkGateLocation(topLocation) && !isPendingGateExitLocation(topLocation)`.
  - `PendingConfirmationGate({required PendingConfirmationBloc bloc, required GateRouting routing, required Widget child, Widget Function(BuildContext, GateRouting)? host})` : `ListenableBuilder(routing.changes)` + `BlocConsumer` (à l'apparition : `FocusManager.instance.primaryFocus?.unfocus()`) ; `Stack` : l'app dessous en `TickerMode`/`ExcludeSemantics`/`IgnorePointer` quand la fenêtre est visible (même montage que `MaintenanceGate`), puis `AnimatedSwitcher` (250 ms `easeOutCubic`, sortie 180 ms `easeInCubic`) sur `DonyReplayMask(HeroControllerScope.none(Navigator(pages: [MaterialPage(key: ValueKey('pending-gate'), child: host)], onDidRemovePage: (_) {})))`, le tout sous `BlocProvider.value(bloc)`.
  - `class PendingExits { void writeTo(String bidId); void openMessages(); void openSupport(); }` fourni par `RepositoryProvider` dans `PendingConfirmationHost(routing)` ; `writeTo` ajoute `ConversationOpenRequested(bidId)` à un `ConversationOpenBloc` fourni par l'hôte (succès → `routing.push('/conversations/${c.id}', extra: c)`, échec → `routing.go('/messages')`) ; `openMessages` → `routing.go('/messages')` ; `openSupport` → `routing.push('/support')` ; chacune émet `PendingExitTapped`.
  - `Widget pendingScreenFor(PendingConfirmationState state)` dans l'hôte : `switch` exhaustif sur l'étape puis sur `screen.kind` ; au Lot 1, toutes les branches rendent `SizedBox.shrink()` (jamais atteintes : `kSupportedPendingKinds` est vide).
  - `enum ConfirmationFrameStyle { sheet, page }` ; `ConfirmationFrame({required style, required List<Widget> children, required Widget actions, String? badge, Widget? topAction, Widget? exits, AppException? error, bool listChanged = false})` : `sheet` = voile `cs.scrim` à 55 % sur l'app gelée et panneau du bas (rayon 24 en haut, hauteur ≤ 90 %) ; `page` = `Scaffold` plein écran fond `cs.surface`. Contenu qui défile, puis zone collante : bandeau (`DonyStatusBanner` erreur via `ErrorCatalog.lookup(error)`, ou info `pendingListUpdated`), `actions`, `exits`. `PopScope(canPop: false)`.
  - `ConfirmationExits({String? firstName, required VoidCallback onWrite, required VoidCallback onSupport, bool toMessages = false})` : deux liens centrés, icône + texte sur une ligne.
  - `ParcelLine({required String tripLabel, required String summary, String? trackingNumber})`, `CounterpartLine({required String name, required String initials, String? avatarUrl, String? subtitle})`.
  - `declaration_labels.dart` : `String formatDeclarationMoment(String localeName, DateTime utc)` = `DateFormat.MMMd(locale).add_Hm()` en heure locale ; `String formatDeclarationDay(String localeName, DateTime utc)` = `DateFormat.MMMd` ; `bool elidesFrenchDe(String name)` (initiale voyelle, même liste que `trip_local_time.dart`) ; `int autoConfirmHoursLeft(DateTime autoConfirmAt, DateTime now)` (heures entières, jamais négatif).
  - Helper de test `gate_harness.dart` : `MockPendingConfirmationBloc`, `fakePending({kind, ...})`, `pumpPendingScreen(tester, Widget, {bloc, locale = AppL10n.fr, size = const Size(360, 780)})`, `expectLabelsFit(tester)` (aucune exception ; pour chaque `DonyButton`, l'enfant du `FittedBox` n'est pas plus large que la boîte : pas de rétrécissement ; aucun `Text` de lien en `didExceedMaxLines`).

Textes (clé : FR / EN) : `pendingExitWrite` « Écrire à {name} » / « Message {name} » ; `pendingExitWriteFallback` « Écrire » / « Message » ; `pendingExitMessages` « Messages » / « Messages » ; `pendingExitSupport` « Support » / « Support » ; `pendingListUpdated` « La liste a changé entre-temps : vérifiez avant de répondre. » / « Something changed in the meantime: check before answering. ». Badge : `todoTileBadgeReplyNeeded` (existant).

- [ ] **Step 1 : tests de la fenêtre** (bloc factice, `GateRouting` factice avec `ValueNotifier<String>` pour l'emplacement, hôte de test qui affiche `Text('fenetre')`) : `rien_en_attente_app_utilisable`, `en_attente_seule_la_fenetre_repond` (un tap sur l'app dessous ne passe pas), `masquee_sur_les_portes_et_l_appel` (`/auth/local`, `/auth/method`, `/onboarding`, `/force-update`, `/calls/active`), `masquee_dans_la_conversation_puis_revient_au_retour` (emplacement `/conversations/x` → caché ; `/bids/x` → visible), `masquee_sur_messages_et_support`, `etape_photos_visible_avec_liste_vide`, `clavier_ferme_a_l_apparition`.
- [ ] **Step 2 : tests de l'hôte** : `ecrire_ouvre_la_conversation_du_colis` (push `/conversations/c1` avec l'`extra`), `conversation_introuvable_ouvre_messages`, `support_pousse_support`, `chaque_sortie_est_mesuree`.
- [ ] **Step 3 : tests du cadre et des libellés** : `sheet_et_page_gardent_les_boutons_hors_du_defilement`, `erreur_affiche_le_message_du_catalogue`, `liste_changee_affiche_le_bandeau`, `sorties_sur_une_ligne_fr_en_360` (prénom de 11 lettres en capitales), `date_locale_et_heure` (`DateTime.utc(2026, 11, 28, 16, 40)` en `fr` → contient « 28 nov. »), `elision_voyelles`, `heures_restantes_jamais_negatives`.
- [ ] **Step 4 : lancer** `flutter test test/features/handover_confirmation/presentation/` → ÉCHEC.
- [ ] **Step 5 : implémenter** (textes dans les deux ARB, `flutter gen-l10n`).
- [ ] **Step 6 : relancer** → PASSE.
- [ ] **Step 7 : commit** `feat(confirmations): fenêtre bloquante et ses sorties`.

### Task 5: câblage dans l'app, notification et erreurs

**Files:**
- Modify: `lib/app/app.dart`, `lib/features/notifications/notification_route_resolver.dart`, `lib/core/error/error_catalog.dart`, ARB FR/EN
- Test: `test/app/pending_confirmation_wiring_test.dart` (nouveau), `test/features/notifications/notification_route_resolver_test.dart`, `test/core/error/error_catalog_test.dart`, `test/app/open_deep_link_test.dart`

**Interfaces:**
- Consumes: Tasks 3 et 4, `SystemBackDispatcher.forRouter(appRouter, isLocked:)`, `AccountResetGuard.shouldResetAccountScopedBlocs`.
- Produces (dans `app.dart`) :
  - `BlocProvider<PendingConfirmationBloc>.value(value: getIt<PendingConfirmationBloc>())` dans le `MultiBlocProvider` (la fiche colis le lit, Tasks 9 et 13).
  - Dans le `builder` : `Expanded(child: PendingConfirmationGate(bloc: getIt(), routing: GateRouting.forRouter(appRouter), child: Stack([... LanguageSyncGate ..., const AssistantBubbleOverlay()])))` : sous `MaintenanceGate` et le `RepaintBoundary`, sous les bandeaux réseau et appel en cours, au-dessus de la bulle de l'assistant.
  - `AppLifecycleListener.onResume` : `getIt<PendingConfirmationBloc>().add(const PendingConfirmationsRefreshRequested(PendingRefreshTrigger.resume))`, **à chaque reprise, sans plancher** (`isResumeRefreshDue` ne s'applique pas : chaque lecture compte pour la validation à 48 h).
  - Écouteur `AuthBloc` : `AuthAuthenticated` → `PendingConfirmationsSessionStarted()` ; `AccountResetGuard.shouldResetAccountScopedBlocs(state)` → `PendingConfirmationsResetRequested()`.
  - `_backButtonDispatcher` : `isLocked: () => getIt<MaintenanceCubit>().state.active || shouldShowPendingGate(getIt<PendingConfirmationBloc>().state, topRouteLocation(appRouter))`.
  - `resolveNotificationRoute` : `'HANDOVER_CONFIRMATION_PENDING' when _isUuid(bidId) => '/bids/$bidId'` (même cible que `NotificationDeeplink` du back ; le lien « Ouvrir Yadony » des e-mails suit par `resolveOpenDeepLink`).
  - `ErrorCatalog` : entrées `declaration-not-open`, `declaration-list-stale`, `declaration-not-found`, `absence-report-open`, `delivery-dispute-open`, `bid-not-deliverable`, `parcel-already-delivered`, `invalid-declaration-action` (titres et messages repris des `problem.*` FR/EN du back #809, sans tiret cadratin).

- [ ] **Step 1 : tests** : `resolveur_type_confirmation_ouvre_le_colis`, `resolveur_type_confirmation_sans_uuid_rend_null`, `lien_email_confirmation_ouvre_le_colis`, une ligne par code ajouté dans `error_catalog_test.dart` (`declaration_not_open_a_son_message` …), `retour_android_bloque_quand_la_fenetre_est_visible` et `retour_android_libre_dans_la_conversation` (dispatcher construit avec un `isLocked` qui appelle `shouldShowPendingGate`).
- [ ] **Step 2 : lancer** les fichiers de test ci-dessus → ÉCHEC.
- [ ] **Step 3 : implémenter.**
- [ ] **Step 4 : relancer** → PASSE.
- [ ] **Step 5 : vérification du lot** : `flutter analyze` (projet entier), `dart format --set-exit-if-changed lib/ test/ tool/`, `dart run tool/check_hardcoded_strings.dart`, `flutter test test/features/handover_confirmation test/app test/features/notifications test/core/error` → tout passe.
- [ ] **Step 6 : commit** `feat(confirmations): fenêtre branchée sur l'app, la reprise et les notifications`, push, PR « Confirmations de remise et de livraison, lot 1 : garde et liste » (cite #809, interrupteur éteint, fusion = build staging TestFlight + Play interne).

---

## Lot 2 : remise (branche `feature/confirmations-lot2-remise`)

### Task 6: écran 1, « Avez-vous remis votre colis ? »

**Files:**
- Create: `lib/features/handover_confirmation/presentation/screens/ask_handover_screen.dart`
- Modify: `bloc/pending_confirmation_bloc.dart` (réponses `handedOver`, `notYet`), `bloc/pending_screen.dart` (`kSupportedPendingKinds` += `askSenderHandover`), `pending_confirmation_host.dart`, ARB
- Test: `test/features/handover_confirmation/presentation/screens/ask_handover_screen_test.dart`, `bloc/pending_confirmation_bloc_test.dart`

**Interfaces:**
- Consumes: table des réponses (lignes `handedOver`, `notYet`), `item.handoverDeadline`.
- Produces: `AskHandoverScreen({required PendingConfirmation item, required bool submitting, AppException? error, required bool listChanged})`, style `sheet`.

Textes : `pendingAskHandoverTitle(name)` « Avez-vous remis votre colis à {name} ? » / « Did you hand your parcel to {name}? » ; `pendingAskHandoverDeadline(when)` « Date limite de dépôt : {when}. » / « Drop-off deadline: {when}. » (masqué sans date) ; `pendingAskHandoverBody(name)` « {name} n'a pas encore enregistré la remise dans l'app. » / « {name} hasn't recorded the handover in the app yet. » ; `pendingAskHandoverYes` « Oui, je l'ai donné » / « Yes, I handed it over » ; `pendingAskHandoverNotYet` « Non, pas encore » / « No, not yet ».

- [ ] **Step 1 : tests du bloc** : `oui_declare_la_remise_puis_relit` (`declare(b1, DeclareAction.handedOver)`, `pending_confirmation_answered` `{kind: ask_sender_handover, answer: handed_over, count: 1}`), `pas_encore_ferme_puis_revient_apres_snoozedUntil` (liste relue avec `snoozedUntil` futur : `screen` nul ; `now` après `snoozedUntil` : l'écran revient ; la ligne reste dans `items`), `back_ancien_sans_snoozedUntil_revient_a_la_reprise`, `double_appui_un_seul_appel` (second événement ignoré pendant `submitting`), `echec_reseau_garde_l_ecran_et_mesure` (`pending_confirmation_failed`, `error_code: OFFLINE`).
- [ ] **Step 2 : tests de l'écran** : textes de la maquette avec date limite, sans date limite, boutons empilés, bouton désactivé et chargeur pendant l'envoi, sorties « Écrire à Moussa » et « Support », `expectLabelsFit` en FR et en EN.
- [ ] **Step 3 : lancer** → ÉCHEC.
- [ ] **Step 4 : implémenter.**
- [ ] **Step 5 : relancer** → PASSE.
- [ ] **Step 6 : commit** `feat(confirmations): écran 1, l'expéditeur dit s'il a remis son colis`.

### Task 7: écrans 2, 3 et 3b (voyageur : liste, « Reçu », « Pas reçu »)

**Files:**
- Create: `presentation/screens/confirm_handover_list_screen.dart`, `confirm_handover_one_screen.dart`, `deny_handover_screen.dart`
- Modify: bloc (`PendingStepRequested`, réponses `received` sur `PendingConfirmOne` et `notReceived` sur `PendingDenyOne`, erreurs périmées), `kSupportedPendingKinds` += `confirmHandover`, hôte, ARB
- Test: un fichier par écran + bloc

**Interfaces:**
- Consumes: `HandoverGroupScreen` (Task 2), `kStaleDeclarationCodes`.
- Produces:
  - `const Set<String> kStaleDeclarationCodes` (valeurs de la table des réponses), dans `pending_confirmation_bloc.dart`.
  - `ConfirmHandoverListScreen({required HandoverGroupScreen screen, ...})` (style `page`) : une ligne par colis (`CounterpartLine` + « {résumé} · donné le {jour} ») avec deux `DonyButton(fullWidth: false)` côte à côte « Pas reçu » (secondaire) → `PendingStepRequested(PendingDenyOne(id))`, « Reçu » (principal) → `PendingStepRequested(PendingConfirmOne(id))` ; zone collante : « J'ai tout reçu » (seulement si 2 colis ou plus) → `PendingStepRequested(PendingCertifyAll())`, note de bas, sorties « Messages » + « Support ».
  - `ConfirmHandoverOneScreen({required PendingConfirmation item, ...})` (page) : « Oui, je l'ai reçu » → `PendingAnswerSubmitted(received, declarationId)` ; « Retour » → `PendingStepRequested(PendingOverview())`.
  - `DenyHandoverScreen({required PendingConfirmation item, ...})` (page) : expéditeur (`DonyAvatar` avec `item.counterpartAvatarUrl`, sinon `counterpartInitials`), détail Contenu (`item.contentCategory`), Poids (`item.weightKg`), chaque ligne masquée si le champ est absent, Trajet, Remise déclarée, N° du colis ; « Oui, je ne l'ai pas reçu » (principal, variante `destructive`) → `PendingAnswerSubmitted(notReceived, id)` ; « Retour ».

Textes : `pendingConfirmHandoverBadge(count)` « {count, plural, =1{1 réponse attendue} other{{count} réponses attendues}} » / « {count, plural, =1{1 reply needed} other{{count} replies needed}} » ; `pendingConfirmHandoverTitle(count)` « {count, plural, =1{Avez-vous reçu ce colis ?} other{Avez-vous reçu ces colis ?}} » / « {count, plural, =1{Did you receive this parcel?} other{Did you receive these parcels?}} » ; `pendingConfirmHandoverBody(count, trip)` « {count, plural, =1{Cet expéditeur dit vous avoir remis son colis pour {trip}.} other{Ces expéditeurs disent vous avoir remis leur colis pour {trip}.}} Répondez pour continuer à utiliser Yadony. » / « {count, plural, =1{This sender says they handed you their parcel for {trip}.} other{These senders say they handed you their parcels for {trip}.}} Reply to keep using Yadony. » ; `pendingParcelDeclaredOn(summary, day)` « {summary} · donné le {day} » / « {summary} · handed over on {day} » ; `pendingNotReceived` « Pas reçu » / « Not received » ; `pendingReceived` « Reçu » / « Received » ; `pendingReceivedAll` « J'ai tout reçu » / « I received them all » ; `pendingConfirmHandoverFootnote` « Une erreur ? Vous pourrez corriger votre réponse depuis la page du colis. » / « Made a mistake? You can correct your answer from the parcel page. » ; `pendingConfirmOneTitle(name)` « Avez-vous bien reçu le colis de {name} ? » et `pendingConfirmOneTitleElided(name)` « Avez-vous bien reçu le colis d'{name} ? » / EN les deux « Did you receive {name}'s parcel? » ; `pendingConfirmOnePhotoNote` « Une photo du colis vous sera proposée. Elle est facultative, mais vous protège en cas de désaccord. » / « We'll suggest a photo of the parcel. It's optional, but protects you in case of disagreement. » ; `pendingConfirmOneResponsibility` « Le colis sera sous votre responsabilité jusqu'à la livraison. » / « The parcel will be your responsibility until delivery. » ; `pendingConfirmOneYes` « Oui, je l'ai reçu » / « Yes, I received it » ; `pendingDenyTitle` « Êtes-vous sûr de ne pas avoir reçu ce colis ? » / « Are you sure you didn't receive this parcel? » ; `pendingDenyBody` « Vérifiez bien avant de confirmer : votre réponse ouvre un litige. » / « Check carefully before confirming: your answer opens a dispute. » ; `pendingDenySenderRole` « Expéditeur » / « Sender » ; `pendingDenyContent` « Contenu » / « Contents » ; `pendingDenyWeight` « Poids » / « Weight » ; `pendingDenyTrip` « Trajet » / « Trip » ; `pendingDenyDeclaredAt` « Remise déclarée » / « Handover declared » ; `pendingDenyTrackingNumber` « N° du colis » / « Parcel no. » ; `pendingDenyNotice(name)` « Nous prévenons {name}, et l'équipe Yadony examinera le litige avec vous deux. » / « We'll let {name} know, and the Yadony team will review the dispute with you both. » ; `pendingDenyYes` « Oui, je ne l'ai pas reçu » / « Yes, I didn't receive it » ; « Retour » = `commonBack`.

- [ ] **Step 1 : tests du bloc** : `recu_confirme_puis_passe_aux_photos` (`respond(d1, confirm)` ; étape `PendingPhotos([cible d1])`), `pas_recu_dement_puis_relit` (`respond(d1, deny)`, étape `PendingOverview`), `reponse_perimee_relit_la_liste` (409 `declaration-not-open` → `listChanged`, relecture, pas d'`error`), `absence_report_open_affiche_l_erreur_et_relit`, `retour_revient_a_la_liste`.
- [ ] **Step 2 : tests des écrans** : liste à 3 colis (maquette 2, ordre conservé, « J'ai tout reçu » présent), liste à 1 colis (« J'ai tout reçu » absent, titre au singulier), « Pas reçu »/« Reçu » ajoutent la bonne étape, écran 3 avec élision (« colis d'Awa ») et sans (« colis de Moussa »), écran 3b avec tous les champs et sans `weightKg`/`contentCategory`/avatar (lignes masquées, initiales), `expectLabelsFit` FR et EN pour les trois écrans (lignes « Not received »/« Received » comprises).
- [ ] **Step 3 : lancer** → ÉCHEC.
- [ ] **Step 4 : implémenter.**
- [ ] **Step 5 : relancer** → PASSE.
- [ ] **Step 6 : commit** `feat(confirmations): le voyageur confirme ou dément chaque remise`.

### Task 8: écrans 2a, 2b et 4 (« J'ai tout reçu » et photos facultatives)

**Files:**
- Create: `presentation/screens/certify_all_screen.dart`, `handover_photos_screen.dart`, `presentation/widgets/photo_slot.dart`
- Modify: bloc (réponse `certifyAll`, `PendingPhotoRequested`, `PendingPhotosFinished`), hôte, ARB
- Test: écrans + bloc

**Interfaces:**
- Consumes: `DonyMediaService.pick(source: ImageSource.camera) → Future<XFile?>`, `repository.uploadPhoto`, `repository.attachPhoto`, `item.weightKg` de chaque élément affiché.
- Produces:
  - Bloc : `certifyAll` envoie `confirmAll(announcementId, identifiants de l'écran affiché, dans l'ordre)` ; succès → `PendingPhotos` (une cible par colis). `PendingPhotoRequested(declarationId)` sur une cible : prise de vue, statut `uploading`, `uploadPhoto(bidId, path)` puis `attachPhoto(declarationId, key)` → `done` (`declaration_photo_added` `{stage: handover, surface: single|all}`) ou `failed` (`declaration_photo_failed`) ; prise annulée → statut inchangé. `PendingPhotosFinished` (Terminer, Passer, Passer sans photo) → `PendingOverview` + relecture ; ignoré tant qu'une cible est `uploading`.
  - `CertifyAllScreen({required HandoverGroupScreen screen, ...})` (page) : liste, ligne « Total » = « {n} colis · {poids} » (somme des `item.weightKg` ; si un poids manque, « {n} colis » seul) ; « Oui, je certifie » → `PendingAnswerSubmitted(certifyAll)` ; « Retour ».
  - `HandoverPhotosScreen({required PendingPhotos step})` (page) : une cible → écran 4 (cadre visuel, « Prendre la photo », miniature et « Photo prise » une fois envoyée) ; plusieurs → écran 2b (une `PhotoSlot` par colis). `topAction` « Passer » ; zone collante « Terminer » + (2b) « Passer sans photo ».
  - `PhotoSlot({required PhotoTarget target, required VoidCallback onTap})` : vide / envoi (indicateur) / miniature / échec avec « Réessayer ».

Textes : `pendingCertifyTitle(count)` « {count, plural, =1{Vous certifiez avoir reçu ce colis ?} other{Vous certifiez avoir reçu ces {count} colis ?}} » / « {count, plural, =1{Do you confirm you received this parcel?} other{Do you confirm you received these {count} parcels?}} » ; `pendingCertifyBody` « Vérifiez chaque colis. Une fois certifiés, ils sont sous votre responsabilité jusqu'à la livraison. » / « Check each parcel. Once confirmed, they are your responsibility until delivery. » ; `pendingCertifyTotal` « Total » / « Total » ; `pendingCertifyCount(count)` « {count} colis » / « {count, plural, =1{1 parcel} other{{count} parcels}} » ; `pendingCertifyMissing` « Il en manque un ? Revenez en arrière et répondez colis par colis. » / « One is missing? Go back and answer parcel by parcel. » ; `pendingCertifyYes` « Oui, je certifie » / « Yes, I confirm » ; `pendingPhotoOptional` « Facultatif » / « Optional » ; `pendingPhotoSkip` « Passer » / « Skip » ; `pendingPhotoTitle(name)` « Photographiez le colis de {name} » et `…Elided` « Photographiez le colis d'{name} » / « Take a photo of {name}'s parcel » ; `pendingPhotoHelp` « Cadrez le colis en entier, étiquette visible si possible. » / « Fit the whole parcel in the frame, with the label visible if possible. » ; `pendingPhotoTake` « Prendre la photo » / « Take the photo » ; `pendingPhotoTaken` « Photo prise » / « Photo taken » ; `pendingPhotoDone` « Terminer » / « Done » ; `pendingPhotosBadge(count)` « {count, plural, =1{1 colis confirmé} other{{count} colis confirmés}} » / « {count, plural, =1{1 parcel confirmed} other{{count} parcels confirmed}} » ; `pendingPhotosTitle` « Voulez-vous prendre les colis en photo ? » / « Would you like to photograph the parcels? » ; `pendingPhotosBody` « Facultatif. Une photo vous protège en cas de désaccord à la livraison. » / « Optional. A photo protects you in case of disagreement at delivery. » ; `pendingPhotoSlot` « Photo » / « Photo » ; `pendingPhotosSkipAll` « Passer sans photo » / « Skip photos » ; `pendingPhotoFailed` « Photo non envoyée » / « Photo not sent ».

- [ ] **Step 1 : tests du bloc** : `tout_recu_envoie_la_liste_affichee_dans_l_ordre`, `confirm_all_liste_perimee_revient_a_la_liste` (422 `declaration-list-stale`), `photo_envoyee_puis_rattachee` (ordre `uploadPhoto` puis `attachPhoto`), `photo_en_echec_n_empeche_pas_de_terminer`, `prise_annulee_ne_change_rien`, `terminer_ignore_pendant_un_envoi`, `relecture_pendant_photos_garde_la_fenetre` (liste vide relue : `blocking` reste vrai jusqu'à `PendingPhotosFinished`), `terminer_relit_et_ferme`.
- [ ] **Step 2 : tests des écrans** : total « 3 colis · 9 kg » (FR) et « 3 parcels · 9 kg » (EN), total sans poids, écran 4 (titre élidé, « Passer »), écran 2b (trois emplacements, états vide/envoi/fait/échec), `expectLabelsFit` FR et EN.
- [ ] **Step 3 : lancer** → ÉCHEC.
- [ ] **Step 4 : implémenter.**
- [ ] **Step 5 : relancer** → PASSE.
- [ ] **Step 6 : commit** `feat(confirmations): « J'ai tout reçu » et photos facultatives de la remise`.

### Task 9: « J'ai donné mon colis » sur la fiche du colis

**Files:**
- Create: `lib/features/handover_confirmation/bloc/parcel_declaration_cubit.dart`, `parcel_declaration_state.dart`, `presentation/parcel/declaration_card.dart`
- Modify: `lib/features/matching/presentation/widgets/bid_detail/sender_detail_body.dart` (section `('declaration', …)` après `next-action`, avant `todo`), `injection.dart` (factory), ARB
- Test: `test/features/handover_confirmation/bloc/parcel_declaration_cubit_test.dart`, `presentation/parcel/declaration_card_test.dart`

**Interfaces:**
- Consumes: `HandoverDeclarationRepository`, `DonyMediaService`, `PendingConfirmationBloc` (relecture), `BidModel` (`status`, `cancellationNoShowStatus`, `deliveryNoShowStatus`, `hasDeparted`, `travelerName`), `BidBloc` (`BidDetailRequested`), `DonyDialog.show`, `DonySnackbar`.
- Produces:
  - `enum ParcelDeclarationOffer { handedOver, received, delivered }` et `ParcelDeclarationOffer? parcelDeclarationOfferFor(BidModel bid, {required bool isSender, required bool available})` : rien si `!available` ; expéditeur + `ACCEPTED` + `cancellationNoShowStatus == null` → `handedOver` (les deux autres valeurs viennent à la Task 13).
  - `enum ParcelDeclarationStatus { idle, submitting, success, failure }` ; `class ParcelDeclarationState extends Equatable { status, lastAction (DeclareAction?), photoPath, error }`.
  - `ParcelDeclarationCubit(HandoverDeclarationRepository repository, DonyMediaService media, PendingConfirmationBloc pending, AnalyticsService analytics)` : `Future<void> declareHandedOver(String bidId, {required String surface})` (`surface` : `parcel` ou `chat`) ; succès → `PendingConfirmationsRefreshRequested(PendingRefreshTrigger.action)`, `parcel_declaration_submitted` `{action: handed_over, surface, with_photo: false}` ; échec → `parcel_declaration_failed`. Ignoré pendant `submitting`.
  - `DeclarationCard({required BidModel bid, required bool isSender})` : `BlocProvider(create: getIt<ParcelDeclarationCubit>)` interne ; lit `context.watch<PendingConfirmationBloc>().state.availability == available` ; rien quand `parcelDeclarationOfferFor` rend `null` ; carte titre + texte + `DonyButton` ; dialogue de confirmation avant l'envoi ; succès → `BidDetailRequested(bid.id)` + `DonySnackbar` ; échec → `ErrorPresenter.show`.

Textes : `parcelDeclarationHandoverTitle` « Colis remis au voyageur ? » / « Parcel handed over? » ; `parcelDeclarationHandoverBody(name)` « Si {name} a votre colis sans avoir scanné le QR, dites-le ici : {name} confirmera la réception. » / « If {name} has your parcel but didn't scan the QR code, say so here: {name} will confirm receipt. » ; `parcelDeclarationHandoverButton` « J'ai donné mon colis » / « I handed it over » ; `parcelDeclarationHandoverConfirmTitle(name)` « Vous avez remis votre colis à {name} ? » / « Did you hand your parcel to {name}? » (confirmation : `pendingAskHandoverYes`, annulation : `commonCancel`) ; `parcelDeclarationSent(name)` « C'est noté : {name} doit confirmer la réception. » / « Noted: {name} needs to confirm receipt. ».

- [ ] **Step 1 : tests** : `offre_masquee_si_indisponible`, `offre_remise_expediteur_accepte`, `offre_masquee_si_signalement_d_absence`, `offre_masquee_cote_voyageur`, `declarer_envoie_handed_over_et_relit` (cubit), `double_appui_un_seul_appel`, `echec_mesure_le_code`, carte : `dialogue_annule_rien_n_est_envoye`, `succes_recharge_la_fiche_et_affiche_le_snackbar` (`DonySnackbar.clearDedup()` en `setUp`), `expectLabelsFit` FR et EN.
- [ ] **Step 2 : lancer** → ÉCHEC.
- [ ] **Step 3 : implémenter** et insérer la carte dans `SenderDetailBody`.
- [ ] **Step 4 : relancer** + `flutter test test/features/matching/presentation/widgets/bid_detail/` → PASSE (aucune régression de la fiche).
- [ ] **Step 5 : commit** `feat(confirmations): l'expéditeur déclare la remise depuis la fiche du colis`.

### Task 10: « J'ai donné mon colis » dans la conversation

**Files:**
- Create: `presentation/parcel/chat_handover_link.dart`
- Modify: `lib/features/messaging/data/models/conversation_model.dart` (`ParticipantModel.isTravelerRole`), `lib/features/messaging/presentation/chat_screen.dart` (sous `_BidStatusBanner`, l. ~1211)
- Test: `test/features/handover_confirmation/presentation/parcel/chat_handover_link_test.dart`, test du modèle de conversation

**Interfaces:**
- Consumes: `ParcelDeclarationCubit.declareHandedOver(bidId, surface: 'chat')` (Task 9), `ConversationModel` (`kind`, `parcelStatus`, `bidId`, `otherParticipant`).
- Produces:
  - `bool get isTravelerRole` sur `ParticipantModel` (rôle `voyageur` ou `traveler`, insensible à la casse, comme `isRecipientRole`).
  - `ChatHandoverLink({required ConversationModel conversation})` : visible si service `available`, `kind == kindSenderTraveler`, `parcelStatus == 'ACCEPTED'`, `bidId` présent et `otherParticipant.isTravelerRole` ; bandeau d'une ligne « Colis remis à {name} ? » (ellipse) + lien « J'ai donné mon colis » (`maxLines: 1`, `softWrap: false`) ; même dialogue et même snackbar que la carte.

Texte : `chatHandoverPrompt(name)` « Colis remis à {name} ? » / « Handed your parcel to {name}? ».

- [ ] **Step 1 : tests** : `visible_pour_l_expediteur_d_un_colis_accepte`, `masque_pour_le_voyageur`, `masque_apres_la_remise`, `masque_si_indisponible`, `role_voyageur_reconnu_fr_en`, `lien_sur_une_ligne_360_en`.
- [ ] **Step 2 : lancer** → ÉCHEC.
- [ ] **Step 3 : implémenter.**
- [ ] **Step 4 : relancer** + `flutter test test/features/messaging/` → PASSE.
- [ ] **Step 5 : vérification du lot** (mêmes commandes que Task 5 Step 5, plus `test/features/messaging test/features/matching`).
- [ ] **Step 6 : commit** `feat(confirmations): déclarer la remise depuis la conversation`, push, PR « … lot 2 : remise » (cite #809 et la PR du lot 1).

---

## Lot 3 : livraison (branche `feature/confirmations-lot3-livraison`)

### Task 11: écran 6, « Avez-vous livré ? »

**Files:**
- Create: `presentation/screens/ask_delivery_screen.dart`
- Modify: bloc (réponse `delivered`, `notYet` sur `askTravelerDelivery`, `PendingPhotoRequested()` sans identifiant, `PendingDeliveryPhotoRemoved`), `kSupportedPendingKinds` += `askTravelerDelivery`, hôte, ARB
- Test: écran + bloc

**Interfaces:**
- Consumes: `ParcelPhotoPicker` (`matching/presentation/widgets/bid_detail/parcel_photo_picker.dart`, sans `DonyButton`), `item.arrivalCity`, `item.arrivalDate` (jour calendaire), `item.recipientName`, `item.deliveryPlace`.
- Produces: `AskDeliveryScreen({required PendingConfirmation item, String? photoPath, ...})` (sheet). Bloc : `PendingPhotoRequested()` pose `deliveryPhotoPath` ; `delivered` envoie d'abord la photo (`uploadPhoto`), puis `declare(bidId, delivered, photoKey)` ; un échec d'envoi de la photo ne déclare rien et pose `error = StorageException(…, code: 'delivery-photo-failed')` (entrée ajoutée à `ErrorCatalog`) ; l'écran montre alors sous la photo le lien « Envoyer sans photo », qui ajoute `PendingDeliveryPhotoRemoved` puis `PendingAnswerSubmitted(delivered)` ; `delivered` mesure `with_photo`.

Textes : `pendingAskDeliveryTitle(name)` « Avez-vous livré le colis de {name} ? » et `…Elided` « Avez-vous livré le colis d'{name} ? » / « Did you deliver {name}'s parcel? » ; `pendingAskDeliveryArrived(city, day)` « Votre trajet est arrivé à {city} le {day}. » / « Your trip arrived in {city} on {day}. » (masqué sans ville ni date) ; `pendingAskDeliveryNoCode` « Aucun code de retrait n'a été saisi pour ce colis. » / « No pickup code has been entered for this parcel. » ; `pendingDeliveryFor(name)` « Pour {name} » / « For {name} » ; `pendingDeliveryPhotoTitle` « Photo de la remise » / « Delivery photo » ; `pendingDeliveryPhotoHelp` « Facultative, utile en cas de litige » / « Optional, useful in case of a dispute » ; `pendingAskDeliveryYes` « Oui, je l'ai livré » / « Yes, I delivered it » ; `pendingAskDeliveryNotYet` « Pas encore » / « Not yet » ; erreur `delivery-photo-failed` : « La photo n'a pas pu être envoyée » / « The photo couldn't be sent », action `pendingSendWithoutPhoto` « Envoyer sans photo » / « Send without photo ».

- [ ] **Step 1 : tests du bloc** : `livre_sans_photo_declare_directement`, `livre_avec_photo_envoie_puis_declare` (clé transmise), `photo_en_echec_ne_declare_pas_et_propose_sans_photo`, `pas_encore_reporte_la_question` (même règle que Task 6), `trip_not_departed_affiche_l_erreur` (422 `trip-not-departed`, entrée existante du catalogue).
- [ ] **Step 2 : tests de l'écran** : textes maquette 6 (élision, destinataire, lieu = `item.deliveryPlace`), sans `recipientName`/`deliveryPlace`/`arrivalCity`/`arrivalDate` (lignes masquées, « Pour … » absent), photo prise puis retirée, `expectLabelsFit` FR et EN.
- [ ] **Step 3 : lancer** → ÉCHEC. **Step 4 : implémenter.** **Step 5 : relancer** → PASSE.
- [ ] **Step 6 : commit** `feat(confirmations): écran 6, le voyageur dit s'il a livré`.

### Task 12: écran 7, l'expéditeur confirme la livraison

**Files:**
- Create: `presentation/screens/confirm_delivery_screen.dart`
- Modify: bloc (réponses `received` et `notReceived` sur `confirmDelivery`), `kSupportedPendingKinds` += `confirmDelivery`, hôte, ARB
- Test: écran + bloc

**Interfaces:**
- Consumes: `item.declarationPhotoUrl` (URL présignée 15 min : `Image.network` avec `errorBuilder` qui masque la photo), `item.declaredAt`, `item.autoConfirmAt`, `autoConfirmHoursLeft`, `item.recipientName`, `item.deliveryPlace`.
- Produces: `ConfirmDeliveryScreen({required PendingConfirmation item, required DateTime now, ...})` (sheet) ; « Pas reçu » / « Reçu » côte à côte ; compteur masqué si `autoConfirmAt` est nul.

Textes : `pendingConfirmDeliveryTitle(name)` « {name} dit avoir livré votre colis » / « {name} says they delivered your parcel » ; `pendingConfirmDeliveryAsk(recipient)` « Vérifiez auprès de {recipient} avant de répondre. » / « Check with {recipient} before answering. » ; `pendingConfirmDeliveryAskFallback` « Vérifiez auprès du destinataire avant de répondre. » / « Check with the recipient before answering. » ; `pendingConfirmDeliveryWhen(moment)` « Livré le {moment} » / « Delivered on {moment} » ; `pendingConfirmDeliveryPhotoBy(place, name)` « {place} · photo de {name} » / « {place} · photo by {name} » ; `pendingConfirmDeliveryAuto(hours, name)` « {hours, plural, =0{Sans réponse, la livraison sera validée automatiquement dans moins d'une heure et le paiement versé à {name}.} other{Sans réponse, la livraison sera validée automatiquement dans {hours} h et le paiement versé à {name}.}} » / « {hours, plural, =0{Without an answer, the delivery will be confirmed automatically in less than an hour and {name} will be paid.} other{Without an answer, the delivery will be confirmed automatically in {hours} h and {name} will be paid.}} ».

- [ ] **Step 1 : tests du bloc** : `recu_confirme_la_livraison_et_relit`, `pas_recu_dement_et_relit`, `deja_livre_par_code_relit_sans_erreur` (409 `parcel-already-delivered`).
- [ ] **Step 2 : tests de l'écran** : maquette 7 avec photo, sans photo (ligne lieu seule), sans `deliveryPlace` ni `recipientName` (lignes masquées, repli `pendingConfirmDeliveryAskFallback`), photo en erreur masquée, compteur « 47 h » (`autoConfirmAt` = `now` + 47 h 20), « moins d'une heure », compteur absent, `expectLabelsFit` FR et EN.
- [ ] **Step 3 : lancer** → ÉCHEC. **Step 4 : implémenter.** **Step 5 : relancer** → PASSE.
- [ ] **Step 6 : commit** `feat(confirmations): écran 7, l'expéditeur confirme ou dément la livraison`.

### Task 13: « J'ai livré » (voyageur) et « Reçu » (expéditeur) sur la fiche du colis

**Files:**
- Create: `presentation/parcel/delivered_declaration_sheet.dart`
- Modify: `bloc/parcel_declaration_cubit.dart` (`declareDelivered`, `declareReceived`, `takeDeliveryPhoto`, `removeDeliveryPhoto`), `declaration_card.dart`, `parcelDeclarationOfferFor`, `traveler_detail_body.dart` (section `('declaration', …)` après `next-action`), ARB
- Test: cubit, carte, feuille

**Interfaces:**
- Consumes: Task 9, `DonyBottomSheet.show(…, stickyBottom:, analyticsName: 'declaration/delivered')`, `ParcelPhotoPicker`.
- Produces:
  - `parcelDeclarationOfferFor` : expéditeur + statut `HANDED_OVER`/`IN_TRANSIT`/`ARRIVED` + `hasDeparted` + `deliveryNoShowStatus == null` → `received` ; voyageur + mêmes conditions → `delivered`.
  - Cubit : `Future<void> declareDelivered(String bidId)` (photo éventuelle envoyée d'abord ; échec → `failure` de code `delivery-photo-failed` et lien « Envoyer sans photo » dans la feuille, comme Task 11), `Future<void> declareReceived(String bidId)`, `Future<void> takeDeliveryPhoto()`, `void removeDeliveryPhoto()`.
  - `DeliveredDeclarationSheet.show(BuildContext context, BidModel bid)` : corps = contenu de l'écran 6 (destinataire, lieu, `ParcelPhotoPicker`) ; `stickyBottom` = `BlocBuilder` du cubit avec « Oui, je l'ai livré » ; `wrapper` fournit le cubit au corps et au pied.
  - « Reçu » de l'expéditeur : `DonyDialog.show(variant: destructive)` puis `declareReceived`.

Textes : `parcelDeclarationReceivedTitle` « Colis arrivé ? » / « Parcel arrived? » ; `parcelDeclarationReceivedBody(name)` « Si le destinataire a bien reçu le colis, confirmez-le : le paiement sera versé à {name}. » / « If the recipient got the parcel, confirm it: {name} will be paid. » ; `parcelDeclarationReceivedButton` = `pendingReceived` ; `parcelDeclarationReceivedConfirmTitle` « Confirmer la réception ? » / « Confirm receipt? » ; `parcelDeclarationReceivedConfirmBody(name)` « Le paiement sera versé à {name}. Vous ne pourrez plus revenir en arrière. » / « {name} will be paid. This can't be undone. » ; `parcelDeclarationReceivedConfirm` « Confirmer » / « Confirm » ; `parcelDeclarationDeliveredTitle` « Colis livré ? » / « Parcel delivered? » ; `parcelDeclarationDeliveredBody` « Si le destinataire ne vous a pas donné son code de retrait, déclarez la livraison ici. » / « If the recipient didn't give you their pickup code, declare the delivery here. » ; `parcelDeclarationDeliveredButton` « J'ai livré » / « I delivered it » ; succès : `parcelDeclarationSent(name)` (Task 9) pour les deux, et `parcelDeclarationReceivedDone` « Livraison confirmée. » / « Delivery confirmed. ».

- [ ] **Step 1 : tests** : offres `recu_apres_le_depart`, `rien_avant_le_depart`, `livre_masque_si_signalement_d_absence_livraison` ; cubit `declarer_livre_avec_photo`, `declarer_recu_envoie_received`, `trip_not_departed_mesure_l_echec` ; feuille `bouton_dans_le_pied_collant` (le `DonyButton` n'est pas descendant du `child`), `expectLabelsFit` FR et EN ; carte `recu_demande_confirmation_puis_envoie`.
- [ ] **Step 2 : lancer** → ÉCHEC. **Step 3 : implémenter.** **Step 4 : relancer** + tests de `bid_detail` → PASSE.
- [ ] **Step 5 : vérification du lot** (commandes de la Task 5 Step 5).
- [ ] **Step 6 : commit** `feat(confirmations): déclarer la livraison et confirmer la réception depuis la fiche`, push, PR « … lot 3 : livraison ».

---

## Lot 4 : litige et « pas reçu » (branche `feature/confirmations-lot4-litige`)

### Task 14: écran 5, l'expéditeur apprend que le voyageur dit « pas reçu »

**Files:**
- Create: `presentation/screens/handover_denied_notice_screen.dart`
- Modify: bloc (réponses `acknowledge`, `withdraw` sur `handoverDeniedNotice`), `kSupportedPendingKinds` += `handoverDeniedNotice`, hôte, ARB
- Test: écran + bloc

**Interfaces:**
- Produces: `HandoverDeniedNoticeScreen({required PendingConfirmation item, ...})` (sheet, badge « Litige ouvert ») : deux encarts (preuves, colis protégé) ; « J'ai compris » (principal) → `acknowledge` ; « Je ne l'ai pas encore remis » (`DonyButton` variante `ghost`, pleine largeur) → `withdraw` ; sorties.

Textes : `pendingDeniedNoticeBadge` « Litige ouvert » / « Dispute opened » ; `pendingDeniedNoticeTitle(name)` « {name} dit ne pas avoir reçu votre colis » / « {name} says they didn't receive your parcel » ; `pendingDeniedNoticeBody(moment)` « Vous avez indiqué l'avoir remis le {moment}. Un litige est ouvert : l'équipe Yadony va vous contacter tous les deux. » / « You said you handed it over on {moment}. A dispute is open: the Yadony team will contact you both. » ; `pendingDeniedNoticeProofTitle` « Préparez vos preuves » / « Get your proof ready » ; `pendingDeniedNoticeProofBody` « Photo de la remise, messages échangés, lieu et heure du rendez-vous. » / « Handover photo, messages exchanged, meeting place and time. » ; `pendingDeniedNoticeSafeTitle` « Votre colis reste protégé » / « Your parcel stays protected » ; `pendingDeniedNoticeSafeBody` « Rien n'est annulé ni versé tant que l'équipe n'a pas tranché. » / « Nothing is cancelled or paid out until the team decides. » ; `pendingDeniedNoticeOk` « J'ai compris » / « Got it » ; `pendingDeniedNoticeMistake` « Je ne l'ai pas encore remis » / « I haven't handed it over yet ».

- [ ] **Step 1 : tests** : bloc `compris_acquitte_et_relit`, `erreur_retire_et_relit`, `retrait_perime_relit` (409) ; écran maquette 5, `expectLabelsFit` FR et EN (« I haven't handed it over yet » sur une ligne à 360 dp).
- [ ] **Step 2 : lancer** → ÉCHEC. **Step 3 : implémenter.** **Step 4 : relancer** → PASSE.
- [ ] **Step 5 : commit** `feat(confirmations): écran 5, avis de démenti de la remise`.

### Task 15: écran 8, le voyageur conteste ou retire sa livraison

**Files:**
- Create: `presentation/screens/delivery_denied_screen.dart`
- Modify: bloc (réponses `contest`, `withdraw` sur `deliveryDenied`), `kSupportedPendingKinds` += `deliveryDenied`, hôte, ARB
- Test: écran + bloc

**Interfaces:**
- Produces: `DeliveryDeniedScreen({required PendingConfirmation item, ...})` (sheet ; le corps lit `item.recipientName`, repli `pendingDeliveryDeniedBodyNoRecipient` quand il est absent) : bandeau « paiement bloqué », deux encarts, boutons **empilés** « Contester » (principal) puis « Je ne l'ai pas livré » (secondaire), sorties.

Textes : `pendingDeliveryDeniedTitle(name)` « {name} dit que le colis n'a pas été reçu » / « {name} says the parcel wasn't received » ; `pendingDeliveryDeniedBody(recipient, moment)` « Vous avez déclaré l'avoir livré à {recipient} le {moment}. » / « You declared you delivered it to {recipient} on {moment}. » et `pendingDeliveryDeniedBodyNoRecipient(moment)` « Vous avez déclaré l'avoir livré le {moment}. » / « You declared you delivered it on {moment}. » ; `pendingDeliveryDeniedBlocked` « Votre paiement est bloqué tant que ce désaccord n'est pas réglé. » / « Your payment is on hold until this disagreement is settled. » ; `pendingDeliveryDeniedContestTitle` « Vous l'avez bien livré ? » / « Did you deliver it? » ; `pendingDeliveryDeniedContestBody` « Contestez avec vos preuves : photo, messages, lieu de remise. » / « Contest with your proof: photo, messages, handover place. » ; `pendingDeliveryDeniedWithdrawTitle` « Le colis est encore avec vous ? » / « Still have the parcel? » ; `pendingDeliveryDeniedWithdrawBody` « Il repasse en « à livrer ». Convenez d'un nouveau rendez-vous. » / « It goes back to “to deliver”. Arrange a new meeting. » ; `pendingDeliveryDeniedContest` « Contester » / « Contest » ; `pendingDeliveryDeniedWithdraw` « Je ne l'ai pas livré » / « I didn't deliver it ».

- [ ] **Step 1 : tests** : bloc `contester_ouvre_le_litige_et_relit`, `retirer_et_relit`, `delivery_dispute_open_affiche_l_erreur` ; écran maquette 8 avec et sans destinataire, boutons empilés, `expectLabelsFit` FR et EN.
- [ ] **Step 2 : lancer** → ÉCHEC. **Step 3 : implémenter.** **Step 4 : relancer** → PASSE.
- [ ] **Step 5 : commit** `feat(confirmations): écran 8, contester ou retirer une livraison démentie`.

### Task 16: état de la déclaration sur la fiche (correction « Je l'ai reçu », retrait, attente)

**Contrat back disponible** : `GET /bids/{id}` porte `declarations: [{id, stage, status, declaredBy, autoConfirmAt}]` (expéditeur et voyageur du colis seulement ; `[]` drapeau éteint ; déclarations closes gardées 7 jours). Face à un back ancien sans le champ, la liste est vide et la carte garde le comportement des Tasks 9 et 13 ; rien ne casse.

**Files:**
- Create: `lib/features/handover_confirmation/data/models/bid_declaration.dart`
- Modify: `lib/features/matching/data/models/bid_model.dart` (`@JsonKey(defaultValue: <BidDeclaration>[]) final List<BidDeclaration> declarations;`, puis `flutter pub run build_runner build --delete-conflicting-outputs`), `parcel_declaration_cubit.dart` (`respond`), `declaration_card.dart`, `parcelDeclarationOfferFor`, ARB
- Test: modèle, offres, carte

**Interfaces:**
- Produces:
  - `class BidDeclaration extends Equatable { id, stage ('HANDOVER'|'DELIVERY'), status, declaredBy ('SENDER'|'TRAVELER'), autoConfirmAt }` + `fromJson` tolérant.
  - `ParcelDeclarationOffer` gagne : `waitingTraveler` (expéditeur, remise `PENDING`), `withdrawHandover` (expéditeur, remise `DENIED`), `correctToReceived` (voyageur, remise `DENIED` seulement : le back n'accepte `CORRECT_TO_RECEIVED` que sur une déclaration `DENIED`, jamais sur un `CONTESTED`/escalade, où le bouton ne s'affiche donc pas), `waitingSender` (voyageur, livraison `PENDING`, avec `autoConfirmAt`).
  - Cubit : `Future<void> respond(String declarationId, RespondAction action, {required String surface})` (`correctToReceived`, `withdraw`).

Textes : `parcelDeclarationWaitingTraveler(name)` « Remise déclarée : {name} doit confirmer. » / « Handover declared: {name} needs to confirm. » ; `parcelDeclarationWaitingSender(name, moment)` « Livraison déclarée : {name} doit confirmer. Validation automatique le {moment}. » / « Delivery declared: {name} needs to confirm. Automatic confirmation on {moment}. » ; `parcelDeclarationCorrectTitle` « Vous avez répondu « Pas reçu » » / « You answered “Not received” » ; `parcelDeclarationCorrectBody` « Un litige est ouvert. Si vous avez finalement le colis, corrigez votre réponse. » / « A dispute is open. If you do have the parcel after all, correct your answer. » ; `parcelDeclarationCorrectButton` « Je l'ai reçu » / « I received it » ; retrait : `pendingDeniedNoticeMistake`.

- [ ] **Step 1 : tests** : `declarations_absentes_liste_vide` (ancien back), `corriger_masque_sur_contested` (remise `CONTESTED` : aucun bouton « Je l'ai reçu »), `declarations_closes_ignorees`, `attente_voyageur_sans_bouton`, `correction_envoie_correct_to_received_puis_recharge`, `retrait_envoie_withdraw`, `attente_expediteur_affiche_la_validation_automatique`, `expectLabelsFit` FR et EN.
- [ ] **Step 2 : lancer** → ÉCHEC. **Step 3 : implémenter.** **Step 4 : relancer** + tests `matching` → PASSE.
- [ ] **Step 5 : commit** `feat(confirmations): état de la déclaration et correction depuis la fiche du colis`.

### Task 17: allumage, documentation, vérification finale

**Files:**
- Modify: `bloc/pending_confirmation_bloc.dart` (`defaultValue: true`), `dony_app/CLAUDE.md` (table des événements + paragraphe « Fenêtre des confirmations » sous FCM : déclencheurs, sorties, interrupteur, lacunes connues)
- Test: `test/features/handover_confirmation/presentation/all_kinds_rendered_test.dart`

- [ ] **Step 1 : test** `chaque_kind_a_son_ecran` : pour chacun des 6 `PendingConfirmationKind`, `kSupportedPendingKinds` le contient et `pendingScreenFor` ne rend pas `SizedBox` ; `interrupteur_allume_par_defaut`.
- [ ] **Step 2 : lancer** → ÉCHEC (interrupteur éteint). **Step 3 : allumer.** **Step 4 : relancer** → PASSE.
- [ ] **Step 5 : vérification finale**, une commande à la fois : `flutter analyze` ; `dart format --set-exit-if-changed lib/ test/ tool/` ; `dart run tool/check_hardcoded_strings.dart` ; `flutter test --coverage` (arrière-plan, lire la fin de la sortie et les lignes `[E]`) ; `lcov --extract coverage/lcov.info '*/features/handover_confirmation/*' -o coverage/hc.info && lcov --summary coverage/hc.info` → ≥ 90 % ; couverture globale ≥ 90 %.
- [ ] **Step 6 : relire les fiches** de `feature/remise-livraison-fiches` contre les libellés finaux (FR et EN) ; tout écart corrigé sur cette branche back.
- [ ] **Step 7 : commit** `feat(confirmations): fenêtre des confirmations allumée`, push, PR « … lot 4 : litige et pas reçu » : cite #809, rappelle que la fusion envoie un build staging à TestFlight et Play interne, que la recette appareils (Redmi + émulateur, plan de recette du 01/12) suit, et qu'aucun build de production ne part sans le propriétaire.

---

## Lacunes du contrat back (#809) : résolues

Les trois lacunes relevées au départ sont comblées par le back (commits 6f1061b3d, 444c23f16, 077a52e87) :

1. **« Pas encore »** : `snoozedUntil` (instant UTC de la prochaine relance, absent si nul) dans `PendingConfirmationDto` ; l'élément reste listé et la garde ne ré-affiche pas la question avant cette heure. Remplace le report local d'1 h (Tasks 2, 3, 6).
2. **Fiche du colis** : `GET /bids/{id}` porte `declarations: [{id, stage, status, declaredBy, autoConfirmAt}]` (Task 16).
3. **Champs d'écran** : 8 champs facultatifs par `kind` dans le DTO (`SCREEN_FIELDS`) : `ASK_SENDER_HANDOVER` `handoverDeadline` ; `CONFIRM_HANDOVER` `weightKg`, `contentCategory`, `counterpartAvatarUrl` ; `ASK_TRAVELER_DELIVERY` `arrivalCity`, `arrivalDate` (`YYYY-MM-DD`), `recipientName`, `deliveryPlace` ; `CONFIRM_DELIVERY` `recipientName`, `deliveryPlace` ; `DELIVERY_DENIED` `recipientName` (« Prénom N. »). Les appels `GET /bids/{id}` par colis sont supprimés.

Reste seulement : tolérer un back ancien (champ absent = ligne masquée, `snoozedUntil` absent = question non reportée, `declarations` absent = `[]`).
