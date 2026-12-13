# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

---

## Project: Yadony Mobile App (Flutter)

P2P marketplace mobile pour la diaspora africaine (transport de colis vers l'Afrique).

**Stack:** Flutter/Dart · flutter_bloc · GoRouter · Dio · Hive · Firebase Auth (Phone) · Stripe · FCM · Sentry  
Min SDK: iOS 15+ / Android 7.0+ (API 24)

---

## Branding — RÈGLE ABSOLUE

- Le nom public de l'application et de la marque est **Yadony**.
- Toute copie visible par l'utilisateur doit écrire **Yadony**, avec cette casse exacte. Ne jamais afficher « Dony » pour désigner l'application ou la marque.
- `dony_app`, les classes/widgets `Dony*`, les packages, chemins, clés et le schème historique `dony://` sont des identifiants techniques internes. Ils ne définissent pas le nom public et ne doivent pas être renommés sans une migration dédiée.
- Lors de toute création ou modification d'écran, vérifier les titres, descriptions, messages, semantics et textes d'accessibilité afin qu'aucun nom public « Dony » ne soit introduit.

---

## Démarrage rapide — Émulateur Android (WSL2)

> L'IP WSL2 change à chaque redémarrage — toujours refaire l'étape 2.  
> `android/app/src/debug/AndroidManifest.xml` autorise déjà le HTTP cleartext en debug.

**1. Démarrer Spring Boot** (garder le terminal ouvert) :
```bash
cd /mnt/c/Users/abou5/Desktop/mon-dony/dony-back
./mvnw spring-boot:run -Dspring.profiles.active=dev
```

**2. Mettre à jour `env.dev.json`** :
```bash
WSL_IP=$(hostname -I | awk '{print $1}') && \
sed -i "s|\"API_BASE_URL\": \"http://[^\"]*\"|\"API_BASE_URL\": \"http://$WSL_IP:8080/api/v1\"|" env.dev.json
```

**3. Lancer Flutter** :
```bash
adb devices  # vérifier l'émulateur
flutter run --dart-define-from-file=env.dev.json -d emulator-5554
```

| Problème | Solution |
|----------|----------|
| `Connection refused` | Refaire étape 2 (IP périmée) ou démarrer Spring Boot (étape 1) |
| `emulator offline` | `adb kill-server && adb start-server` |
| Back ne reçoit rien | Vérifier `server.address=0.0.0.0` dans `application-dev.yml` |
| HTTP bloqué | Vérifier `android/app/src/debug/AndroidManifest.xml` |

---

## Commands

```bash
# Dev
flutter run --dart-define-from-file=env.dev.json [-d <device-id>]
# Avec le pont flutter_skill (contrôle par agent IA) — développement uniquement
flutter run -t test_driver/main_dev.dart --dart-define-from-file=env.dev.json
flutter clean && flutter pub get && flutter run --dart-define-from-file=env.dev.json

# Qualité
flutter analyze && dart fix --apply && dart format lib/ test/

# Tests
flutter test --coverage
genhtml coverage/lcov.info -o coverage/html

# Build
flutter build apk --dart-define-from-file=env.prod.json --release
flutter build appbundle --dart-define-from-file=env.prod.json --release

# Code gen
flutter pub run build_runner build --delete-conflicting-outputs
```

---

## Architecture (Feature-First)

```
lib/
├── main.dart
├── app/
│   ├── app.dart
│   ├── router.dart          # GoRouter — TOUTES les routes ici
│   └── theme.dart
├── core/
│   ├── di/injection.dart    # GetIt DI setup
│   ├── network/
│   │   ├── api_client.dart  # Instance Dio unique
│   │   └── auth_interceptor.dart
│   ├── storage/hive_service.dart
│   ├── error/
│   └── constants/
└── features/
    ├── auth/
    ├── kyc/
    ├── matching/
    ├── cancellation/        # DÉDIÉ — jamais dans matching/
    ├── tracking/            # offline_queue.dart (Hive)
    ├── payments/
    ├── notifications/
    ├── disputes/
    └── admin/
```

**Règle absolue :** chaque feature = exactement `bloc/` + `data/` + `presentation/`.  
`data/` contient : `models/`, `repositories/`, `datasources/`.

---

## Core Principles

### 1. State Management — flutter_bloc (JAMAIS setState)

- Events : suffixe `Requested` (`BidCreateRequested`, `TrackingQrScannedRequested`)
- States : sealed class → `Initial`, `Loading`, `Success`/`Authenticated`, `Error`
- Dans les widgets : `BlocConsumer` — `listener` pour navigation/snackbar, `builder` pour l'UI
- DI : `BlocProvider(create: (_) => getIt<XxxBloc>())` groupés dans `MultiBlocProvider`

### 2. Navigation — GoRouter (JAMAIS Navigator.push)

- Toutes les routes dans `lib/app/router.dart`
- Auth guard via `redirect` callback
- `context.go('/home')` · `context.push('/path', extra: data)` · `context.pop()`
- Deep links : `dony://payment/confirm?payment_intent=pi_xxx` · `dony://tracking/scan?bid_id=xxx` · `https://dony.app/tracking/{token}`

### 3. HTTP — Dio + AuthInterceptor (JAMAIS package http)

- Instance unique dans `ApiClient(baseUrl: ...)`
- `AuthInterceptor` injecte automatiquement le Firebase ID token sur chaque requête
- Timeouts : 10 s connect, 30 s receive. Retry avec exponential backoff sur erreurs réseau.

### 4. Environnement

```json
{ "API_BASE_URL": "http://<IP-WSL>:8080/api/v1", "FIREBASE_PROJECT_ID": "dony-dev",
  "STRIPE_PUBLISHABLE_KEY": "pk_test_xxx", "SENTRY_DSN": "..." }
```
Accès : `const x = String.fromEnvironment('API_BASE_URL');`  
Ne jamais hardcoder — toujours `--dart-define-from-file`.

### 5. Dependency Injection — GetIt (JAMAIS instancier directement)

- `registerLazySingleton` : Core, Repositories, Datasources
- `registerFactory` : BLoCs (nouvelle instance à chaque fois)
- Enregistrement dans `lib/core/di/injection.dart`

### 6. Hive — Stockage local

**Uniquement pour :** PIN (chiffré via `flutter_secure_storage`), queue QR offline (`OfflineScanEntry`).  
**Jamais :** tokens Firebase (`FirebaseAuth.instance.currentUser`), données KYC, données sensibles en clair.

`OfflineScanEntry` : `bidId`, `qrCode`, `gpsLat?`, `gpsLon?`, `photoPath?`, `timestamp`, `synced`.

### 7. Offline QR Scanning (CRITIQUE métier)

Les scans QR fonctionnent sans connexion :
- En ligne → `TrackingRepository.submitQrScan()` immédiatement
- Hors ligne → sauvegarde dans `OfflineQueue` (Hive), afficher "En attente de synchronisation…"
- `connectivity_plus` → dès reconnexion, `TrackingSyncRequested` déclenche la synchro (< 30 s, NFR1)
- Le backend valide que `offlineTimestamp` n'est pas dans le futur (anti-fraude)

### 8. QR Photo + GPS

- Lancer la recherche GPS **dès l'ouverture** de l'écran photo, avant `ImagePicker.pickImage()`, mais ne **jamais** bloquer l'ouverture de l'appareil photo sur elle (FLUTTER-D1) : relevé frais borné (`ScanLocator.fixTimeout`, repli sur la dernière position connue), puis attente d'au plus 5 s après la photo ; sans position, l'étape part sans coordonnées. Le lieu lisible (géocodage, réseau) se calcule en parallèle, borné par `ScanLocator.labelTimeout`
- Écrire lat/lon dans les métadonnées EXIF (package `exif`)
- Photo : qualité 85 %, max 1920×1080, taille max 10 MB (valider avant upload)

### 9. Biométrie et code PIN — Paiements (NFR14)

**Les protections locales sont facultatives et désactivées par défaut.** Elles ne sont plus imposées à l'inscription : l'utilisateur les active lui-même dans Réglages › Sécurité.

Avant tout paiement, passer par `requirePaymentAuth` (`features/payments/presentation/payment_auth.dart`), qui applique dans l'ordre :
1. biométrie si `kBiometricEnabled` est activé et le capteur disponible ;
2. sinon code PIN, **uniquement si l'utilisateur en a créé un** (`LocalAuthService.isPinSet`) ;
3. ni l'un ni l'autre → le paiement suit son cours. Réclamer un code inexistant rendrait tout paiement impossible.

Le verrouillage à l'ouverture suit la même règle : actif **si et seulement si** un PIN existe. Ne pas introduire de drapeau « PIN activé » séparé, le secure storage est la source de vérité.

### 9 bis. Stripe Android et moteur Flutter en cache

`MainActivity` garde son moteur Flutter en cache (appels audio) : il survit à la recréation de l'activité. `stripe_android` 12.x ignore `onReattachedToActivityForConfigChanges` et garde l'activité détruite, d'où « FragmentManager has been destroyed » dans `initPaymentSheet` (FLUTTER-CJ). `StripeActivityReattachPlugin` (Kotlin) refait l'attache de Stripe puis prévient Dart sur `com.yadony.yadony/activity`, et `StripeReattachListener` relance `Stripe.instance.applySettings()`. Ne pas retirer ce pont tant que le moteur reste en cache ou que le plugin n'a pas corrigé son rattachement. À chaque rattachement, le plugin désenregistre aussi le rappel de cycle de vie posé sur l'Application par l'ancien `StripeSdkModule` (champ privé `activityLifecycleCallbacks`, lu par réflexion : aucune API publique en 12.1.0). Si ce champ change de nom à une montée de version, la libération échoue sans effet (log `StripeReattach`) et l'ancien module fuit de nouveau : revérifier ce nom à chaque montée de `stripe_android`.

**Reproduction manuelle (deux chemins, à tester tous les deux) :**
1. Détachement complet : Options développeur › « Ne pas conserver les activités », ouvrir l'app, passer en arrière-plan, revenir, puis ouvrir un paiement carte ou PayPal.
2. Changement de configuration (celui d'HyperOS) : app ouverte, activer Paramètres › Affichage › « Texte en gras » (`fontWeightAdjustment`, absent de `android:configChanges`, donc l'activité est recréée), revenir dans l'app, ouvrir un paiement. Le thème clair/sombre ne suffit pas : `uiMode` est déclaré dans `configChanges`.

Dans les deux cas la feuille Stripe doit s'ouvrir normalement.

### 10. FCM — Notifications

- Au démarrage : `PUT /users/me/fcm-token`. Réémettre sur `onTokenRefresh`.
- `POST /notifications/{id}/ack` pour toutes les notifications critiques (paiement, livraison, litige).
- Handler background = fonction top-level annotée `@pragma('vm:entry-point')`.

#### Fenêtre des confirmations de remise et de livraison (yadony-back #809)

- Feature `lib/features/handover_confirmation/`. `PendingConfirmationBloc` (singleton GetIt) lit `GET /me/pending-confirmations` à l'ouverture de session (`AuthAuthenticated`), à **chaque** reprise (`AppLifecycleListener.onResume`, sans plancher : chaque lecture compte pour la validation d'office d'une livraison à 48 h), à la réception d'un push `HANDOVER_CONFIRMATION_PENDING` ou concernant un colis de la liste, et après chaque réponse. Vidé par `AccountResetGuard`.
- `PendingConfirmationGate` est posé dans le `builder` de `MaterialApp.router`, sous les bandeaux réseau et appel, au-dessus de la bulle de l'assistant, comme `MaintenanceGate` : il recouvre l'app sans la démonter. Il s'efface sur les portes (`isDeepLinkGateLocation` : verrou PIN, connexion, onboarding, mise à jour forcée) et sur ses sorties (`/messages`, `/conversations/`, `/chat/`, `/support`, `/calls/`), puis revient au retour. Le retour Android est coupé tant qu'il est visible (`SystemBackDispatcher.isLocked`). Ses écrans sont des étapes du bloc, jamais des routes GoRouter : ils se mesurent par `logScreen('confirmations/...')`. Il enveloppe le `Router` lui-même (le `child` du `builder`) : il suit les changements d'écran par `DeferredRouteChanges`, qui relaie la notification de `GoRouterDelegate` dans une microtâche. Un `ListenableBuilder` branché directement sur le routeur se marquait à reconstruire pendant le premier montage du routeur, à chaque démarrage à froid (« setState() or markNeedsBuild() called during build », FLUTTER-1H5).
- Sept `kind` → sept écrans (1 `ASK_SENDER_HANDOVER`, 2/2a/3/3b/2b/4 `CONFIRM_HANDOVER`, 5 `HANDOVER_DENIED_NOTICE`, 6 `ASK_TRAVELER_DELIVERY`, 7 `CONFIRM_DELIVERY`, 8 `DELIVERY_DENIED`, HY8 `ASK_EXTERNAL_DELIVERY`). Une question reportée par « Pas encore » reste listée par le back avec `snoozedUntil` : la fenêtre ne la rouvre pas avant (aucun report local). Une réponse périmée (`kStaleDeclarationCodes`) relit la liste et affiche « la liste a changé ». Une lecture en échec garde la dernière liste ; un 404 (`feature-disabled` ou back ancien) masque la fenêtre et tous les boutons de déclaration.
- **Colis hors Yadony arrivé** (`ASK_EXTERNAL_DELIVERY`, écran HY8 `ExternalDeliveryScreen`, `logScreen('confirmations/external-delivery')`) : « Avez-vous livré ce colis ? », trois boutons empilés « Livré » / « Pas encore » / « Rendu à l'expéditeur » (`PendingAnswer.delivered` / `notYet` / `returned`), qui partent sur `ExternalParcelRepository.answerDelivery` (`POST /external-parcels/{id}/delivery-answer`, `DELIVERED`/`NOT_YET`/`RETURNED`) et non sur le dépôt des déclarations. La ligne n'a ni `declarationId` ni `bidId` (`PendingConfirmation` : les deux sont facultatifs, `externalParcelId` en plus, `rowKey` = identifiant de la ligne) ; une ligne de ce `kind` sans `externalParcelId` est ignorée. Une question à la fois, dans l'ordre du back ; « Pas encore » sort la ligne jusqu'à `snoozedUntil` (back), comme les autres questions. Un 409 `external-parcel-invalid-transition` (colis déjà livré, rendu ou annulé) est traité comme une réponse périmée (`kStaleDeclarationCodes`) : liste relue, « la liste a changé ». Push `EXTERNAL_DELIVERY_QUESTION` (`{announcementId, count}`, sans `bidId`) : relit la liste. Aucune conversation (pas d'offre) : seule la sortie Support. **Suit le même interrupteur `kHandoverConfirmationsLive` que les autres écrans** : éteint, la liste n'est jamais lue, donc la question n'apparaît pas (lire la liste pose `users.pending_confirmations_seen_at` côté back, qui pilote la validation d'office des livraisons payées). Le bouton « J'ai livré » des cartes de colis hors Yadony reste disponible sans l'interrupteur.
- Fiche du colis (`DeclarationCard`, `ParcelDeclarationCubit`) : « J'ai donné mon colis » (expéditeur, colis accepté), « Reçu » (expéditeur, trajet parti, dialogue : versement irréversible), « J'ai livré » (voyageur, feuille `declaration/delivered`), état de la déclaration (`BidModel.declarations`), correction « Je l'ai reçu » et retrait. Conversation : `ChatHandoverLink`.
- **Mode de paiement** (yadony-back #811) : chaque ligne de la liste porte `paymentMethod`, facultatif (`PendingConfirmation.payment`). Écrans 7 (compteur de la validation d'office) et 8 (bandeau du démenti) : `STRIPE` et `MOBILE_MONEY` annoncent le versement ou son blocage, `CASH` (payé en main propre) n'annonce aucun paiement, absent ou ancien mode (`WAVE`, `ORANGE_MONEY`) garde le texte neutre de #904.
- **Livraison déjà tranchée** (yadony-back #811) : après la décision de l'équipe sur un litige de livraison, le back refuse toute nouvelle déclaration (409 `delivery-dispute-decided`) et ne repose plus « Avez-vous livré ? ». Côté voyageur, la fiche remplace « J'ai livré » par un bandeau (code de retrait ou « Contacter le support », `ParcelDeclarationOffer.deliveryDecided`) quand elle le sait : déclaration de livraison `SUPERSEDED` alors que le colis est encore en route (seule la résolution du litige produit cet état ; 7 jours sur la fiche), ou refus 409 déjà reçu pendant la session (`PendingConfirmationState.deliveryDecidedBidIds`, vidé à la déconnexion). Le refus ferme la feuille « J'ai livré » et affiche le message avec l'action « Contacter le support » ; dans la fenêtre, le message reste sur l'écran 6, qui a déjà la sortie Support. « Reçu » de l'expéditeur reste proposé. `declaration-list-empty` (« J'ai tout reçu » vide) est traité comme une liste périmée.
- **Interrupteur** `kHandoverConfirmationsLive` (`--dart-define=HANDOVER_CONFIRMATIONS_LIVE=true`), **éteint par défaut** : éteint, rien n'est lu (lire la liste pose `users.pending_confirmations_seen_at` côté back). À allumer seulement une fois le back #809 fusionné et déployé, sur décision du propriétaire.
- Lacunes connues : pas de minuterie locale à `snoozedUntil` (la question revient à la relance du back, par push, ou à la reprise suivante) ; l'écran 4 utilise l'appareil photo du système (aucune reconnaissance du colis) ; pas de GPS sur les déclarations.

### 11. Langues — Français / English

- L'app est disponible en français et en anglais (`lib/l10n/`, ARB `app_fr.arb`/`app_en.arb`). Par défaut, la langue est celle du téléphone : anglais si le téléphone est en anglais, français sinon (`AppL10n.resolve`).
- L'utilisateur peut forcer un choix dans Réglages › Langue (« Langue du téléphone », « Français », « English ») ; le choix est stocké dans Hive (`UserPreferencesModel.languageCode`, `'system' | 'fr' | 'en'`) et synchronisé avec `preferredLanguage` côté backend.
- `context.l10n` (jamais `AppLocalizations.of(context)!`) est obligatoire pour tout texte affiché. `AppL10n.current` uniquement pour du code sans `BuildContext`. Jamais de texte traduit en dur, jamais gardé dans un `State`/`initState`.
- Garde-fou (`tool/check_hardcoded_strings.dart`) à 0 (seuil 0) — tout nouveau texte affiché doit passer par une clé ARB avant de committer.

---

## Git Workflow — OBLIGATOIRE

- Ne jamais commit directement sur `main` — toujours créer une branche dédiée
- Nommage : `feature/<nom>`, `fix/<nom>`, `chore/<nom>`
- Ne jamais inclure `Co-Authored-By: Claude` dans les messages de commit — les commits sont au nom du développeur uniquement

---

## Analytics — PostHog (OBLIGATOIRE)

> **Règle absolue :** tout nouvel écran et toute nouvelle action métier doivent être trackés. Toute modification d'un écran existant doit vérifier et mettre à jour le tracking associé.

### Architecture

```
PostHog SDK (posthog_flutter)
    └── AnalyticsService          lib/core/services/analytics_service.dart
            ├── isEnabled gate    (configuré ET consentement = true)
            ├── AnalyticsBackend  abstraction mockable en test
            └── logEvent / logScreen / identify / reset

AnalyticsEvents                   lib/core/services/analytics_events.dart
    └── static const String       tous les noms d'events, snake_case

AnalyticsBlocObserver             lib/core/services/analytics_bloc_observer.dart
    └── onError → bloc_error      capture globale des erreurs BLoC
```

### Screen tracking — automatique

Le `PosthogObserver` est attaché au GoRouter dans `lib/app/router.dart`. Chaque navigation vers une route envoie automatiquement un `$screen`. **Pas besoin d'appeler `logScreen()` manuellement** pour le suivi de navigation de base.

Exception : si un écran a plusieurs états visuels distincts qui valent la peine d'être distingués (ex: step 1 / step 2 d'un wizard), utiliser `logScreen()` manuellement au changement d'état.

**Route imbriquée (path relatif, enfant d'une `GoRoute`) → `name:` obligatoire, égal au chemin complet** (ex. `path: 'preferences'` sous `/settings` → `name: '/settings/preferences'`). go_router nomme la page `state.name ?? state.path`, et `state.path` d'un enfant n'est que son segment : sans `name`, PostHog reçoit `preferences`, `new` ou `:id`, sans parent. Le test `test/app/router_screen_names_test.dart` fait échouer toute route imbriquée non nommée.

**Feuille du bas qui porte une étape de parcours → `analyticsName:` dans `DonyBottomSheet.show`** (ex. `analyticsName: 'negotiation/accept-offer'`). La route prend le nom `/sheet/<analyticsName>` et `posthogRouteFilter` (`lib/core/services/analytics_route_filter.dart`) la laisse remonter en `$screen` : le filtre par défaut du SDK ne garde que les `PageRoute`, une feuille sans nom reste invisible. Les feuilles de confort (menus, aperçus) restent sans nom.

**Paiement : un seul émetteur.** `payment_sheet_opened`, `payment_initiated`, `payment_succeeded`, `payment_cancelled` et `payment_failed` partent de `PaymentSheetBloc`, avec le moyen réel (`wallet`/`paypal`/`card`), `context` (`PaymentSheetConfig.analyticsContext`, à poser à chaque nouvel appel), `currency` et `amount_bracket` (`analyticsAmountBracket`). Ne jamais réémettre `payment_succeeded` ailleurs : il était compté deux fois et toujours en `card`.

**Tout mouvement d'argent → `payment_succeeded` / `payment_failed`**, pas seulement Stripe : mobile money d'un colis, recharges (carte, mobile money, code), commission d'un accord en espèces. Valeurs de `method` dans `AnalyticsPaymentMethod` (`card`, `platform_pay` = Apple/Google Pay, `paypal`, `mobile_money`, `voucher`, `wallet_balance` = solde Yadony, `cash`), de `context` dans `AnalyticsPaymentContext`, raison d'échec dans `reason` + `error_code`. Jamais `wallet` seul (ambigu), jamais de majuscules, jamais `payment_method` ni `provider` à la place de `method` (`provider` reste l'opérateur mobile money). Recharges : `wallet_topup_started/completed/failed/cancelled` ; remboursements : `wallet_refund_requested/failed` avec `method` de retour (`analyticsRefundMethod`).

**Les échecs se tracent aussi.** Un handler qui `catch` puis émet un état d'erreur n'atteint jamais `bloc_error` : il envoie son propre événement d'échec avec `error_code` (`AppException.code`, `unknown` sans code), comme `negotiation_action_failed`, `bid_submit_failed`, `package_request_submit_failed` ou `announcement_submit_failed`.

### Scarabée de signalement — sur chaque écran

`DonyFeedbackButton` (🐞, `lib/core/design/widgets/dony_feedback_button.dart`) envoie à Sentry un message + la capture automatique de l'écran + jusqu'à 4 captures choisies par le testeur (galerie ou appareil photo, via `DonyMediaService`). La capture automatique passe par le `RepaintBoundary` global posé dans `app.dart` (`DonyFeedbackButton.appBoundaryKey`) : **aucun écran n'a besoin de son propre `RepaintBoundary`**.

- **Exception : l'écran de discussion** (`ChatScreen`) ne porte plus le scarabée ; le menu ⋯ (trois points horizontaux, icône `ellipsis`) occupe sa place en bout d'en-tête. L'icône d'appel Yadony reste visible pour tous, mais seuls les comptes vérifiés appellent (feuille de vérification sinon).
- `DonyAppBar` et `DonySliverAppBar` l'ajoutent **par défaut** en fin d'`actions` (`showFeedback: false` pour l'exclure : verrouillage, splash…). Un écran qui le place lui-même dans `actions` n'est pas doublé.
- Un `AppBar` brut ou un header maison (onglets Recherche, Activités, Messages, Moi) doit le poser explicitement : `actions: const [DonyFeedbackButton()]`, en dernière position.
- Tests : `test/core/design/widgets/dony_app_bar_feedback_test.dart` (présence par défaut) et `dony_feedback_button_test.dart` (pièces jointes via `pickImageOverride`, envoi via `onSubmitOverride(FeedbackReport)`).
- **Type de retour** : la feuille propose trois puces, `Bug` (défaut), `Avis`, `Suggestion` (`FeedbackKind`). Le type part en tag Sentry `feedback_kind`, en propriété PostHog `kind`, et en préfixe `[BUG]` / `[AVIS]` / `[SUGGESTION]` de la description du signalement backend (motif `SCREEN_BUG` inchangé, contrat figé) : l'admin › Signalements filtre sur ce préfixe.
- **Deux destinations** : Sentry (message `screen_feedback: <route>` + User Feedback + pièces jointes) ET le backend, par `ScreenFeedbackSender` (`lib/core/services/screen_feedback_sender.dart`) : `POST /reports/photos` pour la capture automatique (PNG temporaire) et les captures du testeur, puis `POST /reports` cible `APP`, motif `SCREEN_BUG`, `screenRoute` (yadony-back #317). Le rapport apparaît dans l'admin › Signalements. L'envoi backend n'est **jamais bloquant** : hors ligne ou backend ancien, Sentry a déjà reçu le rapport et le testeur voit le succès.
- **La route ET la capture automatique se prennent au tap** sur le scarabée (`resolveRoute(outerContext)`, `_captureScreen()` avant `DonyBottomSheet.show`) : prise à l'envoi, la capture montrait la feuille de signalement au lieu de l'écran. La route, elle, ne se lit jamais depuis la feuille : elle vit sur le navigateur racine, hors de tout écran GoRouter, et rendait `unknown`.

### Custom events — règles

**1. Tout nom d'event doit d'abord être déclaré dans `AnalyticsEvents` :**
```dart
// lib/core/services/analytics_events.dart
abstract final class AnalyticsEvents {
  static const myNewEvent = 'my_new_event';  // ajouter ici
}
```

**2. Les events métier se tirent dans le BLoC, jamais dans le widget :**
```dart
// ✅ CORRECT — dans le handler BLoC
unawaited(_analytics.logEvent(
  AnalyticsEvents.bidSubmitted,
  properties: {'corridor': '${e.from}→${e.to}', 'weight_kg': e.weightKg},
));

// ❌ INTERDIT — dans un widget
getIt<AnalyticsService>().logEvent('bid_submitted');
```

Exception acceptée : events de vue/intention déclenchés à l'ouverture d'un écran (`wallet_topup_started`) — via `addPostFrameCallback` dans `initState`.

**3. Tout nouveau BLoC doit recevoir `AnalyticsService` en paramètre :**
```dart
class MyBloc extends Bloc<MyEvent, MyState> {
  MyBloc(this._repository, this._analytics) : super(MyInitial()) { ... }
  final MyRepository _repository;
  final AnalyticsService _analytics;
}
```
Et enregistré dans `lib/core/di/injection.dart` :
```dart
getIt.registerFactory(() => MyBloc(getIt(), getIt<AnalyticsService>()));
```

**4. Toujours `unawaited()` — le tracking ne doit jamais bloquer le flux :**
```dart
unawaited(_analytics.logEvent(AnalyticsEvents.paymentSucceeded));
```

### PII — interdit dans les properties

| ❌ Jamais | ✅ À la place |
|-----------|--------------|
| Numéro de téléphone | UID backend (UUID) |
| Email | — |
| Nom / prénom | — |
| Adresse exacte | Ville seulement |
| Valeur déclarée exacte | Tranche (ex: `'<100€'`) |
| Token / clé | — |

### Consentement RGPD — persistance backend (source de vérité)

Le consentement n'est PAS qu'un flag Hive local. **Backend = source de vérité, Hive = cache, `audit_log` = preuve légale.**
- `AnalyticsService.setConsent({required granted, source})` → écrit Hive + pousse au backend (`PUT /auth/me/analytics-consent`, fire-and-forget tolérant aux pannes).
- `AnalyticsService.syncFromBackend()` → au login (via `AnalyticsConsentGate`) réconcilie : le backend prime, et un utilisateur réinstallé ayant déjà répondu n'est pas redemandé.
- **Toujours passer `source`** à `setConsent` : `manual` (écran), `auto_non_gdpr` (auto hors RGPD), `settings` (réglages). Jamais de PII dans le payload — uniquement `granted` / `policyVersion` / `source`.
- Toute nouvelle décision de consentement doit d'abord `syncFromBackend()` avant de tester `hasAnswered` (cf. `resolvePostPinSetupRoute`).

### Checklist tracking — nouvel écran

- [ ] La route est dans `router.dart` → screen tracking automatique ✅
- [ ] Si l'écran a un état d'intention (ouverture = début d'un funnel) → `addPostFrameCallback` + `logEvent` dans `initState`
- [ ] Si l'écran contient un formulaire de soumission → event dans le BLoC après succès
- [ ] … et un event d'échec avec `error_code` dans le `catch`
- [ ] Feuille du bas d'un parcours → `analyticsName:`
- [ ] Si l'écran contient des actions secondaires (filtres, tri, partage) → event dans le BLoC ou widget selon le cas
- [ ] Nom d'event ajouté dans `AnalyticsEvents`
- [ ] Aucune PII dans les properties

### Checklist tracking — modification d'écran existant

- [ ] Les actions modifiées/ajoutées ont leurs events mis à jour
- [ ] Les actions supprimées ont leurs events retirés du code (pas de `AnalyticsEvents`)
- [ ] Si le BLoC change de signature, vérifier `injection.dart`

### Events actuellement implémentés

| Event | Déclencheur |
|-------|-------------|
| `signup_started` | PhoneAuthScreen._submit() |
| `otp_submitted` | OtpVerificationScreen._verify() |
| `signup_completed` | OtpVerificationScreen._continueAfterSignup() — compte créé, par téléphone ou par e-mail (le chemin social d'AuthMethodScreen ne l'émet pas) |
| `analytics_consent_answered` | `AnalyticsConsentCubit.answer` (écran « Une dernière chose », `/auth/analytics-consent`, juste après le code de vérification SMS ou e-mail, avant « Faisons connaissance » pour un nouveau compte et avant l'accueil pour un compte existant connecté par numéro ou e-mail (`?next=home`) et avant le verrou local pour un compte existant connecté par Google ou Apple (`?next=local`) ; propriétés `granted`, `surface: signup_screen`) · AnalyticsConsentSheet (feuille de l'accueil `consent/analytics`, ouverte par `ConsentPromptHost` quand `AnalyticsConsentGate` lève `ConsentPrompt`, simple relance pour qui n'a pas répondu : 3 ouvertures au plus, 3 jours entre deux (`ConsentReminderPolicy`, Hive `consent_reminder_count` / `consent_reminder_last_at`) ; propriété `granted`). L'écran passe son chemin, sans rien afficher, quand la question est inutile (déjà répondu, hors zone RGPD, mesure non configurée) |
| `onboarding_step_skipped` | CountryOnboardingCubit.skip()/continueAsSenderOnly() — écran pays à la demande, `step` vaut toujours `'country'` |
| `profile_basics_viewed` | ProfileBasicsCubit.trackViewed() — écran « Faisons connaissance » (`/auth/profile-basics`) vu, première image. Aucune propriété |
| `profile_basics_completed` | ProfileBasicsCubit.submit() — écran validé. Propriétés `has_name`, `has_country` (booléens, jamais les valeurs) |
| `profile_basics_skipped` | ProfileBasicsCubit.skip() — écran passé. Aucune propriété |
| `profile_basics_failed` | ProfileBasicsCubit._write — échec d'écriture du nom ou du pays. Propriétés `step` (`name`/`country`), `error_code` (code de l'AppException, sinon `unknown`) |
| `referral_auto_applied` | PendingReferralRedeemer — code de parrainage en attente utilisé. Propriété `outcome` (`applied`/`rejected`), jamais le code |
| `referral_signup_viewed` | ReferralCodeScreen.initState (`addPostFrameCallback`) — écran « Un code de parrainage ? » (`/auth/referral-code`, après « Faisons connaissance », avant `/first-steps`) affiché. Aucune propriété. Émis depuis l'écran (vue d'ouverture) |
| `referral_signup_applied` | ReferralBloc._onRedeemRequested (événement `ReferralRedeemRequested(fromSignup: true)`, posé par ReferralCodeScreen) — code saisi accepté par le serveur (`ReferralRedeemed`). Aucune propriété, jamais le code. Rien en dehors de l'inscription (feuille du profil) |
| `referral_signup_rejected` | ReferralBloc._onRedeemRequested (`fromSignup: true`) — code refusé (`ReferralRedeemError`). Propriété `error_code` (`referral-code-not-found`, `already-referred`, `self-referral`, `OFFLINE`…, sinon `unknown`). Jamais le code |
| `referral_signup_skipped` | ReferralCodeScreen — « Passer » touché. Aucune propriété |
| `onboarding_step_completed` | CountryOnboardingCubit.select() — pays enregistré, `step` vaut toujours `'country'` |
| `first_steps_choice` | FirstStepsScreen._track — écran `/first-steps`, émis depuis l'écran (choix de navigation sans état métier). Propriété `choice` : `send`/`travel`/`browse`/`later` (écran sans intention : `send` et `travel` déclarent l'intention, `browse` et `later` passent à l'accueil, sans relance : l'accueil ne pose plus la question d'intention) ou, une fois l'intention connue (écran personnalisé), `see_trips`/`open_trip`/`publish_parcel`/`create_alert`/`publish_trip`/`open_package`/`later` ; `variant` (écran personnalisé seulement) : `sender_full`/`sender_empty`/`traveler_full`/`traveler_empty`/`both_full`/`both_empty` |
| `intent_declared` | IntentCubit.submit — intention enregistrée, depuis l'écran des premiers pas (`source: SIGNUP`) ou Réglages › « Ce que je fais sur Yadony » (`SETTINGS`) ; l'accueil n'ouvre plus de feuille d'intention. Propriétés : `intent` (`SENDER`/`TRAVELER`/`BOTH`), `destination_country` (code pays ; `OTHER` seulement si « Autre » est choisi explicitement ; absente quand aucune destination n'est donnée, cas courant des premiers pas), `source` |
| `first_action_card_tapped` | FirstActionCard — carte épinglée de l'accueil (KYC vérifié, aucune première action). Propriété `variant` (mêmes valeurs que `first_steps_choice.variant`, plus `unknown`) |
| `success_screen_tertiary_tapped` | DonySuccessScreen — action tertiaire (ex. « Partager mon affiche » après la publication d'un trajet) ou action supplémentaire (`extraActions`, ex. « Configurer mes paiements »). Propriétés `context` et, pour une action supplémentaire, `position` (à partir de 2). La publication d'un trajet envoie `context: trip_published_v2` depuis que « Voir les colis pour ce trajet » est le bouton principal (`trip_published` reste celui de la modification) |
| `login_success` | AuthBloc (check / phone / social / email) |
| `login_failed` | AuthBloc._onCheckRequested() |
| `guest_session_started` | AuthBloc._onGuestSessionRequested() — session Firebase anonyme ouverte avec succès depuis « Parcourir sans compte » |
| `guest_session_failed` | AuthBloc._onGuestSessionRequested() — échec de l'ouverture (hors ligne, Firebase indisponible), propriété `reason` (code Firebase ou `unknown`) |
| `guest_data_claimed` | AuthBloc._claimGuestData() — favoris posés en session visiteur rattachés au compte (`POST /auth/guest/claim` accepté), aussi bien à l'inscription qu'à la connexion à un compte existant (téléphone, e-mail, Google, Apple). Sortie de l'entonnoir invité |
| `guest_data_claim_failed` | AuthBloc._claimGuestData() — rattachement refusé ou impossible, propriété `reason` (code métier backend `guest-claim-*` / `user-not-found`, ou `unknown`). L'inscription ou la connexion aboutit malgré tout : le visiteur perd ses favoris, jamais son compte. Doublé d'un `AppLog.warn` car l'analytics se tait si le consentement est refusé |
| `phone_attach_failed` | AuthBloc._onAddPhoneFromProfileRequested — rattachement d'un numéro refusé ou impossible depuis Profil › Modifier le profil › Téléphone (`POST /auth/sms-otp/attach`), propriété `error_code` (code métier du back : `phone-already-exists` numéro déjà pris par un autre compte, `phone-pending-deletion` compte en cours de suppression, `phone-otp-invalid`…, ou `unknown`). Pour ces deux premiers codes, l'écran affiche un bandeau avec « Contacter le support » (YADONY-FLUTTER-PROD-Y). Jamais le numéro |
| `phone_declared` | AuthBloc._onPhoneDeclared — numéro enregistré sans code SMS (`POST /auth/sms-otp/declare`), offert seulement quand le SMS est bloqué pour le pays du numéro. Aucune propriété, jamais le numéro |
| `phone_declare_failed` | AuthBloc._onPhoneDeclared — enregistrement sans SMS refusé ou impossible, propriété `error_code` (`phone-declare-not-allowed` 409, `phone-already-set`, `declared-phone-unavailable`, ou `unknown`). Jamais le numéro |
| `kyc_started` | KycBloc._onSessionRequested() |
| `kyc_completed` | KycBloc._onStatusRefreshed() — une fois par instance, et une fois par compte et par appareil (`KycCompletionTracker`, clé Hive par UID) : rouvrir l'écran de statut d'un compte déjà vérifié ne le réémet plus |
| `kyc_failed` | KycBloc._onSessionRequested() — création de la session de vérification impossible. Propriétés `reason` (texte technique), `error_code` (`AppException.code` : `SERVICE_UNAVAILABLE` pour le 503 `session-creation-failed`, `OFFLINE`, `TIMEOUT`…, `unknown` sans code). L'utilisateur voit « La vérification d'identité est momentanément indisponible… » (`kycErrorMessage`), jamais le texte technique |
| `kyc_webview_page_loaded` | KycWebViewScreen — première fin de chargement de la page du fournisseur. Propriétés `provider`, `duration_ms` (ouverture de l'écran → page affichée). Émis depuis l'écran (le BLoC ne voit pas la webview) |
| `kyc_webview_error` | KycWebViewScreen — la page principale du fournisseur ne se charge pas (les sous-ressources sont ignorées). Propriétés `provider`, `error_code`, `description` (message technique, 100 caractères au plus), `duration_ms` |
| `kyc_webview_camera_blocked` | KycWebViewScreen._onCameraBlocked — caméra refusée, une fois par feuille « caméra bloquée ». Propriétés `provider`, `source` : `system` (permission système) / `page` (`NotAllowedError` signalé par la page), `duration_ms` |
| `kyc_webview_closed` | KycWebViewScreen._close — sortie de la webview sans l'avoir terminée (croix ou retour Android), émis avant la feuille de raison. Seule trace d'un abandon : `kyc_failed` ne part que si la création de session échoue, et la sortie relance `AuthCheckRequested`, donc un `login_success` (`method: check`) qui n'est pas une connexion. Propriétés `provider`, `via` (`button`/`system_back`), `duration_ms`, `page_loaded`, `camera_blocked` |
| `kyc_abandon_reason` | KycBloc._onAbandonReasonSubmitted — raison donnée dans la feuille posée à la fermeture de la webview (`kyc_abandon_reason_sheet.dart`, feuille nommée `kyc_abandon_reason`), seulement si la page du fournisseur s'était affichée ; « Passer » ou geste de fermeture n'émet rien. Propriétés `reason` (`NO_DOCUMENT`/`PRIVACY`/`TOO_LONG`/`TECHNICAL`/`LATER`), `duration_ms` (ouverture de l'écran → fermeture). La raison part aussi au back (`POST /kyc/abandon-reason`, audit `KYC_ABANDON_REASON`, visible dans la fiche KYC de l'admin) |
| `kyc_webview_file_selected` | KycWebViewScreen._pickFile — « Importer une photo » de la page du fournisseur, Android seulement (`setOnShowFileSelector`, sélecteur ouvert par `DonyMediaService`). Propriétés `provider`, `source` (`gallery`/`camera`), `outcome` (`selected`/`cancelled`/`rejected`/`error`), `duration_ms`. Jamais le chemin ni le nom du fichier |
| `announcement_created` | AnnouncementBloc._onCreateRequested() — propriété `from_ai` (bool) : formulaire rempli par « Créer avec l'IA » (ancien formulaire, ou écran 1 du parcours en neuf écrans : `TripWizardData.fromAi`, gardé dans le brouillon local). `flow: wizard` quand le trajet est publié (ou enregistré en brouillon serveur) depuis le parcours « Publier un trajet » en neuf écrans (`buildWizardCreateRequest`) ; absente pour l'ancien formulaire, dont la mesure est inchangée (analytics seulement, rien de plus dans la requête). Trajet de société seulement (clés absentes sinon, la mesure d'un trajet ordinaire est inchangée) : `departure_store` / `arrival_store` (`true` : magasin choisi dans « Mes magasins »), `with_carrier` (`true` : « Voyageur du trajet » choisi dès la création) |
| `trip_group_created` | AnnouncementBloc._onTripCreateRequested() — voyage à plusieurs étapes (FLUTTER-4D), `leg_count`, `corridor` (villes), `is_draft`, `currency_count` (devises distinctes, chaque étape a la sienne, FLUTTER-HP), `from_ai` (bool, première étape remplie par « Créer avec l'IA ») |
| `form_draft_saved` | FormDraftCubit.save — saisie d'un formulaire de publication (trajet ou demande d'envoi) gardée en brouillon local, chiffré sur l'appareil, à n'importe quelle étape (propriétés `kind` : `trip`/`package_request`, `step` : 0 à 2 pour l'ancien formulaire, 0 à 8 pour le parcours « Publier un trajet » en neuf écrans (`CreateTripWizardScreen`, index de l'écran : 0 trajet, 1 départ, 2 adresse de départ, 3 adresse d'arrivée, 4 kilos, 5 prix au kilo, 6 prix par article, 7 contenu, 8 récapitulatif ; brouillon marqué `wizard` et `wizardVersion: 2`, relu par `importLocalDraft`, la feuille des brouillons affiche « étape n sur 9 ». Un brouillon enregistré avant le 13/12/2026 par le parcours en six écrans (sans `wizardVersion`, index 0 à 5) est converti à la lecture, `TripFormDraft.legacyWizardStepMapping` : 0→0, 1→1, 2→2, 3→4, 4→7, 5→8 ; les mesures antérieures gardent l'ancien index), `source` : `exit_dialog` dialogue de sortie / `app_bar` bouton « Brouillon » / `kyc_gate` publication arrêtée par la vérification d'identité, saisie gardée avant d'ouvrir la feuille « Dernière étape », marquée `kycGate` dans le brouillon). Non émis si le trousseau refuse l'écriture. Jamais le contenu |
| `form_draft_discarded` | FormDraftCubit.discard — « Quitter sans enregistrer » du dialogue de sortie (ancien formulaire ou parcours en neuf écrans) : la saisie et tout brouillon local de ce formulaire sont effacés (propriétés `kind`, `source: exit_dialog`) |
| `publish_commitment_accepted` | PublishGateCubit.accept — case « J'ai lu et j'ai pris connaissance de mes engagements » cochée puis « Continuer » sur l'écran des engagements (`/trips/publish-intro`, `/parcels/send-intro`), acceptation enregistrée par le serveur (`PUT /auth/me/publish-commitments`, preuve dans `audit_log`). Une fois par rôle et par version du texte (propriété `role` : `traveler`/`sender`) |
| `publish_commitments_list_read` | PublishGateCubit.markListRead — liste des 15 engagements (écran `/trips/publish-intro` ou `/parcels/send-intro`, trois blocs tirés des CGU) lue jusqu'en bas, ou tenant sur un seul écran : la case « J'ai lu… » se débloque (elle reste verrouillée, avec « Faites défiler jusqu'en bas », tant que ce n'est pas fait). Une fois par affichage de l'écran. Propriété `role` (`traveler`/`sender`). Mesure combien de personnes vont au bout avant de cocher ; l'écran ne montre plus le rappel « Activez les paiements par carte » (remplacé par « Aucune carte à enregistrer pour publier » / « Rien à payer pour publier ») |
| `publish_kyc_gate_shown` | PublishKycGateCubit.open — « Publier » touché (aperçu du trajet, aperçu de la demande d'envoi) avec une identité non vérifiée, après relecture du serveur : la saisie est gardée en brouillon local (`form_draft_saved`, `source: kyc_gate`) puis la feuille `publish/kyc-gate` s'ouvre (« Dernière étape : vérifiez votre identité », ou « Vérification en cours » pour un statut PENDING). L'écran des engagements ne bloque plus sur l'identité. Émis aussi par `CreateBidScreen._openKycGate` (`role: sender_bid`) : bouton final du formulaire « Faire une demande » ou « Proposer un prix » (envoyer, bloquer et payer, confirmer en espèces ou en mobile money, envoyer la proposition) touché sur le trajet d'un voyageur qui exige un profil vérifié (`acceptsUnverified` faux, réglage « profils vérifiés uniquement »), identité non vérifiée après relecture du serveur, ou 403 `contact-kyc-required` du serveur ; le formulaire s'ouvre désormais sans vérification et reste ouvert sous la feuille `bid/kyc-gate` (« Votre demande est prête… », pas de brouillon local ni de `form_draft_saved`). Propriétés `role` (`traveler`/`sender`/`sender_bid`), `kyc_status` (`not_started`/`pending`/`rejected`…) |
| `publish_kyc_gate_verify_tapped` | PublishKycGateCubit.verifyTapped — « Vérifier mon identité » (ou « Voir ma vérification » en PENDING) touché dans cette feuille. Propriété `role`. Une vérification réussie ramène à `/trips/publish-intro?resume=kyc` ou `/parcels/send-intro?resume=kyc`, qui rouvre directement le formulaire rempli. Pour `sender_bid`, la vérification s'ouvre par-dessus le formulaire (`/kyc/verify?back=1` : la page du fournisseur et l'écran de statut se referment par `pop`), et son retour vérifié relance l'envoi sans ressaisie |
| `publish_kyc_gate_resumed` | PublishKycGateCubit.publicationSucceeded — publication réussie (jamais un brouillon serveur ni une modification) d'un formulaire arrêté par la vérification : feuille ouverte sur ce formulaire, ou brouillon local marqué `kycGate` repris. Une fois par formulaire. Pour `sender_bid` : demande créée (`BidCreated`, espèces ou mobile money), paiement carte prêt (`BidCheckoutReady`, la demande existe côté serveur) ou proposition de prix envoyée, après un arrêt par la feuille. Propriété `role` |
| `publish_drafts_sheet_shown` | PublishGateCubit — feuille « Terminer ou créer » ouverte avant le formulaire de publication, quand il reste des brouillons ou, pour un trajet, des modèles (propriétés `role`, `local` : brouillon local présent, `server_count` : lignes de brouillons serveur proposées, 5 au plus, une série de brouillons comptant pour une ligne, `template_count` : modèles de trajet proposés) |
| `publish_draft_chosen` | PublishGateCubit.trackChoice — choix dans cette feuille (propriétés `role`, `choice` : `local` reprendre la saisie locale / `server` ouvrir un brouillon serveur / `series` ligne groupant les brouillons d'une même série, ouvre « Mes trajets » filtré sur les brouillons / `template` partir d'un modèle de trajet, formulaire prérempli sans les dates / `new` formulaire vide / `dismissed` feuille fermée ; pour `local`, `step` (dans la numérotation actuelle du formulaire : un brouillon du parcours en six écrans est converti, `TripFormDraft.resumeStepOf`) et `age_days`) |
| `trip_series_opened` | TripSeriesCubit.trackOpened — « Rendre ce trajet récurrent » touché sur l'écran de succès d'un trajet direct tout juste publié, ou entrée du même nom du menu ⋮ de l'écran du trajet (`showTripOwnerOptionsSheet`, trajet direct ACTIVE ou COMPLETED) : calendrier ouvert (feuille nommée `trip-series/calendar` ; l'offre de modèle qui suit, ou celle de l'entrée « Enregistrer en modèle », est nommée `trip-series/template`). Aucune propriété |
| `trip_series_created` | TripSeriesCubit.submit — série créée par le serveur (`POST /announcements/{id}/series`, yadony-back #525), au moins une date acceptée (propriétés `count` : trajets créés, `failed` : dates refusées, `draft` : brouillons plutôt que publiés). Émis aussi quand le calendrier ouvert depuis le menu ⋮ de l'écran du trajet a été fermé pendant l'envoi : le cubit n'est fermé qu'une fois la réponse reçue. Jamais les villes ni les dates. Émis aussi pour la série partie d'elle-même depuis la carte de l'écran de succès quand la récurrence a été choisie à l'étape 1 du formulaire (`TripSeriesCubit.submitDates`, `draft: false`) |
| `trip_series_template_saved` | TripSeriesCubit.saveTemplate — « Enregistrer le modèle » après une série, ou depuis l'entrée « Enregistrer en modèle » du menu ⋮ de l'écran du trajet (trajet ACTIVE ou COMPLETED, feuille du modèle seule, sans `trip_series_opened`) : le trajet devient un modèle de trajet (`POST /trip-templates`). Aucune propriété, jamais le nom saisi |
| `trip_recurrence_toggled` | TripRecurrenceCubit.setEnabled — interrupteur « Vous faites ce trajet souvent ? » de l'étape 1 de la création d'un trajet direct (carte `TripRecurrenceCard`, en bas de l'étape, jamais en modification, en trajet dédié ni pour un voyage en plusieurs étapes, où elle est remplacée par une explication). Propriété `enabled`. Allumée, la série est créée après la publication réussie (`trip_series_created`) |
| `trip_recurrence_frequency_chosen` | TripRecurrenceCubit.chooseFrequency — puce de rythme de la même carte. Propriété `frequency` : `weekly` (4 dates après le départ), `biweekly` (3), `monthly` (3, même jour du mois, ramené au dernier jour d'un mois court). Dates bornées au plafond du back (12) et à la fenêtre du calendrier de série (12 mois) |
| `trip_recurrence_dates_customized` | TripRecurrenceCubit.toggleDate — un jour ajouté ou retiré dans le calendrier « Choisir les dates » (feuille nommée `trip-create/recurrence-dates`), une fois par ouverture. Aucune propriété, jamais les dates |
| `trip_step_blocked_missing_fields` | TripMissingFieldsCubit.tryContinue — « Continuer » touché aux étapes 1 (Trajet) ou 2 (Lieux et capacité) de la création ou de la modification d'un trajet avec des champs obligatoires vides : l'étape ne change pas, bandeau en tête, champs marqués, pastilles au-dessus du bouton, défilement vers le premier. Propriétés `step` (0 Trajet, 1 Lieux et capacité, comme `form_draft_saved`), `count`, `fields` (noms techniques : `departureCity`, `arrivalCity`, `departureDate`, `departureTime`, `transportMode`, `handoverDeadline` (absente ou postérieure au départ), `pickupAddress`, `deliveryAddress`). Jamais de valeur saisie. Le parcours en neuf écrans (`TripWizardCubit.next`) l'émet aussi, avec `step` 1 à 5 (numéro de l'écran, pas l'index de l'ancien formulaire ; seuls les écrans 1 à 5 ont des champs obligatoires, les écrans 6 à 8 ne bloquent jamais et le moyen de paiement du récapitulatif part en `trip_publish_blocked_payment`), `flow: wizard` en plus, et `fields` pris dans `TripWizardField` (`departureCity`, `arrivalCity` (écran 1), `departureDate`, `departureTime`, `handoverDeadline` (écran 2 : date limite de remise postérieure au départ, jamais absente), `pickupAddress` (écran 3), `deliveryAddress` (écran 4), `availableKg` (écran 5)). Avant le 13/12/2026 (six écrans), `step` 3 portait les deux adresses et 4 les kilos |
| `trip_missing_field_chip_tapped` | TripMissingFieldsCubit.chipTapped — pastille d'un champ manquant touchée (« Il manque N champs : »), l'écran défile jusqu'au champ. Propriété `field` (mêmes noms techniques) |
| `trip_create_started` | `TripWizardCubit.opened` — parcours « Publier un trajet » en neuf écrans (`CreateTripWizardScreen`) ouvert, émis une fois par l'écran à la première image (`addPostFrameCallback`), avec la propriété `flow: wizard` qui le sépare de l'ancien formulaire (qui l'émet sans propriété). Jamais de saisie |
| `trip_create_step_viewed` | TripWizardCubit — écran du parcours « Publier un trajet » affiché : à l'ouverture (`opened`), puis à chaque changement d'écran (`next`, `previous`, `goTo`, `declineItemPrices`, `skipContent`, `restore`). Propriétés `step` (1 à 9 : 1 trajet, 2 départ, 3 adresse de départ « Où vous remet-on les colis ? », 4 adresse d'arrivée « Où récupère-t-on les colis ? » et modalités de remise, 5 kilos, 6 prix au kilo et propositions de prix, 7 prix par article (facultatif), 8 contenu, 9 récapitulatif), `company` (compte société), `gp_pro`, `flow: wizard`. Avant le 13/12/2026 : `step` 1 à 6 (trajet, départ, lieux, kilos et prix, contenu, récapitulatif), sans `flow`. Jamais de saisie |
| `trip_create_step_skipped` | TripWizardCubit — écran facultatif passé : `declineItemPrices`, « Non, c'est bon comme ça » de l'écran 7 (prix par article : ils sont écartés, avec `trip_item_prices_toggled` s'ils étaient inclus), `step` 7 ; `skipContent`, « Passer » de l'écran 8 (contenus acceptés et refusés), `step` 8. Propriétés `step`, `flow: wizard`. Avant le 13/12/2026 : seulement « Passer », `step` 5, sans `flow` |
| (feuille de confirmation de la publication, parcours en neuf écrans) | `showTripPublishConfirmSheet` (`create_trip_wizard/steps/summary_step.dart`, `analyticsName: 'trip-create/publish-confirm'` → `$screen` `/sheet/trip-create/publish-confirm`), ouverte par « Publier le trajet » de la barre du bas du récapitulatif (écran 9, à côté de « Précédent ») : résumé complet de la saisie (trajet, départ, lieux, kilos et prix, prix par article, contenu, moyens de paiement), un crayon par ligne qui ferme la feuille et ramène à son écran (`TripWizardCubit.goTo`, mesuré par `trip_create_step_viewed`), puis « Publier mon trajet » et « Enregistrer en brouillon » empilés dans le pied. Aucun événement propre : le choix part dans `TripWizardPublisher.publish` avec le contexte du parcours, mesuré comme avant (`announcement_created` avec `flow: wizard`, `trip_publish_blocked_payment`, `publish_kyc_gate_*`, limites). L'écran 9 lui-même ne montre plus les tuiles du résumé, seulement les moyens de paiement, la somme (« Si tous vos kilos partent, vous recevez … »), la devise et les étapes ajoutées |
| `trip_address_option_chosen` | `TripAddressSuggestionsCubit.chosen`, appelé par les écrans 3 (« Où vous remet-on les colis ? », `PlacesStep` côté `pickup`) et 4 (« Où récupère-t-on les colis ? », côté `delivery`) du parcours « Publier un trajet » quand le voyageur choisit une adresse : carte touchée (adresse déjà utilisée, adresse enregistrée, magasin de la société), « Ma position » ou résultat de la recherche en ligne. Propriétés `side` (`pickup` / `delivery`) et `source` (`recent` / `saved` / `position` / `search` / `store`). Rien pour la carte choisie d'office à l'ouverture de l'écran ni pour une carte déjà choisie retouchée ; un magasin touché émet aussi `trip_store_chosen`. Jamais l'adresse |
| `trip_wizard_variant_assigned` | `TripWizardExperimentCubit.freeze` — groupe du test A/B « Publier un trajet en étapes » (flag PostHog multivarié `creation-trajet-etapes`, variantes `control` / `test`), émis une fois par session, à la première ouverture de `/trips/create` en création simple, avec la variante alors gelée pour la session (et écrite dans Hive `trip_wizard_experiment_v1`). Avant ce gel, le flag est relu à chaque rechargement des flags (`FeatureFlagsService.reloaded`, émis après l'identification PostHog) : la variante du visiteur anonyme lue à la connexion n'est jamais figée. Rien n'est émis pour le secours Hive, ni quand le flag est absent ou booléen (l'ouverture suit alors le secours ou `control`, le gel attend l'ouverture suivante). Propriété `variant`. Le routeur (`/trips/create`) ouvre `CreateTripWizardScreen` pour `test` en création simple seulement (`shouldUseTripWizard`, `create_trip_wizard/trip_wizard_route.dart` ; jamais modification, trajet verrouillé, négociation) ; le cubit est chargé à la connexion (`app.dart`) et remis à zéro à la déconnexion (gel compris). Arrêt d'urgence : flag à 100 % `control` (effet au lancement suivant pour une session déjà gelée) |
| `trip_hidden` | AnnouncementBloc._onHideRequested — « Cacher le trajet » du menu ⋮ de l'écran du trajet (`tripMenuEntriesFor`, `TripMenuEntry.hide`) confirmé : le trajet ACTIVE ou FULL avec colis ou demandes quitte la recherche sans changer de statut (`POST /announcements/{id}/hide`, yadony-back). Émis au succès seulement. Aucune propriété |
| `trip_shown` | AnnouncementBloc._onShowRequested — « Afficher le trajet » (`TripMenuEntry.show`, trajet caché `hidden`) confirmé : le trajet réapparaît dans la recherche (`POST /announcements/{id}/show`). Émis au succès seulement. Aucune propriété |
| `trip_leg_added` | TripLegsCubit.add() — étape ajoutée au formulaire, `leg_count` |
| `announcement_viewed` | `recordTripView` (`trip_view_recording.dart`), appelé à l'ouverture de la feuille trajet expéditeur (`showTravelerAnnouncementSheet`) par toute personne autre que le voyageur, invités compris (propriétés `announcement_id`, `corridor`). Le même appel signale la vue au back (`POST /announcements/{id}/views`) pour un compte connecté uniquement |
| `trip_owner_detail_opened` | TripOwnerDetailScreen._evaluateViewer — émis quand le viewer est confirmé propriétaire (annonce chargée + auth résolue), une fois par écran (propriété `status`). Un visiteur non propriétaire (deep link d'affiche partagée) est basculé vers la sheet expéditeur sans émettre l'événement. L'écran est en tableau de bord (`TripOwnerBody` : billet avec la pastille orange « À traiter · N », carte de statut, « À traiter » rangé en « Prochaine action » (`TripTodoSection` : grosse carte de l'action la plus urgente, la carte de réponse directe « Demande 1 sur N » quand ce sont les demandes, puis la file des trois suivantes et « + N autres à traiter » qui ouvre toute la liste), la ligne Colis (`TripParcelsLine` : avatars, « N colis · gain estimé », résumé, « N attendent votre geste » en orange, ouvre le sheet « Colis »), « Votre trajet » dont la tuile « Affiche » porte l'audience du trajet en sous-titre), avec un pied collant (`TripOwnerStickyBar`, son bouton principal suit l'action la plus urgente qui peut le porter : une urgente, ou « Arrivé à destination », « Je pars », « Valider la remise », « Prévenir les destinataires », les instructions de retrait, « Publier » ; jamais « Ajouter la carte », « Noter » ni le destinataire refusé, `tripFooterTodo`) et un menu ⋮ (`TripOwnerOptionsButton`) ; ces surfaces n'émettent rien de plus que les événements de leurs lignes, tuiles et feuilles. Accepter ou refuser une demande depuis l'écran (carte directe, sheet des demandes) passe par `TripBidAnswerScope` et les blocs habituels : `bid_accepted` (`BidAcceptanceBloc`), `bid_rejected` (`BidBloc`), `payment_*` de la commission, aucun événement propre |
| `trip_audience_loaded` | TripAudienceCubit.load — audience du trajet chargée sur l'écran propriétaire (`GET /announcements/{id}/insights`), par `TripAudienceLoader` du corps, pour le seul propriétaire confirmé, seulement sur un trajet ACTIVE (la tuile « Affiche » est son seul affichage) ; montrée en sous-titre de la tuile « Affiche » et dans son sheet, propriétés `unique_viewers` (personnes distinctes dans l'app), `share_views` (vues de la page web de l'affiche) et `likes` (nombre de personnes qui ont aimé le trajet, `likeCount` de l'audience, aucune identité). Non émis en cas d'échec ou sur un back sans la route |
| `trip_parcels_viewed` | Sheet « Colis » de l'écran du trajet vu par son voyageur (`openTripActivitySheet`, `trip_owner/trip_activity_sheets.dart`, ouvert par la ligne Colis du corps, `TripParcelsLine`), seul émetteur depuis que la carte « Colis dans le trajet » a quitté le corps : une fois par ouverture du sheet, dès que la liste est connue (une relecture pendant l'ouverture ne réémet pas ; une liste en échec puis rechargée par « Réessayer » émet à son arrivée). Propriété `count` : total des colis embarqués (`isAcceptedTabBid`) plus les colis hors Yadony du trajet quand leur liste est lue (la mesure attend la fin de leur lecture) |
| `trip_parcels_filtered` | Sheet « Colis » de l'écran du trajet (`openTripActivitySheet`) — puce de filtre par statut touchée (puces affichées dès deux statuts). Propriété `status` : statut du colis (`ACCEPTED`, `IN_TRANSIT`…), `EXTERNAL` pour la puce « Hors Yadony » (colis hors Yadony du trajet), `all` pour « Tous ». Les puces se combinent avec la recherche (elles comptent les colis trouvés) |
| `trip_parcels_searched` | Sheet « Colis » de l'écran du trajet (`openTripActivitySheet`, `_ParcelsContent`) — recherche d'un colis dans le champ au-dessus des puces (filtrage local, sans requête : nom de l'expéditeur, nom du destinataire sauf en refus, numéro de suivi seulement à partir de la remise, `tripParcelMatches` de `trip_owner/trip_parcels_search.dart`). Émis après 800 ms sans frappe (`kTripParcelsSearchLogDelay`), texte non vide, une fois par terme stabilisé (casse, accents et espaces de bord ignorés ; le même terme n'est remesuré qu'après avoir vidé le champ ; rien si le sheet est fermé avant la pause). Propriétés `matches` (colis trouvés, avant le filtre par statut) et `total` (colis embarqués), colis hors Yadony compris (recherchés par destinataire, expéditeur et numéro, `externalParcelMatches`). Jamais le texte saisi, un nom ni un numéro. Émis depuis le widget, comme `trip_parcels_filtered` |
| `external_parcel_action` | TripExternalParcelsCubit.act — geste du voyageur sur un colis hors Yadony accepté par le serveur : « J'ai livré » d'une carte arrivée de la feuille « Colis dans le trajet » `trip_activity_sheets.dart` ou de la liste « Colis » `BidListScreen` (`POST /external-parcels/{id}/deliver`), ou de « Mon trajet » du voyageur d'équipe (`CarrierTripDetailScreen`, mêmes cartes et même feuille de détail), et, depuis la feuille de détail du colis (`openExternalParcelOwnerDetail`, ouverte en touchant la carte), « Rendu à l'expéditeur » (`return`, colis enregistré, remis ou arrivé) et « Annuler le colis » (`cancel`, colis enregistré ou remis, trajet ACTIVE ou FULL ; le back rend les kilos), chacun après une confirmation, puis le trajet est relu. Propriété `action` : `handover`/`arrive`/`deliver`/`return`/`cancel`. Jamais le nom, le téléphone ni le numéro DON. Le cubit n'est lu que si la fiche du trajet porte `externalParcelCount` (`tripExternalParcelsOn`) |
| `external_parcel_action_failed` | TripExternalParcelsCubit.act — geste refusé ou impossible (409 `external-parcel-invalid-transition` : la liste est relue et le message « Colis déjà mis à jour » s'affiche ; hors ligne, etc.). Propriétés `action`, `error_code` (`AppException.code`, `unknown` sans code) |
| `external_parcel_created` | ExternalParcelFormCubit.submit — colis hors Yadony enregistré par le voyageur depuis le formulaire « Nouveau colis » (`/announcements/:id/external-parcels/new`, ouvert par « Ajouter un colis » de l'écran du trajet, `POST /announcements/{id}/external-parcels` accepté ; la feuille de partage `external-parcel/share` s'ouvre aussitôt, `external_parcel_shared` ; à sa fermeture l'écran se ferme sur `pop(true)` et le trajet se relit). Propriété `weight_bucket` : tranche de poids (`<5`, `5-10`, `10-20`, `20+`). Jamais le poids exact, un nom, un téléphone ni le numéro DON |
| `external_parcel_create_failed` | ExternalParcelFormCubit — enregistrement impossible. Propriétés `error_code` (`AppException.code`, `unknown` sans code : `weight-exceeds-capacity` avec la place restante sous le poids, `invalid-phone`, `invalid-content-category`, `invalid-photo-key`, `external-parcel-trip-not-eligible`, `external-parcel-trip-limit`, `feature-disabled`…) et `stage` : `photo` (envoi de la photo, `POST /external-parcels/photos`) ou `create` (création du colis). La saisie est gardée ; les champs manquants, eux, ne partent jamais au serveur et ne sont pas mesurés |
| `external_parcel_shared` | ExternalParcelShareCubit.shared — geste de la feuille « Prévenir l'expéditeur » / « Prévenir le destinataire » (`openExternalParcelShare`, `external_parcel_share_sheet.dart`, feuille nommée `external-parcel/share`) réussi : l'app cible s'est ouverte, ou le lien est copié. Ouverte juste après l'enregistrement d'un colis (`ExternalParcelFormScreen`) ou par « Prévenir » d'une carte de colis arrivé (feuille « Colis » du trajet `TripOwnerBody`, liste `BidListScreen`). Yadony n'envoie rien : les gestes partent du téléphone du voyageur. Propriétés `channel` : `whatsapp` (conversation `wa.me` avec le numéro), `whatsapp_share` (numéro non international : WhatsApp sans conversation), `sms` (application SMS du téléphone, `sms:`), `copy` (lien de suivi copié) ; `moment` : `creation` (après l'enregistrement) / `arrival` (colis arrivé). Rien n'est émis quand l'app cible ne s'ouvre pas (snack « Impossible d'ouvrir l'app »). Jamais le numéro, le nom ni le texte du message |
| `external_parcel_list_failed` | MyExternalParcelsCubit.load — lecture de « Mes colis hors Yadony » (`GET /me/external-parcels`) en échec, pour l'expéditeur ou le destinataire rattaché. Propriété `error_code` (`AppException.code`, `unknown` sans code). Jamais émis sur un 404 (`feature-disabled` ou back sans le lot : état « indisponible », silencieux, Mes colis garde son rendu d'avant) ; un échec n'affiche aucun message non plus (la dernière liste reste) |
| `external_parcel_detail_opened` | `openExternalParcelDetail` (feuille `external-parcel/detail`, ouverte en touchant la carte d'un colis hors Yadony dans Mes colis ; `MyExternalParcelsCubit.trackDetailOpened`) — vue d'intention émise à l'ouverture. Propriétés `role` (`sender`/`recipient`) et `status` (`AT_DEPARTURE_STORE`/`WITH_TRAVELER`/`ARRIVED`/`DELIVERED`/`RETURNED`/`CANCELLED`, vide pour un statut inconnu). Jamais le nom, le numéro DON ni les villes |
| `external_parcel_tracking_opened` | `openExternalParcelDetail` — « Ouvrir le suivi » touché (`MyExternalParcelsCubit.trackTrackingOpened`) : la page de suivi s'ouvre dans le navigateur externe (`ExternalUrlLauncher`). Propriétés `role` et `opened` (faux : le navigateur ne s'est pas ouvert, message « Impossible d'ouvrir le suivi »). Jamais le lien |
| `external_parcel_claimed` | ExternalParcelClaimCubit — colis hors Yadony rattaché au compte (`POST /me/external-parcels/claim` accepté) : rattachement tenté tout de suite (sans proposition ni bouton) quand la recherche de Suivi › Suivre un colis répond 404 pour un numéro `DON-…` (`claimNumber`), ou lien de suivi ouvert (`claimToken`). Mes colis est relu aussitôt (`EnvoisRefreshNotifier`). Propriété `via` : `number` / `link`. Jamais le numéro DON ni le jeton |
| `external_parcel_claim_failed` | ExternalParcelClaimCubit — rattachement refusé ou impossible. Propriétés `error_code` (`external-parcel-not-yours` : 403 de tous les refus, le serveur ne dit jamais si le numéro existe ; `RATE_LIMITED` : 429 ; `feature-disabled` : 404, fonction éteinte ; sinon `AppException.code`, `unknown` sans code) et `via` (`number` / `link`). Jamais le numéro DON ni le jeton |
| `external_parcel_link_opened` | `handleExternalParcelDeepLink` (`lib/app/external_parcel_deep_link.dart`, appelé par `app.dart` après les invitations d'équipe) — lien de suivi d'un colis hors Yadony ouvert dans l'app : `yadony://external-parcel?token=` (bouton « Ouvrir dans Yadony » de la page publique, seule entrée déclarée au système) ou `https://yadony.com/c/{jeton}` (`www.` accepté ; reconnu par l'app mais volontairement **pas** déclaré en App Link vérifié ni dans l'AASA : l'app s'ouvrirait sur chaque lien de suivi, y compris pour un destinataire dont le téléphone ne correspond pas, qui ne verrait plus la page publique ; la règle `_redirects` `/c/*` vers le back reste côté yadony-web). Le jeton (1 à 64 caractères base64url ; le serveur émet 43 caractères) est gardé 7 jours dans `PendingExternalClaimStore` (SharedPreferences), jamais dans une route : l'onglet s'ouvre sur `/tracking?mode=suivre` (par `go`, retenu par la porte des liens pendant la connexion, le PIN ou l'inscription) et Suivi consomme le jeton une seule fois (`ExternalParcelClaimCubit.claimToken`, mesuré par `external_parcel_claimed` / `external_parcel_claim_failed` avec `via: link`) : à l'ouverture, quand le lien arrive pendant que Suivi est ouvert (le store prévient, et un écran resté en mode Valider est forcé en Suivre sans `suivi_mode_changed`), au retour sur l'onglet, ou au passage en mode Suivre. Un visiteur sur une page publique (`/home`) dont le `go` est renvoyé vers la connexion retrouve Suivre après sa connexion (`ExternalClaimSessionWatcher`, `shouldResumeExternalClaimAfterSignIn`) ; le jeton est effacé à la déconnexion. La route passe par `go` (`isDeepLinkTabRoute`, `deep_link_tab_routes.dart`). Propriétés `signed_in`, `valid` (jeton au bon format ; un lien invalide est consommé sans rien ouvrir). Jamais le jeton |
| (écrans du colis hors Yadony) | Cinq écrans, sans événement propre : le formulaire « Nouveau colis » (route `/announcements/:id/external-parcels/new`, `$screen` automatique par le `PosthogObserver`, vue d'intention ; l'envoi donne `external_parcel_created`), la feuille « Prévenir l'expéditeur » / « Prévenir le destinataire » (`analyticsName: 'external-parcel/share'` → `/sheet/external-parcel/share`, geste mesuré par `external_parcel_shared`), la feuille de détail d'un colis de Mes colis (`analyticsName: 'external-parcel/detail'`, doublée de `external_parcel_detail_opened`), la feuille de détail du colis vue du voyageur (`analyticsName: 'external-parcel/owner-detail'`, `openExternalParcelOwnerDetail` : photo, nature, poids, expéditeur et destinataire avec téléphone, numéro, statut ; pied empilé « J'ai livré » / « Prévenir » / « Rendu à l'expéditeur » / « Annuler le colis » selon le statut du colis et celui du trajet ; gestes mesurés par `external_parcel_action`) et l'écran HY8 de la fenêtre des confirmations (`logScreen('confirmations/external-delivery')`, doublé de `pending_confirmation_shown` avec `kind: ask_external_delivery`). La décision de l'écran HY8 part en `pending_confirmation_answered` (`kind: ask_external_delivery`, `answer` : `delivered`/`not_yet`/`returned`). Aucune donnée personnelle : ni nom, ni téléphone, ni numéro DON |
| `tracking_consent_sheet_shown` | TrackingConsentCubit — feuille « Partager l'avancée de votre trajet ? » ouverte (`DonyBottomSheet` `analyticsName: tracking/consent`). Propriété `source` : `accepted_parcel` (acceptation d'un colis, voyageur seulement) / `trip_screen` / `depart` / `settings`. Au plus une fois par installation hors réglages |
| `tracking_consent_answered` | TrackingConsentCubit — réponse au partage de l'avancée du trajet (feuille puis demande du système, ou interrupteur de Réglages › Confidentialité). Propriétés `granted` (bool, vrai seulement si la position du système est aussi accordée ; fermer la feuille ou « Pas maintenant » = faux, mémorisé en Hive `tracking_consent`, vidé à la déconnexion) et `source` |
| `trip_position_sent` | PositionReporterCubit.onResume — position approximative envoyée en silence à la reprise de l'app (et au démarrage à froid) pour au moins un trajet dont la fenêtre de suivi est ouverte (propriété `source` : `resume`). Délai de 15 min après un envoi, 3 min après une tentative sans effet. Jamais de coordonnées |
| `trip_departure_confirmed` | TripDepartCubit.depart — « Je pars » confirmé par le serveur depuis l'écran du trajet (`POST /announcements/{id}/depart`). Propriété `has_position` (bool : une position approximative a été jointe ; refus ou échec du relevé = faux, l'action passe quand même). Jamais de coordonnées |
| `trip_position_skipped` | PositionReporterCubit.onResume — envoi non fait faute de permission ou de position (propriété `reason` : `no_permission`, `no_position`). Les autres cas (pas de session, délai, aucun trajet suivi, rôle voyageur absent) ne sont pas émis |
| `traveler_tracking_card_viewed` | TravelerTrackingCardCubit — contenu de suivi du voyageur affiché dans le sheet de la tuile « Suivi » de la fiche colis (vue expéditeur), à chaque ouverture du sheet (`openSenderTileSheet`), avec la lecture réseau des étapes du colis ; pas de dédoublonnage entre deux ouvertures. Propriétés `status` (`not_activated`, `en_route`, `arrived`, `stale`) et `has_history` (bool). Jamais de ville ni de coordonnées |
| `traveler_tracking_timeline_opened` | `openSenderTileSheet` — bouton « Voir toutes les étapes et photos » du bas du sheet Suivi, quand le contenu de suivi du voyageur existe (propriété `status` : `not_activated`, `en_route`, `arrived`, `stale`, via `TravelerTrackingCardCubit.statusName`). Émis depuis le widget (navigation sans état métier). Sans suivi du voyageur, la frise s'ouvre sans événement |
| `bid_detail_tile_opened` | `openSenderTileSheet` (grille « Votre envoi », vue expéditeur) et `openTravelerTileSheet` (grille « Votre transport », vue voyageur) — tuile de la fiche colis touchée, son bottom sheet s'ouvre. Propriété `tile` : `prevenir`/`suivi`/`lieux`/`colis`/`details` côté expéditeur, `lieux`/`colis`/`details` côté voyageur ; propriété `role` : `sender`/`traveler` ; propriété `source` : côté expéditeur `tile` pour « Votre envoi », `footer` quand le bouton du bas « Envoyer le code à … » (colis remis ou en route) ou « Renvoyer le code à … » (arrivé) ouvre le sheet de la tuile `prevenir` en mode code (rappels à chaque étape du colis, seulement si le code existe et que le message peut partir), `modal` quand un bouton d'un modal d'étape du colis (`PARCEL_SEND_CODE`, `PARCEL_TRACKING`, admin › Modals) ouvre le sheet `prevenir` en mode code ou le sheet `suivi` (mêmes conditions que le bouton du bas) ; côté voyageur (`TileSource`) `tile` (tuile de la grille) ou `menu` (l'entrée « Détails du colis » du menu Options, `showTravelerOptionsSheet`, ouvre la même feuille que la tuile `colis` et émet le même événement). Tuiles de la section « À traiter » de la vue expéditeur (`openSenderTodoSheet`) : `tile` `amendment` (modification du colis à annuler ou à payer ; en commission chez le voyageur, l'expéditeur attend et la carte reste une information) / `reschedule` (trajet reporté, décision ouverte) / `recipient` (destinataire à remplacer), `role: sender`, `source` (`TodoSource`) : `tile` (tuile touchée) ou `link` (notification `?action=amendment` avec une demande ouverte : le sheet de la tuile `amendment` s'ouvre de lui-même, une fois). Tuiles de la section « À traiter » de la vue voyageur (`openTravelerTodoSheet`) : `tile` `supplement` (frais de service du supplément d'un colis payé en espèces à valider, `COMMISSION_PENDING`), `role: traveler`, `source` (`TodoSource`) : `tile` ou `link` (notification `?action=supplement` avec des frais à valider : le sheet s'ouvre de lui-même, une fois). Actions « À traiter » de l'écran du trajet vu par son voyageur (`openTripTodoAction`, `trip_owner/trip_todo_actions.dart`, seul point d'entrée de la grosse carte, de la file, de toute la liste et du pied) : `tile` = nom du type (`TripTodoKind`), `role: trip_owner`, `source` (`TripTodoSource`) : `card` (bouton de la grosse carte, ou lien « Voir les N demandes » de la carte de réponse directe), `list` (ligne de la file ou du sheet « toute la liste », `trip-owner/todo-all`), `footer` (bouton principal du pied collant). Continuité PostHog depuis le 31/10 : `depart` et `addCard` étaient mesurés en `source: tile` (tuiles de l'ancienne section « À traiter ») et le sont désormais en `card`/`list`/`footer` ; `addCard` remplace `tile: card` ; à mapper ensemble dans les tableaux. Gestes : `depart` (« Je pars ») / `addCard` (ajouter la carte à ce trajet ou activer les paiements par carte ; remplace `card`) ouvrent leur sheet (`openTripTodoSheet`, `trip_owner/trip_todo_sheets.dart`, nommés `trip-owner/todo-depart` et `trip-owner/todo-addCard`) ; `requests` ouvre le sheet d'activité des demandes (ci-dessous, `source` `card`/`list`/`footer`) ; `arrive` (feuille « Arrivé à destination »), `notify` (« Prévenir les destinataires »), `instructions` (édition des instructions de retrait) ouvrent leur feuille existante, mesurée ici en plus de ses propres événements ; `publish` n'ouvre rien (événements de la publication) ; les actions par colis `presence` / `scan` / `amendment` / `supplement` / `senderAbsence` / `deliveryNoShowContest` (contester « le voyageur ne livre pas ») / `returnParcel` / `pickupCodeRenewal` (code de retrait à renouveler) / `deliver` / `recipientDeclined` / `rate` ouvrent un sheet qui liste les colis concernés (`openTripTodoParcelsSheet`, `trip_owner/trip_todo_parcels_sheet.dart`, nommé `trip-owner/todo-<type>` : bandeau d'échéance, une ligne par colis vers sa fiche `/bids/:id` relue en silence au retour ; pour `scan`, « Lire le QR du colis » au pied ouvre Suivi › Valider sur le trajet). Tuiles de la grille « Votre trajet » du même écran (`openTripTileSheet`, `trip_owner/trip_tile_sheets.dart`) : `tile` `itinerary` (lieux de remise et date limite de dépôt) / `payments` (moyens et réseaux mobile money acceptés) / `conditions` (contenus acceptés, refusés, note aux expéditeurs) / `poster` (affiche partageable) / `arrival` (instructions de retrait), `role: trip_owner`, `source` (`TileSource`) : `tile` (tuile de la grille) ou `menu` (entrée « Instructions de retrait » du menu ⋮, `showTripOwnerOptionsSheet`, qui ouvre la feuille de la tuile `arrival` ; les autres entrées du menu gardent leurs propres événements). Sheets des demandes et des colis du même écran (`openTripActivitySheet`, `trip_owner/trip_activity_sheets.dart`) : `tile` `requests` (demandes à traiter, Refuser et Accepter sur chaque ligne, ouvert par le lien « Voir les N demandes » de la carte de réponse directe, `source: card`) / `parcels` (ouvert par la ligne Colis du corps, `TripParcelsLine`, `source: tile` : point orange sur les colis qui attendent un geste ; en tête le bloc « Gain estimé » des colis récupérés, espèces comprises, lignes « En ligne », « En espèces », « Total estimé » positives seulement et bloc présent seulement s'il y a un gain, replié avec le résumé des statuts tant que le champ de recherche a le focus ou du texte ; puis tous les colis embarqués, filtrables par statut ; aussi sur un trajet terminé ou annulé qui a des colis, ceux d'un trajet annulé en procédure de retour), `role: trip_owner`, `source` (`TripActivitySource`) : `tile` (ligne Colis), `card` (lien de la carte de réponse directe), `list` (ligne « Demandes à traiter » de la file « À traiter ») ou `footer` (pied collant quand les demandes sont l'action la plus urgente) ; sheets nommés `trip-owner/activity-<tile>`. La valeur `tile: gain` n'est plus émise depuis le 31/10 (case et sheet Gain retirés, le gain est en tête du sheet `parcels`). Ni identifiant ni nom. Émis depuis le widget (navigation sans état métier) |
| `bid_detail_todo_tile_shown` | `TodoTileViewLog.logAll`, appelé au rendu par `SenderDetailBody`, `TravelerDetailBody` et, sur l'écran du trajet vu par son voyageur, par la section « À traiter » (`TripTodoSection`) et le sheet « toute la liste » (`openTripTodoListSheet`), un journal pour l'écran, émis après l'image — tuile de la section « À traiter » de la fiche colis ou action de l'écran du trajet affichée. Écran du trajet (`tripTodoItemShown`, `trip_owner/trip_todo.dart`, file `tripTodoFor`) : une mesure par action visible (grosse carte et trois lignes de la file ; les actions cachées derrière « + N autres » le sont à l'ouverture de toute la liste), `tile` = nom du type (`requests`, `presence`, `scan`, `amendment`, `supplement`, `senderAbsence`, `deliveryNoShowContest`, `returnParcel`, `arrive`, `depart`, `pickupCodeRenewal`, `deliver`, `notify`, `recipientDeclined`, `instructions`, `rate`, `publish`, `addCard` ; `deliveryNoShowContest` et `pickupCodeRenewal` depuis le 01/11 ; `addCard` a remplacé `card` le 31/10 ; `arrive` (« Arrivé à destination ») compte aussi les colis hors Yadony à bord, `withTraveler`, lus du `TripExternalParcelsCubit` quand la fonction est allumée : un trajet IN_PROGRESS qui n'en porte que de tels colis l'obtient, et « Prévenir » ne passe qu'après), `role: trip_owner`, propriétés `status` (statut du trajet) et `count` (actions de ce type : demandes ou colis concernés, 1 pour un geste du trajet) ; dédoublonnée par type et nombre (une action de plus du même type remesure, un rechargement ou un changement de statut du trajet ne remesure rien). Les sheets sont nommés `trip-owner/todo-<type>` (`depart`, `addCard`, actions par colis), `trip-owner/todo-all` (toute la liste), ceux de la grille « Votre trajet » `trip-owner/<tile>`, ceux des demandes et des colis `trip-owner/activity-<tile>` (`requests`, `parcels`). Côté voyageur : tuile `supplement` (frais du supplément à valider), `role: traveler`, dédoublonnée par statut du colis et identifiant du supplément. Côté expéditeur (une demande attend une réponse : modification du colis, trajet reporté, destinataire à remplacer), une fois par colis, tuile et statut du colis pour une même instance d'écran (les relevés périodiques ne la réémettent pas). La clé de dédoublonnage précise la demande : identifiant de la modification ouverte (une demande créée après l'annulation de la précédente est remesurée), identifiant du report (un nouveau report au même statut est remesuré), empreinte du destinataire refusé (nom et numéro hachés, jamais en clair ; le modèle n'a pas d'horodatage du refus, donc un même destinataire qui refuse deux fois au même statut n'est mesuré qu'une fois). Propriétés `tile` (`amendment`/`reschedule`/`recipient` côté expéditeur, `supplement` côté voyageur), `role` (`sender`/`traveler`), `status` (statut du colis). Ni identifiant ni nom. Mesure d'affichage émise depuis le widget, comme `bid_supplement_viewed` |
| `bid_submitted` | BidBloc._onCreateRequested() — propriété `parcel_kind: shopping` en plus pour un achat en ligne (absente pour un colis ordinaire, dont les propriétés sont inchangées). Idem pour `bid_checkout_started` (offre carte, `BidBloc._onCheckoutRequested`), `bid_submit_failed` (`payment_method`, `error_code`) et `trip_negotiation_proposed` |
| `bid_create_step_viewed` | CreateBidWizardCubit — écran du parcours « Faire une demande » en quatre écrans affiché après un changement d'écran (`next`, `previous`, `goTo`). Propriété `step` (1 poids et prix, 2 colis, 3 destinataire et valeur, 4 récapitulatif). Le premier écran à l'ouverture est émis par l'écran lui-même. Jamais de valeur saisie |
| `bid_create_missing_field` | CreateBidWizardCubit.next — « Continuer » refusé faute d'un champ obligatoire, un événement par champ manquant. Propriétés `step` (1 à 4) et `field` (nom de `CreateBidField` : `weight`, `gridItems`, `proposalPrice`, `photo`, `photoUploading`, `content`, `otherContent`, `gridSuggestion`, `recipientAccount`, `recipientName`, `recipientPhone`, `recipientPhoneInvalid`, `parcelValue`, `customs` ; achat en ligne, écran 2 : `merchant`, `deliveryDate`, `cartProof`, et `parcelValue` avec `step` 2). Jamais de valeur saisie |
| `bid_accepted` | BidAcceptanceBloc._handleResponse() |
| `bid_rejected` | BidBloc._onRejectRequested() — refus confirmé par le serveur, depuis la feuille du motif (`RejectReasonSheet`, FLUTTER-AF). Propriétés `bid_id`, `reason` : code de la liste fermée (`NO_CAPACITY`/`CONTENT_NOT_ACCEPTED`/`HANDOVER_NOT_POSSIBLE`/`TRIP_CHANGED`/`OTHER`), jamais un texte saisi |
| `payment_initiated` | PaymentScreen._pay() |
| `payment_succeeded` | PaymentBloc._onPaymentSheetCompleted() (`/payments/pay`) · `confirmBidPaymentSafely` (paiement carte d'une offre, `context: bid`) · PaymentSheetBloc pour le supplément de prix d'un colis payé par carte (`context: bid_supplement`, SupplementPayButton) · MobileMoneyPaymentBloc._emitKnown pour un dépôt mobile money séquestré, une fois par transition (`method: mobile_money`, `context` : `bid` / `negotiation` / `bid_supplement` selon la portée, `provider`, `currency`, `amount_bracket`) · NegotiationBloc._onCheckout() (paiement carte d'une demande négociée, `context: negotiation`, seulement pour un PaymentIntent `pi_…`, jamais pour un accord en espèces) · SupplementCommissionFlow.logCharged (commission du supplément d'un colis payé en espèces prélevée au voyageur, `context: bid_supplement_commission`, `method` : `wallet_balance`/`card`, `currency`, `amount_bracket` de la commission ; une fois, à la création ou après la 3DS / la reprise) |
| `connect_onboarding_link_opened` | ConnectOnboardingBloc._onLinkRequested — lien du formulaire Stripe Connect obtenu |
| `connect_onboarding_completed` | ConnectOnboardingBloc._onPollingRequested — compte de versement actif au retour de Stripe (pas au chargement d'un statut déjà actif) |
| `connect_onboarding_still_pending` | ConnectOnboardingBloc._onPollingRequested — retour de Stripe sans formulaire terminé |
| `connect_onboarding_failed` | ConnectOnboardingBloc — échec (propriétés `stage` : `link`/`status`/`rejected`/`disabled`/`launch`, `reason`) |
| `bank_account_change_link_opened` | BankAccountLinkCubit.request — lien vers l'espace Stripe Express obtenu (`POST /payments/connect/dashboard-link`), bouton « Changer de compte bancaire ». Propriété `source` : `payouts_screen` (« Recevoir mes paiements ») / `bank_payout_sheet` (feuille d'un virement échoué de « Mon argent ») |
| `bank_account_change_link_failed` | BankAccountLinkCubit — lien refusé ou navigateur non ouvert. Propriétés `source`, `reason` (`account_missing` = 404 `stripe-account-missing`, `onboarding_incomplete` = 409 `stripe-onboarding-incomplete`, `unavailable` = back sans la route, `launch`, `error`), `error_code` |
| `payment_failed` | PaymentBloc._onPaymentFailed() · PaymentSheetBloc._fail (feuille de paiement) · MobileMoneyPaymentBloc._emitKnown, une fois par transition (`method: mobile_money`, `context` : `bid` / `negotiation` / `bid_supplement`, `reason` : `declined` avec `error_code` de l'opérateur, ou `expired`). · SupplementCommissionFlow.logFailed (commission du supplément espèces non prélevée, `context: bid_supplement_commission`, `reason` : `insufficient_balance` / `declined` / `authentication_failed` / `card_missing` / `generic`, `error_code`). Propriété `reason` de la feuille : `card_unavailable` / `declined` / `authentication_failed` / `sheet_unavailable` / `method_unavailable` (moyen non activé sur le compte Stripe, ex. PayPal en live : message « Payez par carte », YADONY-FLUTTER-PROD-10) / `generic`. Une feuille Apple Pay / Google Pay refermée en `Canceled` reste `payment_cancelled`, mais part aussi en log Sentry `payment.platform_pay_cancelled` (`duration_ms`, warning au-delà de 8 s : échec probable, YADONY-FLUTTER-PROD-11) |
| `mobile_money_awaiting` | MobileMoneyAwaitingScreen.initState — écran « Payer le colis » (ou « Payer le supplément ») ouvert, quelle que soit l'étape (« Qui paie ? », attente, refus) (propriétés `provider: mobile_money`, `scope` : `bid`/`negotiation`/`bid_supplement`) |
| `mobile_money_payout_account_added` | MobileMoneyAccountBloc._write — compte de versement mobile money ajouté, liste relue (propriétés `provider` : code opérateur pawaPay, `accounts_count` : comptes après l'ajout, absente si la relecture échoue). Jamais le numéro, même masqué |
| `mobile_money_payout_account_number_changed` | MobileMoneyAccountBloc._write — numéro d'un compte de versement remplacé (mêmes propriétés `provider`, `accounts_count`) |
| `mobile_money_payout_account_removed` | MobileMoneyAccountBloc._write — compte de versement retiré (mêmes propriétés `provider`, `accounts_count` : comptes restants) |
| `mobile_money_payout_account_action_failed` | MobileMoneyAccountBloc._write — ajout, changement de numéro ou retrait refusé par le back (propriétés `action` : `added`/`number_changed`/`removed`, `error_code` : `AppException.code`, `unknown` sinon ; ex. `mobile-money-account-locked` quand un colis payé attend encore son versement) |
| `mobile_money_initiated` | MobileMoneyPaymentBloc._initiateAndEmit — dépôt mobile money initié pour le paiement d'un bid, d'un fil de négociation ou du supplément de prix d'un colis, avant confirmation (propriétés `provider`, `wave` : redirection Wave ou non, `chosen` : opérateur choisi par l'expéditeur dans le composant « compte qui paie » de l'étape « Qui paie ? » (faux sans catalogue des pays : opérateur prédit par le back), `scope` : `bid`/`negotiation`/`bid_supplement`) |
| `mobile_money_confirmed` | MobileMoneyPaymentBloc._emitKnown — dépôt mobile money séquestré, une seule fois par transition (propriété `scope` : `bid`/`negotiation`/`bid_supplement`) |
| `mobile_money_failed` | MobileMoneyPaymentBloc — échec d'un paiement mobile money d'un colis, deux émetteurs. `_emitKnown` : dépôt refusé par l'opérateur constaté au sondage ou à la réponse d'`initiate`, une seule fois par transition (propriétés `failure_code`, code opérateur, et `scope` : `bid`/`negotiation`/`bid_supplement`, sans `stage`). `_logCallFailure` : échec d'appel (réseau, 422) avec `failure_code` (code métier, `unknown` sans code), `stage` (`open` ouverture, `initiate` initiation ou renvoi, `poll` premier sondage sans rien d'affiché) et `scope`. Un 422 `mobile-money-deposit-rejected` dont la relecture montre le dépôt refusé affiche l'écran « refus » (motif traduit, « Renvoyer une demande ») et ne part qu'une fois, en `stage: initiate` |
| `qr_scan_success` | TrackingBloc._onScanSubmit() |
| `qr_scan_queued` | TrackingBloc._onScanSubmit() — étape du parcours photo (DEPART/TRANSIT) gardée dans la file hors ligne au lieu d'être envoyée (`ScanSubmitQueued`). Propriétés `scan_type` (étape) et `reason` : `no_network` (aucun réseau au moment du scan) / `network_failure` (réseau affiché, envoi échoué faute de connexion : hors ligne, délai dépassé, API injoignable ; un nouvel essai est programmé). Jamais l'identifiant ni le numéro du colis |
| `suivi_mode_changed` | SuiviCubit.selectMode()/followParcel() — onglet Suivi : l'utilisateur choisit « Valider une étape » ou « Suivre un colis », ou passe en Suivre depuis la feuille d'un colis inconnu (propriété `mode` : `valider`/`suivre`). Non émis pour le mode par défaut ni pour un mode imposé par l'URL (`/tracking?mode=…`) |
| `suivi_segment_changed` | SuiviCubit.selectSegment() — segment « Envois / Réceptions » du mode Suivre touché par l'utilisateur (propriété `segment` : `envois`/`receptions`). Non émis pour le segment par défaut (FLUTTER-GQ) |
| `suivi_trip_changed` | ScanHubCubit.selectTrip() — trajet affiché changé dans l'onglet Suivi (propriété `source` : `picker` pour la feuille « Choisir un trajet », `other_trip` pour « Passer sur ce trajet » après le QR d'un colis d'un autre trajet) |
| `suivi_qr_scanned` | SuiviCubit.onQrScanned() — QR Yadony lu depuis la caméra de l'onglet Suivi ou le lecteur plein écran de l'expéditeur (propriétés `mode` : `valider`/`suivre`, `outcome` : `own_trip` colis du trajet affiché, `other_trip` colis d'un autre trajet du voyageur, `unknown` colis hors de ses trajets, `store` QR lu par un magasinier dans l'onglet Suivi de son magasin : en mode Valider, le passage au guichet est cherché (`store_parcel_identified`), en mode Suivre le colis s'ouvre en lecture). Jamais l'identifiant du colis |
| `suivi_track_submitted` | SuiviCubit — parcours d'un colis demandé en lecture seule (propriété `source` : `number` numéro saisi, `qr` QR lu en mode Suivre ou « Suivre ce colis », `my_shipments` ligne de « Mes envois »). Jamais le numéro saisi |
| `suivi_step_validated` | SuiviValidationCubit._send() / _sendBatch() — étape DEPART/TRANSIT/STORE_ARRIVAL ou lot du trajet validé depuis l'onglet Suivi (mode magasin : DEPART = « Colis reçu » au magasin de départ, TRANSIT = « Remettre ce colis » au voyageur, STORE_ARRIVAL = « Colis reçu » au magasin d'arrivée), envoyé (ou mis dans la file hors ligne) une fois passé le délai d'annulation (5 s ; 10 s pour `STORE_ARRIVAL` « Colis reçu », DEPART d'un magasinier « Remettre ce colis » et les lots, `SuiviValidationCubit.storeUndoDelay`), ou aussitôt si l'onglet ou l'app est quitté (propriétés `step` : `DEPART`/`TRANSIT`/`STORE_ARRIVAL`, ou pour un lot `handover_batch` (« Remettre les N colis », « J'ai pris les colis ») / `arrived_batch` (« Je suis arrivé ») ; `method` : `qr` QR lu, `manual` numéro saisi dans la feuille ou bouton « Valider le départ » d'une ligne colis, `batch` pour un lot). Jamais l'identifiant ni le numéro du colis ou du trajet |
| `tracking_queue_entry_blocked` | OfflineSyncService._recordBlocked — geste de la file hors ligne refusé pour de bon au rejeu ou envoyé sans écran pour lire le motif : 403 `wrong-store` ou `storekeeper-kyc-required` (toute entrée), tout 403 ou 404 d'une arrivée au magasin, et tout refus définitif d'un lot (403, 404, 409 autre qu'un blocage de remise, 422). L'entrée est retirée (rien ne boucle) et l'écran « Lectures hors-ligne » le montre dans « Non envoyés » (« Ce colis n'est plus pour vous », « Vérifiez votre identité dans Moi, puis réessayez. », « Cette étape n'est plus possible ») ; la feuille Valider l'annonce par « N étapes non envoyées · Voir » jusqu'à « Compris » (Hive `user_prefs` `tracking_blocked_entries`, identifiants techniques seulement). Propriétés `kind` (`scan`/`handover_batch`/`arrived_batch`), `error_code`. Jamais de nom, de magasin ni d'identifiant |
| `suivi_step_undone` | SuiviValidationCubit.undo() — « Annuler » touché sur le bandeau d'une validation rapide pendant le délai : rien n'est envoyé (propriété `step`) |
| `delivery_confirmed` | ReceptionConfirmScreen._confirm() |
| `package_request_created` | PackageRequestFormBloc — propriétés `corridor`, `negotiable`, `payment_methods`, `from_ai` (bool : formulaire rempli par « Créer avec l'IA ») |
| `package_request_updated` | PackageRequestFormBloc._onStep3() (mode édition) — mêmes propriétés ; `from_ai` reste `false` (pas de carte IA en édition) |
| `package_request_published` | PackageRequestDetailCubit.publish() — bouton « Publier » de la barre fixe de « Ma demande » (écran ou sheet), brouillon → OPEN |
| `package_request_unpublished` | PackageRequestDetailCubit.unpublish() — entrée « Dépublier » du menu « … » de « Ma demande » (OPEN → brouillon) |
| `package_request_cancelled` | PackageRequestDetailCubit.cancel() — annulation confirmée par le serveur depuis le menu « … » ; l'écran reste ouvert sur l'état « Annulée » |
| `package_request_shared` | PackageRequestDetailCubit.trackShared() — bouton « Partager » de « Ma demande », qui ouvre l'affiche de la demande (`/package-requests/:id/affiche`) |
| `package_request_traveler_invited` | PackageRequestDetailCubit.invite() — invitation d'un voyageur sur l'axe acceptée par le serveur (propriété `outcome` : `sent` / `already_sent`) |
| `package_request_menu_opened` | PackageRequestDetailCubit.trackMenuOpened() — ouverture du menu « … » de « Ma demande » |
| `package_request_sender_opened` | RequestSenderCubit.trackOpened() — ligne expéditeur (avatar, nom, note) en tête de la fiche publique d'une demande, côté voyageur : ouvre le résumé du profil (FLUTTER-GF) |
| `package_request_duplicate_started` | PackageRequestDetailCubit.trackDuplicateStarted() — formulaire de création pré-rempli ouvert depuis une demande (propriété `source` : `duplicate` / `similar` / `republish`) |
| `package_request_photo_added` | PackageRequestPhotosCubit.add() — photo colis uploadée au wizard |
| `package_request_photo_removed` | PackageRequestPhotosCubit.remove() — photo retirée avant publication |
| `package_request_detail_opened` | PackageRequestPublicDetailScreen.initState — ouverture du détail plein écran. Propriété `request_id` (UUID de la demande, la même que `negotiation_offer_made.request_id`) : permet de mesurer le délai entre la fiche et l'offre sur une même demande |
| `package_request_photos_viewed` | `_PhotoCarouselState._openViewer` — photo du carrousel de la fiche publique d'une demande touchée : la galerie plein écran (`RequestPhotoViewer`) s'ouvre sur cette photo (propriétés `photo_count`, `index` : rang de la photo touchée, à partir de 0). Événement de vue émis depuis le widget (comme `bid_photos_viewed`) ; jamais d'URL |
| `package_request_reported` | PackageRequestPublicDetailScreen._report() — signalement (propriété `reason`) |
| `package_request_searched` | PackageRequestSearchBloc |
| `negotiation_offer_made` | NegotiationBloc._onStart()/_onCounter() |
| `make_offer_step_viewed` | `_MakeOfferContentState._trackStep` — étape de la feuille « Faire une offre » / « Prendre ce colis » du voyageur (fiche d'une demande) affichée : `trip` (choix du trajet), `price` (prix et capacité), `recap` (récapitulatif et message). Propriétés `step`, `price_type` (`negotiable`/`firm`), `new_trip` (le trajet reste à créer). Ni prix, ni capacité, ni trajet. Vue d'étape d'un parcours émise depuis le widget (comme `wallet_topup_started`), pas une action métier : l'envoi reste `negotiation_offer_made` / `firm_price_taken` |
| `negotiation_offer_accepted` | NegotiationBloc._onAccept() |
| `negotiation_cancelled` | NegotiationBloc._onCancel() — l'une des parties met fin à la négociation |
| `negotiation_nudge_sent` | NegotiationBloc._onNudge() — relance envoyée |
| `negotiation_commission_settled` | NegotiationBloc._handleCommissionResponse() — voyageur a réglé la commission Yadony d'un accord cash (direct ou après 3DS), l'accord est scellé (propriété `thread_id`) |
| `negotiation_commission_declined` | NegotiationBloc._onDeclineCommission() — voyageur renonce explicitement au règlement, la demande est libérée immédiatement pour un autre voyageur |
| `commission_funding_currency_chosen` | BidAcceptanceBloc._accept (`context: bid`) · NegotiationBloc._onSettleCommission (`context: negotiation`) · SupplementRequestCubit (`context: bid_supplement`, demande de supplément sur un colis payé en espèces, autre portefeuille choisi dans la feuille de demande après un solde insuffisant) — commission d'un accord en espèces : le voyageur choisit, sur la feuille « Solde insuffisant », de payer le complément depuis un autre portefeuille converti au taux du jour (`fundingCurrency`, FLUTTER-CG). Propriété `currency` : code ISO du portefeuille choisi. Jamais de montant ni de solde |
| `messages_negotiations_shortcut_opened` | NegotiationsShortcutSection — ligne « Discussions de prix » épinglée sous « Support Yadony » en tête de Messages, visible dès qu'une négociation (demande d'envoi ou prix d'un trajet) est ouverte, raccourci vers `/negotiations` (FLUTTER-44). Propriétés `open_count`, `awaiting_me_count` (c'est à l'utilisateur de répondre ou de payer) |
| `conversation_opened` | ChatScreen.initState — propriétés `context` (`conversation`) et `kind` : type de la conversation ouverte, valeur serveur (`SENDER_TRAVELER`, `RECIPIENT_TRAVELER`, `INQUIRY` pour une question avant réservation) |
| `message_sent` | ChatBloc._onSendText() — propriété `kind` : `INQUIRY` tant que le plafond d'un fil de questions s'applique (demandeur comme voyageur), sinon le type du modèle relu après la levée, à défaut celui de l'ouverture (`SENDER_TRAVELER`, `RECIPIENT_TRAVELER`). Jamais le texte |
| `inquiry_limit_reached` | ChatBloc (`_afterCountedSend`) — le demandeur d'un fil de questions vient d'envoyer son dernier message autorisé avant réservation (10e) : le composeur cède la place à la barre « Faire une demande ». Propriété `limit`. Une fois par message, jamais au refus local qui suit |
| `inquiry_booking_tapped` | ChatBloc (`ChatInquiryBookingTapped`, envoyé par ChatScreen._openInquiryTrip) — « Faire une demande » touché dans un fil de questions, juste avant d'ouvrir la fiche du trajet (`/traveler/:id`) ; pour une question à un GP Pro sans trajet (lot C, pas d'`announcementId`), « Voir ses départs » ouvre son profil (`/travelers/:id`). Propriété `source` : `card` (carte compacte « Prêt à réserver ? » ou « Prêt à envoyer un colis ? », posée au-dessus du compteur et de la saisie, hors du fil) / `lock` (barre qui remplace le composeur, plafond atteint). Le bandeau « Trajet lié » (ou « Question à un GP Pro ») ouvre la même page sans être mesuré |
| `message_edited` / `message_deleted` | ChatBloc._onEditMessage / _onDeleteMessage — modification / suppression de son message texte confirmée par la callable (FLUTTER-MG). Aucune propriété |
| `message_edit_failed` | ChatBloc — refus ou échec de la callable. Propriétés `action` (`edit` / `delete`), `reason` (`MessageEditFailure.name`) |
| `inquiry_opened` | AskQuestionCubit.ask / askTraveler — « Écrire » de la vitrine d'un GP Pro sans départ ouvert (`askTraveler`, `POST /conversations/inquiry` `{travelerId}`, question sans trajet, yadony-back #830), ou tuile « Poser une question » de la feuille d'un trajet (`AskQuestionTile`, sous la carte du voyageur, masquée sur son propre trajet, hors trajet `ACTIVE` et quand le lecteur a déjà un colis en cours sur ce trajet) : conversation de questions avant réservation ouverte ou rouverte (`POST /conversations/inquiry`, idempotent), juste avant d'ouvrir le chat. Propriété `restored` : le fil avait été supprimé de son côté et a été restauré avant l'ouverture (`POST /conversations/{id}/restore`). Jamais d'identifiant |
| `inquiry_open_failed` | AskQuestionCubit.ask — ouverture d'une question impossible. Propriété `error_code` : `auth-required` (visiteur sans compte, feuille de connexion, aucun appel), `kyc-required` (identité connue non vérifiée, sans appel, ou 403 du back : feuille de vérification), `announcement-not-found` / `inquiry-announcement-closed` (trajet introuvable ou fermé : message puis tuile retirée), `inquiry-unsupported` (back sans la route, 405 ou 404 sans code : message neutre puis tuile retirée, et masquée sans appel ni message pour le reste de la session ; pour `askTraveler`, aussi 400 ou 422 d'un code inconnu, et la vitrine retombe sur sa feuille « pas de départ ouvert » sans message), `inquiry-traveler-not-gp-pro` / `user-not-found` (`askTraveler` : même repli sur la feuille), sinon code métier du back (ex. `messaging-muted`) ou `unknown` (tuile gardée pour un nouvel essai) |
| `conversation_notifications_muted` / `conversation_notifications_unmuted` | ConversationNotificationsCubit.toggle() (menu ⋯ du chat, `source: chat`) · ConversationListBloc._onMuteToggled() (volet glissant de la liste, `source: list`) — sourdine d'une conversation confirmée par le serveur (`POST /conversations/{id}/mute`/`unmute`, FLUTTER-CM). Non émis en cas d'échec (bascule annulée) |
| `conversation_selection_started` | ConversationSelectionCubit.startWith() — mode sélection ouvert par un appui long sur une conversation (FLUTTER-M4). Propriété `source` : `list` / `archives` |
| `conversations_batch_archived` / `conversations_batch_unarchived` / `conversations_batch_deleted` | ConversationListBloc (actions groupées de la sélection multiple, `POST /conversations/batch/*` ou repli unitaire). Propriétés `count` (fils traités) et `failed` (refusés) ; `undo` (bool) pour le désarchivage. Non émis sur une erreur globale |
| `conversation_call_initiated` | ChatScreen._call() — tap 📞 dans le header chat (numéro révélé) |
| `call_mode_chosen` | ChatScreen — choix dans la feuille d'appel quand les deux modes existent (propriété `mode` : `yadony`/`phone`). Non émis quand un seul mode est possible (un tap direct) |
| `call_kyc_prompt_shown` | ChatScreen._onCallTapped — icône d'appel touchée par un compte dont l'identité n'est pas vérifiée : la feuille « Vérification requise » (`KycRequiredBottomSheet`, `purpose: call`) s'ouvre au lieu de lancer l'appel (le back refuse aussi : 403 `call-kyc-required`). Propriété `kyc_status` : `NOT_STARTED` / `PENDING` / `REJECTED`. Émis depuis l'écran (intention sans état métier, comme `call_mode_chosen`) |
| `call_started` | CallBloc._onStart — appel Yadony créé par le back (`POST /conversations/{id}/calls` accepté), avant la sonnerie |
| `call_connected` | CallBloc._onSnapshot — l'autre partie a décroché, une fois par appel |
| `call_ended` | CallBloc._onSnapshot — fin d'appel signalée par Stream (propriété `reason` : `hangup`/`rejected`/`missed`/`failed`) |
| `call_failed` | CallBloc._onStart — lancement refusé ou impossible (propriété `code` : code d'erreur du back, ex. `call-out-of-window`, ou `unknown`) |
| `call_incoming_accepted` | CallBloc._onIncomingAccept — appel entrant décroché (propriété `native` : vrai si décroché depuis CallKit ou la notification Android) |
| `call_lock_screen_prompt_shown` | CallLockScreenCubit.markPromptShown — feuille « Ne manquez aucun appel » montrée une seule fois par installation, à l'ouverture d'une conversation avec appel Yadony, quand un réglage Android masquerait un appel entrant écran verrouillé (FLUTTER-92). Propriété `kind` : `full_screen_intent` (Android 14+, plein écran refusé) / `manufacturer` (Xiaomi, Redmi, POCO : « Afficher sur l'écran de verrouillage » illisible, simple rappel) |
| `call_lock_screen_settings_opened` | CallLockScreenCubit.openSettings — réglage système ouvert depuis la feuille ou la ligne « Appels sur l'écran verrouillé » de Réglages › Notifications (Android seulement). Propriétés `kind`, `source` : `prompt` / `settings` |
| `message_blocked` | ChatScreen._sendText() — message refusé par ChatMessageValidator (propriété `reason`) |
| `wallet_topup_started` | WalletTopupAmountScreen.initState |
| `wallet_topup_completed` | WalletBloc (après topup réussi) |
| `wallet_topup_mobile_money_initiated` | WalletTopupMobileMoneyCubit.initiate() — dépôt pawaPay lancé pour une recharge du portefeuille, avant confirmation (propriétés `provider`, `currency`, `custom` : montant saisi via « Autre montant » plutôt que choisi parmi les montants proposés, FLUTTER-CF). Jamais le montant ni le numéro de téléphone, même masqué |
| `wallet_topup_mobile_money_confirmed` | WalletTopupMobileMoneyCubit._poll() — recharge confirmée par pawaPay, portefeuille crédité, une seule fois par recharge (mêmes propriétés `provider`, `currency`) |
| `wallet_topup_failed` | WalletTopupMobileMoneyCubit — recharge mobile money refusée à l'initiation (`reason: initiate_failed`, `error_code` : code du back) ou refus final confirmé par pawaPay (`reason: declined`, `error_code` : code Yadony du back, ex. `insufficient-balance`). L'app ne déclare plus d'échec à l'échéance : passé `expiresAt`, l'écran montre « Pas encore validé » et le sondage continue. Doublé de `payment_failed` (`context: wallet_topup`) |
| `wallet_topup_cancelled` | WalletTopupMobileMoneyCubit.reset() — « Payer avec un autre numéro » touché sur une recharge encore ouverte, bouton proposé seulement une fois l'échéance passée (pawaPay ne sait pas annuler un dépôt). Propriété `method`. Jamais émis en quittant l'attente (✕, retour système) : voir `wallet_topup_awaiting_closed` |
| `wallet_topup_awaiting_closed` | WalletTopupMobileMoneyCubit.detach() — écran d'attente quitté par ✕ ou retour système sans abandonner la recharge : le sondage s'arrête (une réponse déjà en vol est ignorée), l'app revient au portefeuille, le serveur continue et notifie l'issue (`wallet_topup_confirmed` / `wallet_topup_failed`). Propriété `remaining_s` (secondes restantes avant l'échéance, 0 une fois passée). Une seule fois par sortie |
| `wallet_topup_resumed` | WalletTopupMobileMoneyCubit.resumePending() — à l'ouverture de l'écran Recharger, une recharge mobile money encore ouverte (`GET /wallet/topup/pending`) est reprise et son écran d'attente rouvert (seulement si l'écran Recharger est encore au premier plan et que rien n'a été lancé), au lieu du 409 « recharge déjà en cours ». Émis aussi quand « Payer » reçoit ce 409 : la recharge du serveur est reprise au lieu d'afficher l'erreur. Propriétés `provider`, `currency`. Jamais le numéro |
| `mobile_money_country_selected` | PayerAccountCubit.selectCountry — composant « compte qui paie » (écran Recharger, étape « Qui paie ? » du paiement d'un colis, ajout d'un compte de versement) : pays touché dans la recherche, servi ou « Bientôt » (jamais à la simple frappe). Propriétés `country` (code ISO), `available` (servi ou « Bientôt »), `flow` : `topup` (recharge) / `payout` (ajout d'un compte de versement) / `bid` / `negotiation` / `bid_supplement` (portée du paiement d'un colis, `MobileMoneyScope.analyticsName`), même valeur sur tous les events du composant |
| `mobile_money_country_unavailable_viewed` | PayerAccountCubit.selectCountry — pays « Bientôt » affiché avec sa note et le bouton « Recharger par carte ». Propriétés `country`, `flow` (mêmes valeurs que `mobile_money_country_selected`) |
| `mobile_money_operator_auto_switched` | PayerAccountCubit — le numéro saisi appartient à un autre opérateur que celui touché : l'opérateur reconnu par pawaPay est sélectionné. Propriétés `from`, `to` (codes opérateur), `flow` (`topup` / `payout` / `bid` / `negotiation` / `bid_supplement`). Jamais le numéro |
| `mobile_money_operator_not_allowed` | PayerAccountCubit._recognize — le numéro saisi appartient à un opérateur du pays que ce paiement n'accepte pas (le voyageur ne l'a pas coché) : aucune bascule, le choix de l'expéditeur est gardé et « Payer » reste grisé. Aussi à l'ajout d'un compte de versement (opérateur déjà ajouté) et au changement de numéro d'un compte (numéro d'un autre opérateur que celui du compte) : « Continuer » reste grisé. Propriétés `operator` (code de l'opérateur détecté), `flow` (`bid` / `negotiation` / `bid_supplement` / `payout`). Jamais le numéro |
| `mobile_money_number_unrecognized` | PayerAccountCubit — numéro refusé ou inconnu des opérateurs du pays choisi. Propriété `flow` (`topup` / `payout` / `bid` / `negotiation` / `bid_supplement`). Jamais le numéro |
| `mobile_money_switch_to_card_tapped` | PayerAccountCubit.switchToCardTapped — bouton « Recharger par carte » touché depuis un pays « Bientôt » : la carte bancaire est sélectionnée. Propriétés `country`, `flow` |
| `mobile_money_habitual_operator_not_accepted_viewed` | HabitualOperatorCubit.load — fiche d'un trajet (`traveler_announcement_bottom_sheet.dart`) : l'opérateur mobile money habituel de l'expéditeur (dernier paiement ou recharge réussis, gardé sur l'appareil) n'est pas accepté par le voyageur, l'encart « Vous payez d'habitude avec … » est affiché, une seule fois par ouverture. Propriété `operator` (code opérateur pawaPay). Jamais le numéro |
| `disputes_opened` | DisputeListBloc._onLoad — premier chargement de « Mes litiges » (propriété `count`) |
| `dispute_detail_opened` | DisputeDetailScreen.initState — ouverture du détail d'un litige (propriété `status`) |
| `rating_submitted` | RatingBloc._onSubmit()/_onTravelerSubmit() (propriétés `score`, `role_rated`) ; RatingQueueBloc._onSubmit — avis envoyé depuis la file d'avis après livraison. Propriétés `stars`, `tags_count` (nombre de cases, jamais leur contenu ni le commentaire), `role` (rôle de la personne qui note : `sender`/`traveler`), `delay_hours` (heures entre la dernière livraison et l'envoi, entier) |
| `rating_queue_shown` | RatingQueueBloc._onLoad — file d'avis après livraison chargée avec au moins un avis. Propriétés `source` (d'où l'on arrive : `push` notification de livraison, `reminder` rappel, `link` lien sans source, `app_open` feuille « N avis à donner » du shell (`PendingRatingsSheet`, feuille nommée `ratings/pending-sheet`, ouverte à l'ouverture ou au retour au premier plan, au plus une fois par 24 h, `RatingSheetThrottle`, Hive `user_prefs` `rating_queue_sheet_shown_at`, jamais sous la fenêtre des confirmations, sur un écran-porte, pendant un appel ou par-dessus une autre feuille), `scan` « Terminer » de l'écran de succès d'une livraison scannée, seulement pour le voyageur titulaire de l'annonce (`DeliveryRatingCubit` : un porteur de société ou un magasinier termine sans noter), `received` « Reçu » de l'expéditeur (fiche du colis, ou écran 7 de la fenêtre des confirmations une fois la fenêtre vide), `button` boutons « Noter » de la fiche colis et du détail de demande, quand une demande d'avis contient le colis (`RatingEntryResolver`, sinon l'ancienne feuille)), `count` (avis dans la file). Rien pour une file vide ou indisponible. Les déclencheurs n'émettent rien eux-mêmes : seul l'écran de la file mesure |
| `rating_snoozed` | RatingQueueBloc._onSnoozed — « Plus tard » touché dans la file d'avis. Propriété `remaining` (avis restant à donner, celui en cours compris) |
| `store_review_requested` | StoreReviewService.requestAfterRating, appelé par RatingBloc après une note de 4 ou 5 étoiles acceptée par le serveur (des deux côtés) — fenêtre native d'avis Google Play / App Store demandée (`in_app_review`), au plus une fois tous les 120 jours par appareil (Hive `store_review_last_request_at`). Propriétés `stars`, `role_rated` (`traveler`/`sender`). Le système peut ne rien afficher (quota Apple de 3 par an, app hors Play Store, TestFlight) et ne dit jamais si la personne a noté. Jamais derrière une question de satisfaction, jamais contre une récompense |
| `store_listing_opened` | StoreReviewService.openStoreListing — tuile « Noter Yadony » de la section Aide de l'onglet Moi : fiche Google Play, ou App Store sur « Écrire un avis », ouverte. Propriété `source` (`profile`) |
| `cancellation_initiated` | CancellationBloc._onTripCancellationRequested() — annulation du trajet confirmée dans `CancellationBottomSheet` (feuille nommée `trip-owner/cancel`, ouverte par l'entrée « Annuler le voyage » du menu ⋮ ou après une suppression refusée) |
| `rematch_accepted` | RematchSearchScreen — tap « Envoyer une demande » sur une alternative (propriété `count`) |
| `rematch_alternatives_opened` | RematchSearchScreen.initState — ouverture de l'écran alternatives (propriétés `source`: `in_app`/`deep_link`, `parcel_return`: colis remis puis annulé) |
| `no_show_reported_by_sender` | CancellationBloc._onTravelerNoShowReport() — expéditeur signale le voyageur absent |
| `no_show_reported_by_traveler` | CancellationBloc._onNoShowReport() — voyageur signale l'expéditeur absent |
| `delivery_no_show_reported_by_traveler` | CancellationBloc._onDeliveryNoShowReport — voyageur signale l'absence du destinataire à la livraison (procédure FLUTTER-E2 : attente, preuve de contact et case de confirmation) |
| `delivery_no_show_reported_by_sender` | CancellationBloc._onTravelerDeliveryNoShowReport — expéditeur signale que le voyageur ne livre pas |
| `delivery_no_show_contested` | CancellationBloc._onDeliveryNoShowContest — contestation d'un signalement d'absence à la livraison |
| `delivery_retry_appointment_set` | DeliveryNoShowProcedureCubit.setRetryAppointment — l'expéditeur fixe un nouveau rendez-vous pendant la garde d'un colis dont le destinataire était absent (FLUTTER-E2). Propriété `hours_before_hold_end` (heures entre le rendez-vous et la fin de garde, -1 si inconnue) |
| `cancel_after_handover_initiated` | CancellationBloc._onCancelAfterHandover() — annulation après remise (propriété `actor`: sender/traveler, D5/D6) |
| `cancellation_fee_preview_failed` | CancellationFeePreviewCubit — aperçu des frais d'annulation (`GET /cancellations/bids/{bidId}/fee-preview`, yadony-back #779) illisible dans le dialogue d'annulation de l'EXPÉDITEUR (`showSenderCancelConfirmDialog` : annulation avant remise, menu ⋮ et carte « fenêtre de remise dépassée », et après remise) et dans la feuille « Confirmer votre absence » de l'expéditeur (`showSenderNoShowConfirmSheet`, colis accepté couvert par les frais : absence signalée par le voyageur, frais calculés par le serveur à la confirmation) : à l'ouverture (`stage: load`, délai de 6 s) ou à la relecture faite à la confirmation quand le palier `nextTierAt` est passé ou à moins de 2 min (`refreshMargin`, `stage: refresh`). Propriété `error_code` (`AppException.code`, `TIMEOUT`, `invalid_payload` pour un corps illisible ou incohérent, comme un taux sans frais, `unknown`). Jamais sur un 404 (back antérieur à la route). Aperçu illisible : aucun bloc des frais, le corps de l'annulation après remise devient « moins d'éventuels frais d'annulation » ; relecture ratée : avertissement, le second appui annule. L'annulation reste toujours possible. Les dialogues du voyageur ne lisent jamais l'aperçu |
| `cancellation_fee_config_failed` | CancellationFeeConfigCubit (singleton de session) — état public des frais d'annulation (`GET /config/cancellation-fee`) illisible, lu au premier besoin (ouverture de la fiche colis par son expéditeur, jamais par le voyageur ; ouverture du Centre d'aide ou d'un écran de l'expéditeur qui en dépend) : les textes restent ceux d'avant la fonction (sans frais), une relecture ratée garde la dernière configuration lue. Propriété `error_code` (`AppException.code`, `TIMEOUT` au-delà de 8 s, `invalid_payload` pour un corps illisible, `unknown`). Jamais sur un 404 (back antérieur à la route, réinterrogé au bout de 30 min) ; autre échec, nouvel essai au prochain besoin passé 1 min. Jamais de message à l'utilisateur |
| `cancellation_fee_scale_opened` | CancellationFeeScaleNotice — « Voir le barème » touché sur la ligne « Annulation : des frais peuvent s'appliquer… » au-dessus du bouton de paiement de la création d'un colis (`CreateBidScreen`, carte ou mobile money, jamais espèces ni négociation), feuille `cancellation/fee-scale` ouverte. La ligne ne s'affiche que frais allumés, date d'effet passée et paliers lisibles (`CancellationFeeScale.fromConfig`). Propriété `source` : `bid_checkout`. Émis depuis le widget (vue d'information) |
| `return_code_viewed` | CancellationBloc._onReturnCodeRequested() — expéditeur consulte son code de retour (D7) |
| `return_code_entry_opened` | ReturnEntrySheet.show() — voyageur ouvre la saisie du code de retour (propriété `status`) |
| `return_confirmed` | CancellationBloc._onReturnConfirm() — voyageur confirme la restitution du colis (D7) |
| `upgrade_to_pro_started` | UpgradeToProScreen.initState — ouverture de l'écran PRO, dans ses deux vues (vente pour un non-abonné, gestion pour un abonné) : la même intention est mesurée dans les deux cas |
| `pro_subscription_viewed` | SubscriptionBloc._onRequested — après un `GET /billing/subscription` réussi, y compris quand `status` vaut `none` (propriété `status`) |
| `pro_portal_opened` | SubscriptionBloc._onPortalOpenRequested — ouverture réussie du portail web externe (vente ou gestion), en navigateur externe jamais en webview (propriété `target` : `upgrade`/`manage`) |
| `pro_portal_open_failed` | SubscriptionBloc._onPortalOpenRequested — l'ouverture échoue (URL invalide ou lanceur en échec), l'écran restaure l'état précédent (propriété `target`) |
| `pro_downgrade_blocked` | UpgradeToProBloc._onDowngrade — `DELETE /auth/me/upgrade-to-pro` refusé en `409` `active-stripe-subscription` : l'abonnement Stripe est encore actif, la résiliation passe par le portail web. Aucune propriété (ni identifiant, ni message serveur) |
| `help_center_opened` | HelpCenterBloc._onOpenRequested — ouverture réelle du hub, distincte du préchargement global |
| `help_tutorial_opened` | HelpCenterBloc._onTutorialOpenRequested (propriétés contrôlées `tutorial_id`, `source`). Émis aussi par le bouton « ? » de l'en-tête de l'onglet Suivi en mode Valider (`SuiviHelpButton`, `source: 'qr_handover'`), qui ouvre le tutoriel de la remise par QR |
| `help_tutorial_play_started` | HelpCenterBloc._onPlaybackRequested — lecture démarrée (propriété `tutorial_id`) |
| `help_tutorial_completed` | HelpCenterBloc._onPlaybackRequested — lecture terminée (propriété `tutorial_id`) |
| `help_tutorial_external_opened` | HelpCenterBloc._onExternalOpenRequested — ouverture YouTube externe réussie (propriété `tutorial_id`) |
| `help_social_link_opened` | HelpCenterBloc._onExternalOpenRequested — réseau social ouvert (propriété enum `network`) |
| `help_youtube_subscribe_tapped` | HelpCenterBloc._onExternalOpenRequested — chaîne YouTube ouverte (propriété contrôlée `source`) |
| `help_config_load_failed` | HelpCenterBloc._emitFailure — échec non bloquant (propriété fermée `reason`: `fetch`/`parse`/`launch`) |
| `video_modal_shown` | VideoModalBloc._onAnswer (`SHOWN`) — modal vidéo d'une campagne de l'admin › Modals vidéo affiché (feuille `video-modal`, `VideoModalPresenter`), ouvert par `VideoModalHost` du shell (`APP_OPEN` au premier écran, puis `SEARCH_TAB`, `ACTIVITIES_TAB`, `TRACKING_TAB`, `MESSAGES_TAB`, `PROFILE_TAB` à l'arrivée sur l'onglet) ou par `VideoModalGate.before` avant un formulaire (`PUBLISH_TRIP` : « + Publier » de Rechercher, CTA « Publier un trajet » d'Activités, « Mes trajets », état vide des demandes, garde « Pour mes trajets » de Rechercher ; `SEND_PARCEL` : « + Publier », tuile « Mes colis » d'Activités, pill « Envoyer » de Mes colis). Un seul modal par lancement et par case (`VideoModalSlot` : vidéo ou information × « où » ou moment d'action), les quatre cases étant indépendantes : un modal affiché ne bloque jamais une autre case ; les campagnes `EVERY_TIME` (jeton `everytime` dans `caps`) n'occupent aucune case et reviennent à chaque occurrence ; jamais deux modals en même temps (le second attend la fermeture du premier) ; campagnes rechargées au retour au premier plan ou au prochain moment si le chargement date de plus de 15 min, ou de plus d'une minute s'il est resté vide. Moments d'action (étape 2, 13 déclencheurs : `DELIVERY_CONFIRMED`, `PAYMENT_SUCCEEDED`, `PAYMENT_FAILED`, `TRIP_PUBLISHED`, `REQUEST_PUBLISHED`, `KYC_VERIFIED`, `SEARCH_NO_TRIP_RESULTS`, `SEARCH_NO_PARCEL_RESULTS`, `SEARCH_FEW_RESULTS`, `FAVORITE_ADDED`, `FORM_ABANDONED`, `TRIP_VIEWED_REPEATEDLY`, `APP_UPDATED`) : les écrans et BLoCs émettent par l'unique point d'entrée `VideoModalMoments.notify` (`video_modal/data/video_modal_moments.dart`), jamais vers l'hôte directement ; `VideoModalHost` les ouvre 2 s après le moment (même règles : un par lancement, premier plan, pas pendant une saisie), sur l'écran d'origine tant qu'il est monté ; `trigger` porte la valeur du moment. Étapes du colis (5 déclencheurs : `PARCEL_ACCEPTED`, `PARCEL_HANDED_OVER`, `PARCEL_IN_TRANSIT`, `PARCEL_ARRIVED`, `PARCEL_DELIVERED`) : émises par `VideoModalMoments.notifyParcelStep` à l'ouverture de la fiche colis (`BidDetailScreen`, expéditeur ou voyageur) et de l'écran de réception d'un lien confirmé (destinataire), une fois par ouverture, au premier chargement, jamais hors des rails ni pour un visiteur ; le rôle du lecteur (les deux rôles pour l'expéditeur qui est son propre destinataire) est comparé à `parcelRoles` de la campagne, un seul modal par moment, ouvert sur cet écran seulement ; la fréquence `ONCE_PER_PARCEL` est dédoublonnée par colis sur le téléphone (`video_modal_parcel_shown_v1`, 200 derniers) et ne compte pas dans « un modal par lancement ». Propriétés `campaign_id` (UUID de la campagne), `version`, `trigger`, `guest` (visiteur sans compte : réponses gardées sur le téléphone, envoyées à la connexion). Fermé d'un geste : seul cet événement part |
| `video_modal_video_opened` | VideoModalBloc._onAnswer (`OPENED`) — bouton principal ou miniature du modal : lecteur plein écran ouvert (`/video-modal/player`). Mêmes propriétés |
| `video_modal_video_completed` | VideoModalPlayerCubit → VideoModalBloc (`COMPLETED`) — vidéo du modal vue jusqu'au bout, une fois par ouverture du lecteur. Mêmes propriétés |
| `video_modal_dismissed` | VideoModalBloc._onAnswer (`DISMISSED`) — bouton secondaire du modal (« Commencer », « Plus tard »). Mêmes propriétés |
| `video_modal_dont_show_again` | VideoModalBloc._onAnswer (`DONT_SHOW_AGAIN`) — case « Ne plus afficher » cochée (campagne avec `allowDontShowAgain`, sur la feuille, la carte centrée et le plein écran) puis modal fermé (geste, croix, retour) ou bouton touché : réponse définitive pour la version, envoyée en plus de l'événement du bouton. Mêmes propriétés (`type: info` pour une information) |
| (modals d'information) | Les mêmes quatre événements `video_modal_*` servent aux campagnes `INFO` (feuille `info-modal`, `InfoModalSheet`), avec en plus `type: info` et `action_kind` (`screen`/`url`/`close`) sur les réponses : `video_modal_video_opened` = bouton principal touché (son action est exécutée), `video_modal_dismissed` = bouton secondaire ou action « Fermer », fermeture au geste = seul `video_modal_shown`. `video_modal_video_completed` n'existe pas pour une campagne d'information |
| `referral_shared` | ReferralBloc._onShared() / _onLinkCopied() — écran Parrainage : propriété `channel` : `whatsapp` (WhatsApp ouvert par `wa.me`), `share_sheet` (feuille de partage système, y compris en repli quand WhatsApp ne s'ouvre pas), `copy_link` (bouton « Copier » du lien d'invitation). Jamais le code ni le lien |
| `referral_reward_chosen` | ReferralBloc._onRewardChosen — récompense d'un filleul choisie dans la feuille « Choisissez votre récompense », acceptée par le serveur (`POST /me/referral/rewards/{invitationId}/choose`, yadony-back #528). Propriété `choice` : `WALLET_CREDIT` / `DISCOUNT_CODE`. Non émis sur un refus (409, 404, 422). Ni identifiant ni montant |
| `referral_link_opened` | `handleReferralDeepLink` (`lib/app/referral_deep_link.dart`, appelé par `app.dart`) — lien d'invitation `yadony://referral?code=…` ouvert dans l'app (bouton « Ouvrir l'app » de `yadony.com/r/CODE`). Propriété `signed_in` : compte connecté (Parrainage s'ouvre, saisie pré-remplie si pas encore parrainé) ou non (code gardé pour l'étape « Parrainage » de l'inscription). Jamais le code |
| `email_link_opened` | `handleOpenDeepLink` (`lib/app/open_deep_link.dart`, appelé par `app.dart`) — bouton « Ouvrir Yadony » d'un e-mail de notification ouvert dans l'app : lien universel `https://yadony.com/ouvrir?type=…&bidId=…` (iOS `applinks:yadony.com`, Android App Link vérifié, fichiers `.well-known` de yadony-web) ou `yadony://open?…` (bouton de la page de repli `/ouvrir`). L'écran est celui du toucher du push (`resolveNotificationRoute`). Propriétés `type` (type de notification), `resolved` (un écran correspond). Jamais d'identifiant |
| `analytics_consent_changed` | PrivacySettingsScreen.onChanged |
| `phone_visibility_toggled` | PrivacySettingsBloc._onToggleHidePhone — bascule « Masquer mon numéro » confirmée par le serveur (propriété `hidden`) |
| `user_blocked` | BlockedUsersBloc._onBlock — blocage confirmé par le serveur, depuis une fiche profil, un profil public ou une conversation. Aucune propriété : l'identité de la personne bloquée est sensible |
| `user_unblocked` | BlockedUsersBloc._onUnblock — déblocage confirmé depuis Confidentialité › Utilisateurs bloqués |
| `account_deletion_requested` | AccountDeletionBloc._onRequestDeletion() |
| `wallet_refund_requested` | Deux émetteurs, tracés après succès serveur : DeletionEligibilityCubit.requestWalletRefund() depuis la sheet « Supprimer mon compte » (`source: 'account_deletion'`) et WalletRefundRequestCubit.submit() depuis l'écran wallet (`source: 'wallet'`). Demande de remboursement du montant remboursable du portefeuille (partiel : le bonus non remboursable reste sur le solde), automatique par Stripe quand la recharge d'origine le permet, manuelle sinon. Seule propriété `source` : ni montant ni devise, PII financière |
| `wallet_tx_parcel_opened` | WalletScreen._TxTile._openParcel — ligne de l'historique du solde liée à un colis (`bidId` du back, yadony-back `feat/historique-solde-lien-colis`) touchée : la fiche du colis s'ouvre (`/bids/{bidId}`, FLUTTER-QP). Propriété `type` : code serveur de la ligne (`COMMISSION_DEDUCTED`, `REFUND`, `BID_PAYMENT`...). Ni montant ni identifiant. Émis depuis l'écran (navigation sans état métier) |
| `money_overview_viewed` | MoneyOverviewBloc — écran « Mon argent » chargé (FLUTTER-HV), une fois par ouverture ; jamais depuis la pastille d'en-tête ni « Mes trajets ». Propriétés `traveler_items`, `sender_items` (nombres de colis), `trip_count` (trajets du voyageur), `legacy_backend` (back sans l'aperçu). Aucun montant |
| `money_trips_viewed` | MoneyTripsCubit.trackViewed — écran « Mes trajets » de « Mon argent » chargé (`/payments/money/trips`), une fois par ouverture. Propriétés `trip_count`, `filtered` (ouvert depuis « Détail des N colis » d'un trajet). Aucun montant ni trajet |
| `shipment_filter_applied` | ShipmentFilterCubit (statut/période/preset, sans PII) |
| `shipment_new_request_opened` | ShipmentListScreen et MesColisScreen — pill « Envoyer » du header ouvre le wizard de demande d'envoi |
| `connect_unavailable_change_country_tapped` | ConnectUnavailableView._changeCountry — bouton « Modifier mon pays de résidence » de l'écran « Pas encore disponible dans votre pays » (onboarding Stripe Connect et « Recevoir mes paiements »), qui ouvre Réglages › Préférences ; au retour, le statut Connect est redemandé et l'écran bascule sur le parcours normal si le nouveau pays est couvert. Propriété `country_set` : un pays de résidence était déjà renseigné. Absent quand le pays est verrouillé (compte Stripe créé) |
| `residence_country_changed` | BusinessPrefsBloc._onCountry — pays de résidence changé depuis Réglages › Préférences et enregistré par le serveur (`PUT /users/me/business-preferences`). Propriété `reset_payout_setup` : le changement a annulé une activation des paiements par carte commencée mais pas terminée (`countryChangeResetsPayoutSetup`, yadony-back #530), après la feuille de confirmation. Non émis sur un refus (`country-locked`) ni quand le pays choisi est le même. Jamais le pays |
| `trip_filter_applied` | TripFilterCubit.setFilter() — chips statut « Mes trajets » (Activités), propriété `status` |
| `urgent_filter_toggled` | HomeScreen._onUrgentToggle — chip 🔥 Urgent (propriété `active`) |
| `firm_price_taken` | NegotiationBloc._onStart() — voyageur prend un prix ferme. Mêmes propriétés que `negotiation_offer_made` (`thread_id`, `request_id`, `round`, `currency`) |
| `payment_method_selected` | NegotiationBloc._onCheckout() — mode de paiement retenu par l'expéditeur au checkout final (le voyageur ne choisit plus au trip-linking : `paymentMethod` y est un placeholder, `acceptedPaymentMethods.first`) |
| `trip_link_payment_blocked` | NegotiationBloc._onSubmitTrip()/_onCreateDedicatedTrip() — 422 `payment-method/*` : le voyageur ne peut honorer aucun mode accepté par l'expéditeur (propriété `reason` : `no_card`/`no_cash_funds`/`none`) |
| `bid_qr_sheet_opened` | QrSheet ouverte depuis le détail d'envoi (propriété `status`) |
| `bid_qr_downloaded` | Tap « Enregistrer » ou « Partager » dans la QrSheet |
| `bid_retrait_code_opened` | RetraitCodeSheet ouverte depuis le talon (propriété `status`) |
| `pickup_code_regenerated` | TrackingBloc._onRefreshCodeRequested() réussi (propriété `after_block` : depuis le talon « Code de retrait bloqué », FLUTTER-G1) |
| `bid_photo_added` | BidPhotosCubit.add() — photo de colis uploadée à la création de l'offre ; compte aussi la capture du panier d'un achat en ligne (même cubit, écran « Colis »), sans propriété qui les distingue |
| `bid_photo_removed` | BidPhotosCubit.remove() — photo retirée avant soumission ; compte aussi la capture du panier d'un achat en ligne |
| `bid_photos_viewed` | BidPhotoViewerModal.initState — ouverture de la visionneuse (propriété `photo_count`) |
| `shopping_parcel_created` | Colis achat en ligne : demande créée avec succès, sur les trois chemins (BidBloc._onCheckoutRequested carte, BidBloc._onCreateRequested autre moyen, BidNegotiationBloc._onPropose proposition de prix). Propriétés `merchant` (code d'une boutique connue : `shein`, `zara`, `amazon`, `asos`, `hm`, `zalando` ; absente pour « Autre », jamais le nom libre), `weight` (kg). Aucun lien de panier, aucune capture |
| `shopping_consent_given` | ShoppingConsentCubit.submit — accord de réception donné par le voyageur (`PUT /bids/{id}/shopping/reception-consent` accepté), depuis la feuille `shopping/reception-consent`. Propriété `merchant`. Jamais l'adresse ni le nom sur le colis. Un refus du back est mesuré par `shopping_consent_failed` |
| `shopping_consent_failed` | ShoppingConsentCubit.submit — accord de réception refusé par le back ou impossible (409 `shopping-consent-locked`, 422 `shopping-reception-address-required`, 404 `shopping-pickup-address-not-found`, réseau…). Propriétés `merchant` (code d'une boutique connue seulement), `error_code` (`AppException.code`, `unknown` sans code). Jamais l'adresse, le nom sur le colis, le téléphone ni le message d'erreur |
| `shopping_address_copied` | ShoppingDeliveryCard._logCopied — adresse du voyageur copiée par l'expéditeur : « Tout copier » ou « Copier » d'une ligne (émis depuis le widget : geste d'intention sans état métier). Propriétés `merchant`, `field` : `all`/`name`/`street`/`extra`/`city`. Jamais la valeur copiée ; copier le téléphone n'est pas mesuré |
| `shopping_order_recorded` | ShoppingOrderCubit.addOrder — commande enregistrée (`POST /bids/{id}/shopping/orders`, feuille `shopping/order`). Propriété `merchant`. Jamais le numéro de commande, le montant, le lien de suivi ni la capture. Une modification ou une suppression n'est pas une commande de plus : rien |
| `shopping_order_failed` | ShoppingOrderCubit — ajout, modification ou suppression refusé par le back ou impossible (`shopping-orders-locked`, `shopping-too-many-orders`, `shopping-invalid-tracking-url`, réseau…). Propriétés `merchant`, `action` : `add`/`update`/`delete`, `error_code` (`AppException.code`, `unknown` sans code). Une saisie refusée sans appel réseau n'est pas mesurée |
| `shopping_reception_confirmed` | ShoppingReceptionCubit.submit — réception conforme enregistrée par le voyageur (`POST /bids/{id}/shopping/reception`, écran `/bids/:bidId/shopping/reception`). Propriétés `merchant`, `weight` (poids réel saisi, kg), `conform: true`. Jamais les photos |
| `shopping_reception_problem` | ShoppingReceptionCubit.submit — réception avec un problème enregistrée (le colis reste accepté). Propriétés `merchant`, `weight`, `conform: false`, `reason` : `forbidden_content`/`missing_or_different`/`damaged`/`other`. Jamais le mot laissé à l'expéditeur |
| `shopping_reception_failed` | ShoppingReceptionCubit.submit — réception refusée par le back ou impossible (409 `shopping-already-received`, `shopping-reception-not-allowed`, gardes de remise `handover-*-pending`, 422, réseau). Propriétés `merchant`, `conform`, `error_code` (`unknown` sans code). La saisie est gardée |
| `shopping_stray_declared` | StrayArrivalCubit.submit — carton arrivé après l'annulation déclaré par le voyageur (`POST /bids/{id}/shopping/stray-arrival`, feuille `shopping/stray-arrival`, bouton « J'ai reçu le carton » de la fiche, `ShoppingStrayCard`, seulement si `shopping.strayDeclarable`). Propriété `merchant`. Jamais les photos ni le commentaire. Un refus du back est mesuré par `shopping_stray_failed` (409 `shopping-stray-already-declared` relit la fiche sans message) |
| `shopping_stray_failed` | StrayArrivalCubit.submit — déclaration du carton refusée par le back ou impossible (409 `shopping-stray-already-declared`, `shopping-stray-not-allowed`, réseau…). Propriétés `merchant` (code d'une boutique connue seulement), `error_code` (`AppException.code`, `unknown` sans code). Jamais les photos, le commentaire, l'adresse ni le message d'erreur. Une photo dont l'envoi échoue n'est pas mesurée |
| `reimbursement_conditions_opened` | ReimbursementInfoBanner — tap « Voir conditions » vers la FAQ remboursement |
| `pending_requests_opened` | PendingBidsScreen — ouverture de l'écran « À traiter » depuis le bouton de la liste des demandes (propriété `count`) |
| `tracking_link_shared` | `shareTrackingLink` — partage de l'URL de suivi (icône de l'app bar de la fiche colis, entrée « Partager le suivi » du menu ⋮ (`bid_detail_action_bars.dart`) ou bouton de la frise) |
| `recipient_notified` | `notifyStoreRecipient` (magasinier, `source: store`, `channel: whatsapp`, `with_code: false`, `status: ARRIVED` : WhatsApp ouvert sur le message du back, voir `store_recipient_notify_failed`) · PrevenirDestinataire.notify — l'expéditeur prévient son destinataire depuis le bouton du sheet de la tuile « Prévenir … » du détail d'envoi : WhatsApp pré-rempli (`wa.me`), repli sur la feuille de partage si le numéro n'est pas international ou si WhatsApp ne s'ouvre pas (propriétés `with_code` : le code de retrait est dans le message, `channel` : `whatsapp`/`share`, `status`). Jamais le numéro ni le nom du destinataire |
| `parcel_call_tapped` | `CounterpartCallLauncher` (`matching/presentation/widgets/counterpart_call_launcher.dart`) — « Appeler {prénom} » d'un colis touché, juste avant de demander le numéro au serveur (`GET /bids/{id}/contact`, journalisé) puis d'ouvrir le composeur : bouton du bas de l'expéditeur qui est son propre destinataire, colis arrivé (`source: sender_footer`, appelle le voyageur), lien « Le destinataire n'a pas le code ? Appeler … » sous le champ du code du voyageur (`ScanConfirmScreen`, `source: scan_confirm`, appelle l'expéditeur). Affiché seulement si la contrepartie est joignable (`travelerPhoneAvailable` / `senderPhoneAvailable`). Propriétés `source`, `status` (statut du colis quand il est connu, absent depuis la saisie du code). Jamais le numéro ni le nom |
| `bid_recipient_changed` | RecipientChangeCubit.submit — l'expéditeur change de destinataire depuis la carte « Colis & destinataire » ou le menu d'options du détail d'envoi, changement accepté par le serveur (`PUT /bids/{bidId}/recipient`) jusqu'à la remise (propriétés `phone_changed` : nouveau numéro, donc lien de suivi et code renouvelés, `status` : statut du colis avant le changement). Non émis sur un 409 (colis déjà remis). Jamais le nom ni le numéro |
| `recipient_replacement_requested` | RecipientReplacementCubit.request — le voyageur demande à l'expéditeur un autre destinataire après un refus (`POST /bids/{bidId}/recipient/replacement-request`, FLUTTER-E8), confirmé dans une feuille depuis la feuille de la tuile « Colis et destinataire » (`openTravelerTileSheet`) ou la feuille « Prévenir les destinataires ». Propriétés `status` (statut du colis) et `outcome` : `sent` (demande acceptée) ou `too_soon` (429, moins de 12 h après la précédente). Non émis sur un 409 ni une erreur réseau. Jamais le nom ni le numéro |
| `recipients_notify_opened` | NotifyRecipientsSheet.show — le voyageur ouvre la feuille « Prévenir les destinataires » de l'écran trajet (propriétés `count` : colis remis, en transit ou arrivés, `source` : `after_arrival` ouverture automatique après « Marquer arrivé », `manual` action « Prévenir les destinataires » de « À traiter » de l'écran : bouton de la grosse carte, ligne de la file ou bouton du pied collant `TripOwnerStickyBar`). Feuille nommée `trip-owner/notify-recipients` |
| `recipient_contacted` | contactRecipient — le voyageur contacte un destinataire depuis la feuille « Prévenir les destinataires » ou la vue voyageur d'un envoi (propriétés `channel` : `whatsapp`/`sms`/`call`, `status` du colis, `in_app` : le destinataire suit le colis dans Yadony). Jamais le numéro ni le nom |
| `recipient_conversation_opened` | ConversationOpenBloc._onRecipientOpen — conversation séparée voyageur ↔ destinataire ouverte ou créée (`GET /conversations/bid/{bidId}/recipient`), depuis le bouton « Message » du voyageur (feuille « Prévenir les destinataires », carte « Contacter le destinataire ») ou « Écrire au voyageur » de l'écran `/receptions/{bidId}` (propriété `role` : `traveler`/`recipient`). Non émis sur un refus (403/404). Jamais le nom ni le numéro |
| `tool_configured` | ToolsCompletionCubit._trackProgress — un des cinq outils (Hub Activités › Outils) passe de 0 à au moins un élément entre deux chargements successifs (propriétés `tool` : clé API, `ready`, `total`). Non émis au premier chargement d'une session : un outil déjà prêt n'émet rien |
| `tools_setup_completed` | ToolsCompletionCubit._trackProgress — le dernier outil est rempli, `ready == total` (propriété `total`). Une fois par transition, jamais pour un compte déjà complet à l'ouverture |
| `payment_card_saved` | CommissionMethodBloc._saveAndReload — carte enregistrée après le SetupIntent Stripe (propriété `context` : `commission`, la carte du voyageur pour la commission d'un paiement en espèces). Jamais le numéro ni la marque |
| `price_grid_item_added` | PriceGridBloc._onAdd — article ajouté à la grille de prix, confirmé par le serveur. Seulement pour une vraie création : un ajout d'un article déjà enregistré (même libellé normalisé, `normalizePriceLabel`), ou du même libellé arrivé pendant un ajout en cours (carte retouchée avant la réponse), devient une mise à jour de cet article au nouveau prix, sans événement. Propriétés (quand `PriceGridItemAddRequested.source` est renseigné, ce que font la feuille d'un objet de la vitrine, `PriceItemSheet`, et la feuille « Autre chose », `PriceOtherSheet`) : `source` (`catalog` objet de la vitrine, `custom` article libre, `route_suggestion` article libre dont le prix habituel de la route a été repris), `catalog_key` (clé de l'objet, `PriceItemKind.name` : `suitcase23`, `bag10`…, seulement pour `catalog`). Jamais le libellé ni le prix ; sans `source`, aucune propriété. Aussi PriceGridBloc._onSuggestionsAdd, un par article retenu, avec `source: route_suggestion` (« Ajouter » de la carte « Prix par article » de l'écran de succès d'un trajet publié) |
| `price_grid_created` | PriceGridBloc._onAdd / _onSuggestionsAdd — premier article d'une grille vide : l'outil « grille de prix » devient prêt |
| `bid_cancelled_before_payment` | BidBloc._onCancelBeforePaymentRequested — demande en attente de paiement annulée par l'expéditeur (`payment_method` : `stripe`/`mobile_money`, `already_cancelled`, `fallback` : `true` si le back ne connaît pas l'endpoint et que la demande est seulement masquée) |
| `bid_cancelled` | BidBloc._onCancelRequested — offre annulée avant la remise, confirmée par le serveur (propriétés `actor` : `sender`/`traveler`, `status` : statut de l'offre rendu). L'annulation après remise reste `cancel_after_handover_initiated` |
| `parcel_refused` | ParcelRefusalCubit.submit — le voyageur refuse un colis non conforme à la remise depuis « Le colis ne correspond pas » (menu d'options du détail d'envoi, ACCEPTED ou remis avant le départ), refus confirmé par le serveur (`POST /bids/{bidId}/refuse-parcel`) après l'envoi de la photo obligatoire. Propriétés `reason` (`content_mismatch`/`overweight`/`prohibited`/`other`), `status` (statut avant le refus), `payment_method`. Jamais le détail saisi |
| `parcel_refusal_failed` | ParcelRefusalCubit.submit — refus impossible (photo non envoyée, statut changé, 409 `parcel-refusal-locked` trajet parti). Propriétés `reason`, `error_code` |
| `bid_supplement_sheet_opened` | SupplementRequestCubit.load — feuille « Demander un supplément » ouverte depuis le menu d'options du voyageur (tuile visible si `supplementRequestAllowed`, quel que soit le moyen de paiement du colis) et options chargées (`GET /bids/{bidId}/supplements/options`). Propriétés `payment_method`, `status` |
| `bid_supplement_requested` | SupplementRequestCubit.submit — demande de supplément créée par le serveur (`POST /bids/{bidId}/supplements`) après l'envoi de la photo obligatoire. Propriétés `reason` (`grid_item`/`extra_weight`/`other`), `suggestion` (`grid_item`/`kg`/`custom`), `amount_bracket` (tranche du net, `analyticsAmountBracket`), `currency`, `payment_method`, et pour un colis payé en espèces `commission_source` (`wallet`/`card` : d'où la commission du supplément est prélevée au voyageur). Émis quand la demande est créée, après la 3DS de la carte commission le cas échéant. Jamais le montant exact ni le détail saisi |
| `bid_supplement_request_failed` | SupplementRequestCubit.submit / retryCommission — demande impossible (photo non envoyée, montant hors bornes, départ trop proche, demande déjà en cours, plafond atteint) ; en espèces aussi solde insuffisant (`supplement-commission-unfunded`), carte commission manquante (`commission-method-missing`) ou refusée (`supplement-commission-card-declined`), débit sans réponse (`supplement-commission-charge-failed`), 3DS abandonnée (`commission/3ds-interrupted`). Propriétés `reason`, `error_code` |
| `bid_supplement_viewed` | SupplementActionCubit.viewed — encart du supplément affiché dans le détail d'envoi, une fois par encart. Propriétés `role` (`sender`/`traveler`), `status` (statut du supplément). Côté voyageur, des frais à valider (`commissionPending`) ne sont plus un encart mais la tuile « Supplément de prix » de « À traiter » : l'événement part alors à l'affichage de la tuile (`travelerTodoViewed`, `TodoTileViewLog.logAll` de `TravelerDetailBody`), une fois par demande et par statut de la demande, avec `surface: tile` en plus ; le sheet de la tuile ne le réémet pas à l'ouverture. Les autres états gardent l'encart et sa mesure au montage, sans `surface` |
| `bid_supplement_withdrawn` | SupplementActionCubit.withdraw — le voyageur retire sa demande (`DELETE /bids/{bidId}/supplements/{id}`), confirmé par le serveur, depuis l'encart (demande proposée) ou le pied du sheet de la tuile « Supplément de prix » (frais à valider). Émis même si le sheet a été refermé pendant l'appel (cubit déjà fermé), comme `bid_amendment_cancelled`. Aucune propriété |
| `bid_supplement_declined` | SupplementActionCubit.decline — l'expéditeur refuse le supplément (`POST …/decline`), confirmé par le serveur. Propriété `payment_method` |
| `bid_supplement_action_failed` | SupplementActionCubit — retrait ou refus impossible (demande déjà traitée, expirée), propriété `action` `withdraw`/`decline` · SupplementPaymentCubit — paiement refusé à l'acceptation (`action: pay`, ex. `supplement-expired`, `supplement-payment-processing`, `stripe-unavailable`) ou confirmation après la feuille en échec (`action: confirm_payment`, non montrée à l'expéditeur, rapportée à Sentry : le webhook Stripe prend le relais). Les échecs de SupplementActionCubit partent même si le sheet de la tuile « Supplément de prix » a été refermé pendant l'appel (cubit déjà fermé). Propriétés `action`, `error_code` |
| `bid_supplement_payment_started` | SupplementPaymentCubit.pay — l'expéditeur paie le supplément d'un colis (bouton « Payer {brut} » de la barre du bas, après `requirePaymentAuth` pour la carte seulement : en mobile money la vérification est demandée par l'écran d'attente avant chaque dépôt), `POST /bids/{bidId}/supplements/{id}/accept` accepté. Carte : un PaymentIntent à présenter, `method: card`. Mobile money (PR A3) : supplément passé `PAYMENT_PENDING`, l'écran d'attente du supplément s'ouvre (`/bids/{bidId}/supplements/{id}/mobile-money/awaiting`), `method: mobile_money`. Propriétés `method`, `currency`, `amount_bracket`. Le paiement lui-même est tracé par la feuille (carte) ou par MobileMoneyPaymentBloc (mobile money), en `payment_*` avec `context: bid_supplement`, jamais réémis ici. Non émis quand le supplément était déjà payé (relecture directe) |
| `bid_supplement_cash_accepted` | SupplementPaymentCubit.pay — colis payé en espèces : l'expéditeur accepte le supplément depuis la feuille de confirmation (« Je remettrai {brut} en espèces », sans vérification locale), `POST …/accept` rend le supplément `PAID`. Propriétés `currency`, `amount_bracket`. Aucun argent ne passe par l'app : jamais de `payment_succeeded` |
| `bid_supplement_commission_resumed` | SupplementCommissionCubit.resume — « Valider le paiement » du pied du sheet de la tuile « Supplément de prix » (« À traiter », vue voyageur) sur une demande espèces restée en `COMMISSION_PENDING` (3DS abandonnée, débit sans réponse), après `requirePaymentAuth` : `…/commission/confirm` puis 3DS si redemandée. Propriété `outcome` : `proposed` / `pending` / `failed` |
| `handover_blocked_supplement` | Scan de remise (DEPART) refusé par le serveur en 409 `handover-supplement-pending` : un supplément attend l'expéditeur. Émis au premier refus de l'étape. `channel: direct` : envoi immédiat, par TrackingBloc._onScanSubmit (étape non gardée, message affiché) ou par OfflineSyncService.sendScheduled depuis l'onglet Suivi (affiché : étape retirée et message ; onglet quitté ou app en arrière-plan, `canShowRefusal: false` : étape gardée en file et renvoyée plus tard) ; `channel: offline` : rejeu de la file (OfflineSyncService.syncAll), étape gardée et renvoyée 5 min plus tard |
| `bid_amendment_sheet_opened` | AmendmentRequestCubit — Feuille « Modifier mon colis » ouverte. Propriété `rails_count` (moyens de paiement proposés). |
| `bid_amendment_requested` | AmendmentRequestCubit.submit (espèces, mobile money) / cardAuthorized (carte, après le blocage du montant) — demande de modification créée par le serveur. Propriétés `method` (`card`/`mobile_money`/`cash`), `added_kg`, `items_count`, `amount_bracket`, `currency`. |
| `bid_amendment_request_failed` | AmendmentRequestCubit (création ou devis refusé) — demande impossible. Propriété `error_code`. |
| `bid_amendment_viewed` | AmendmentActionCubit.viewed — encart de la modification affiché (`status` = valeur serveur, ex. `PROPOSED`) dans le détail d'envoi, une fois par écran. Propriétés `role` (`sender`/`traveler`), `status`. Côté expéditeur, une demande où il a un geste à faire (proposée ou autorisation carte en attente : annuler ; acceptée en mobile money : payer) n'est plus un encart mais la tuile « Modification du colis » de « À traiter » : l'événement part alors à l'affichage de la tuile (`senderTodoViewed`, `TodoTileViewLog.logAll` de `SenderDetailBody`), une fois par demande et par statut de la demande, avec `surface: tile` en plus ; le sheet de la tuile ne le réémet pas à l'ouverture. Une demande en commission chez le voyageur (`COMMISSION_PENDING`, l'expéditeur attend) ou close garde l'encart et sa mesure au montage, sans `surface`. |
| `bid_amendment_cancelled` | AmendmentActionCubit.cancel — l'expéditeur annule sa demande depuis le pied du sheet de la tuile « Modification du colis », confirmé par le serveur. Émis même si le sheet a été refermé pendant l'appel (cubit déjà fermé) ; de même pour `bid_amendment_action_failed`. Aucune propriété. |
| `bid_amendment_accepted` | AmendmentAcceptCubit.accept — le voyageur accepte la modification, confirmé par le serveur. Propriétés `method`, et en espèces `commission_source` (`wallet`/`card`). |
| `bid_amendment_declined` | AmendmentActionCubit.decline — le voyageur refuse la modification. Propriété `method`. |
| `bid_amendment_not_brought` | AmendmentActionCubit.notBrought — « Les kilos en plus ne sont pas là » : le voyageur déclare ne pas avoir apporté le complément d'une modification acceptée. Propriété `method`. |
| `bid_amendment_action_failed` | AmendmentRequestCubit.cardAuthorized (`confirm_authorization`) · AmendmentActionCubit (`cancel`/`decline`/`not_brought`) · AmendmentAcceptCubit (`accept`, `confirm_commission` pour « Finaliser la commission ») — action impossible. Propriétés `action` (`cancel`/`accept`/`decline`/`not_brought`/`confirm_authorization`/`confirm_commission`), `error_code`. |
| `bid_amendment_payment_started` | AmendmentRequestCubit.submit (carte) — le paiement de la modification démarre (autorisation carte ou dépôt mobile money). Propriété `method`. Le paiement lui-même est tracé en `payment_*` (`context: bid_amendment`). |
| `handover_blocked_amendment` | Scan de remise refusé par le serveur (409 `handover-amendment-pending`) : une modification attend le voyageur. Mêmes émetteurs et même propriété `channel` (`direct`/`offline`) que `handover_blocked_supplement` (code → événement : `handoverBlockedEvent`). |
| `handover_blocked_sender_noshow` | Scan de remise refusé par le serveur (409 `handover-sender-noshow-pending`) : la déclaration d'absence de l'expéditeur est contestée ou confirmée, l'équipe tranche. Mêmes émetteurs et même `channel` que `handover_blocked_supplement`, au premier refus de l'étape : `direct` (TrackingBloc, étape non gardée ; OfflineSyncService.sendScheduled, étape retirée si l'onglet Suivi affiche le message, gardée en file sinon) ou `offline` (rejeu de la file). Une étape gardée est renvoyée de plus en plus espacée (5 min, 15 min, puis toutes les heures, `senderNoShowRetryDelays`) et la bannière des scans en attente la compte à part (« attend la décision de l'équipe »). Une remise hors ligne rejouée après la clôture du colis reçoit 422 `bid-not-accepted` : étape retirée, message dans l'onglet Suivi (`SuiviClosedScansBanner`), sans événement |
| `recipient_message_tapped` | ConversationOpenBloc._onRecipientOpen — appui sur « Message » vers le destinataire (voyageur) ou « Écrire au voyageur » (destinataire), avant la réponse du serveur ; émis aussi quand l'ouverture est refusée (propriété `role` : `traveler`/`recipient`). `recipient_conversation_opened` ne part qu'au succès |
| `receptions_section_viewed` | ReceptionsCubit.load — section « Colis à recevoir » de l'onglet Suivi affichée (liste non vide), une fois par ouverture de l'onglet (propriétés `count`, `pending` : colis encore à confirmer). Jamais émis sur un back antérieur au lot 2 (404, section masquée) |
| `receptions_prompt_shown` | ReceptionsPromptCubit.loadFor — bandeau « Un colis vous attend » de l'accueil affiché (YADONY-FLUTTER-PROD-12) : `GET /receptions` lu une fois par compte à l'arrivée sur l'accueil (connexion, inscription), au moins un colis encore à confirmer (`PENDING`) dont le bandeau n'a pas été fermé sur l'appareil. Propriété `count`. Jamais émis sur un back sans la route (404) ni hors ligne. Jamais le prénom de l'expéditeur |
| `receptions_prompt_tapped` | ReceptionsPromptCubit.tap — bandeau touché : ouvre `/receptions/{bidId}` (un seul colis) ou l'onglet Suivi sur « Réceptions » (`/tracking?mode=suivre&segment=receptions`). Propriété `count`. La croix masque le bandeau pour ces colis (Hive `receptions_prompt_dismissed`), sans événement |
| `reception_opened` | ReceptionDetailCubit.load — écran `/receptions/{bidId}` chargé (section Suivi ou notification `RECIPIENT_PARCEL_*`), une fois par écran même après « Réessayer » (propriétés `link_status` : `PENDING`/`CONFIRMED`, `bid_status`). Jamais le nom, le numéro ni le code |
| `reception_confirmed` | ReceptionDetailCubit.confirm — « Oui, c'est pour moi » accepté par le serveur (`POST /receptions/{bidId}/confirm`), propriété `bid_status` |
| `reception_declined` | ReceptionDetailCubit.decline — « Ce n'est pas pour moi » confirmé dans la feuille de confirmation (FLUTTER-E8) puis accepté par le serveur (204), propriété `bid_status`. Non émis sur un 409 (colis déjà confirmé ailleurs) |
| `reception_withdrawn` | ReceptionDetailCubit.decline — « Me retirer de ce colis » confirmé dans la feuille de confirmation (FLUTTER-E8) puis accepté par le serveur (`POST /receptions/{bidId}/decline` sur un lien `CONFIRMED`, 204), tant que le colis est en cours (FLUTTER-9F). L'expéditeur et le voyageur reçoivent `RECIPIENT_WITHDRAWN`. Propriété `bid_status`. Non émis sur un 409 (`reception-not-withdrawable`, colis déjà livré) |
| `reception_traveler_rated` | ReceptionDetailCubit.rateTraveler — le destinataire confirmé note le voyageur depuis `/receptions/{bidId}` une fois le colis livré, note acceptée par le serveur (`POST /receptions/{bidId}/rating`, 201, FLUTTER-CA). Propriété `stars` (1 à 5). Non émis sur un 409 (`reception-already-rated`, `reception-rating-not-allowed`). Jamais le commentaire ni un identifiant |
| `parcel_deep_link_resolved` | ParcelLinkCubit.load — lien `yadony://colis/{id}` (bouton « Ouvrir dans Yadony » de la page publique du QR colis) : rôle de l'utilisateur sur le colis rendu par `GET /receptions/role/{id}` (propriété `role` : `sender`/`traveler`/`recipient`/`none`). Non émis sur une erreur. Jamais l'identifiant du colis |
| `screen_feedback_submitted` | Envoi du rapport 🐞 DonyFeedbackButton (propriétés `route`, `kind` : `bug`/`feedback`/`suggestion`, type choisi par le testeur sur les puces « Bug / Avis / Suggestion », `attachment_count` : captures jointes par le testeur, jamais leur contenu) |
| `profile_photo_updated` | AuthBloc._onAvatarUploadRequested() — upload photo de profil réussi |
| `profile_about_updated` | AuthBloc._onUpdateProfileRequested() — bio « À propos » renseignée |
| `vitrine_poster_submitted` | MyVitrineCubit.submitPoster — affiche de « Ma vitrine » (`/profile/vitrine`, GP Pro) envoyée à la vérification de l'équipe après « Placer l'affiche » (`/profile/vitrine/poster`, cadre glissé sur la photo gardée entière, `POST /me/vitrine/poster` avec `focalY`). Aucune propriété, jamais l'image |
| `vitrine_poster_submit_failed` | MyVitrineCubit.submitPoster — envoi refusé ou impossible. Propriété `error_code` (code métier du serveur, `http-<statut>` ou `unknown`) |
| `vitrine_tagline_saved` | MyVitrineCubit.saveTagline — phrase d'accroche enregistrée (`PUT /me/vitrine/tagline`, feuille nommée `vitrine/tagline`). Jamais le texte. Une phrase trop longue ou avec un numéro ou un lien est refusée dans l'app sans appel ni événement |
| `vitrine_tagline_save_failed` | MyVitrineCubit.saveTagline — refus du serveur ou envoi impossible. Propriété `error_code` (`vitrine-tagline-contact`…) |
| `gp_showcase_tab_selected` | GpProShowcaseCubit.selectTab — onglet de la vitrine d'un GP Pro touché (profil public d'un compte `gpPro`, `gp_pro_showcase_view.dart`). Propriété `tab` : `trips`/`prices`/`reviews`/`info`. Rien quand l'onglet est déjà affiché |
| `gp_showcase_action_tapped` | GpProShowcaseCubit.trackAction — bouton de la barre du bas de la vitrine touché, avant d'ouvrir la suite (choix du départ, demande `/bids/new` avec les articles choisis pré-remplis, question avant réservation ou proposition de s'abonner). Propriétés `action` (`send_parcel` / `choose_trip` quand des articles sont choisis dans l'onglet Prix / `message`), `items` (articles choisis), `trips` (départs ouverts). Ni identifiant ni prix |
| `public_reviews_opened` | UserReviewsCubit — ouverture de la bottom sheet « tous les avis » (propriété `rating_count`) |
| `reviews_filtered` | MyReviewsBloc._onStarFilterToggled — tap sur une ligne de distribution dans « Mes avis reçus » (propriété `stars`: note 1–5 ou `all` si filtre retiré) |
| `faq_question_opened` | FaqBloc — ouverture d’une réponse du Centre d’aide (propriétés `category`, `question_id`, identifiants non sensibles) |
| `faq_contact_requested` | FaqBloc — tap sur « Contacter le support » depuis le Centre d’aide |
| `support_ticket_created` | SupportBloc._onCreateRequested — ticket support créé avec succès (propriété `category`, énumération fermée backend ; `origin` quand la demande arrivait préremplie : `team_cancelled_parcel` pour « Contacter le support » d'un colis annulé par l'équipe, FLUTTER-R4 ; `phone_already_used` pour « Contacter le support » du bandeau d'un numéro déjà pris, YADONY-FLUTTER-PROD-Y ; `email_change` pour « Contacter le support » de l'écran Email d'un compte qui a déjà une adresse ; jamais le sujet ni le message) |
| `support_draft_opened` | SupportBloc._onDraftOpened — écran support ouvert avec une demande préremplie (`SupportTicketDraft` passé en `extra` de `/support`), avant toute saisie : `SupportHomeScreen` envoie `SupportDraftOpened` après la première frame. Propriété `origin` (`team_cancelled_parcel`, `phone_already_used`, `email_change`). Mesure l'ouverture, `support_ticket_created` l'envoi. Jamais le sujet ni le message |
| `support_ticket_message_sent` | SupportBloc._onMessageSendRequested — message utilisateur envoyé dans un ticket existant, avant rechargement du fil. Aucune propriété : le contenu ne part jamais dans l'analytics |
| `support_ticket_closed` | SupportBloc._onCloseRequested — demande fermée par l'utilisateur (« Fermer la demande » dans le fil, puis confirmation), confirmée par le serveur (`POST /support/tickets/{id}/close`). Le ticket passe à Résolu, définitivement. Aucune propriété |
| `support_ticket_hidden` | SupportBloc._onHideRequested — ticket résolu retiré de « Mes tickets » (bouton corbeille puis confirmation), confirmé par le serveur (`DELETE /support/tickets/{id}`, FLUTTER-9W). Le ticket reste visible du back-office. Aucune propriété |
| `support_attachment_added` | SupportBloc — image jointe uploadée avec succès dans un fil support. Aucune propriété : ni chemin, ni taille, ni contenu ne partent dans l'analytics |
| `support_whatsapp_card_shown` | SupportContactCubit.load — carte « Écrire sur WhatsApp » affichée en tête de l'écran Support ou du Centre d'aide : le numéro de l'équipe est réglé dans l'admin (`support_whatsapp_number`, `GET /config/support-contact`). Propriété `source` : `support` / `faq`, ou `chat` pour la ligne fine « Écrire au support Yadony » sous la bannière du trajet d'une discussion entre utilisateurs (`ChatSupportLine`, même cubit, message pré-rempli avec le trajet, jamais de nom), ou `shopping_copy_help` pour le lien « Besoin d'aide ? » de l'aide à la copie de la carte « Livrer chez » d'un achat en ligne (`ShoppingCopyHelp`, même cubit, message pré-rempli sans adresse ni nom, numéro jamais affiché). Non émis sans numéro ni sur un back sans la route. Jamais le numéro |
| `support_whatsapp_opened` | SupportContactCubit.openWhatsApp — bouton « Écrire sur WhatsApp » touché, ou lien « Besoin d'aide ? » de la carte « Livrer chez » (`source: shopping_copy_help`) (propriétés `source`, `outcome` : `whatsapp` WhatsApp ouvert sur la conversation avec l'équipe / `fallback` WhatsApp ne s'ouvre pas, la feuille « Contacter Yadony » s'affiche). Jamais le numéro |
| `support_contact_fallback_action` | SupportContactCubit — action de la feuille de repli « Contacter Yadony » (propriétés `action` : `call` / `sms` / `copy`, `opened` : l'application cible s'est ouverte, toujours vrai pour `copy`). Jamais le numéro |
| `assistant_opened` | AssistantBloc._onOpened — écran `/assistant` ouvert, `AssistantOpened` envoyé par l'écran lui-même (`AssistantScreen.initState`, `addPostFrameCallback`) d'après le paramètre d'URL `?source=`. Propriété `source` : `bubble` (bulle flottante, aussi la valeur par défaut d'une source inconnue) / `messages_header` (icône de l'en-tête de Messages). Le bouton de la bulle et l'icône ne l'émettent pas eux-mêmes, pour ne pas la doubler |
| `assistant_question_asked` | AssistantBloc._onQuestion — question de l'utilisateur envoyée à `POST /assistant/ask`. Propriétés `locale` (`fr`/`en`), `suggestion` (question choisie parmi les suggestions plutôt que saisie), `suggestion_kind` (seulement pour une puce proposée sous une réponse, FLUTTER-RD : `follow_up` question de suite / `discovery` autre partie de l'app) et `voice` (question dictée au micro de la barre de saisie, FLUTTER-RE, `AssistantVoiceCubit`). Jamais le texte de la question. « Réessayer » après un échec ne la réémet pas |
| `assistant_answer_received` | AssistantBloc._ask — réponse du back reçue (hors réponse périmée après « Nouvelle conversation »). Propriétés `answered` (l'assistant a su répondre), `provider` (fournisseur d'IA, identifiant technique), `actions_count` (boutons « Y aller » proposés) et `suggestions_count` (questions proposées sous la réponse, `suggestions` du back, 0 sur un back antérieur). Jamais le texte de la réponse |
| `assistant_action_tapped` | AssistantBloc._onAction (`matched: true`) — bouton « Y aller » d'une réponse touché, un écran de l'app correspond à la route. Propriété `route` (chemin d'écran de l'app, ex. `/settings/phone`, jamais de donnée utilisateur) |
| `assistant_action_unmatched` | AssistantBloc._onAction (`matched: false`) — action proposée par le back sans écran correspondant dans l'app, détectée à l'affichage de la réponse, une fois par message (`AssistantScreen`, qui émet l'événement vers le BLoC ; le bouton n'est pas montré). Propriété `route`. Sert à repérer les routes à ajouter au catalogue |
| `assistant_feedback` | AssistantBloc._onFeedback — pouce levé ou baissé sur une réponse. Propriété `value` : `up`/`down`. Retoucher le même pouce ne le réémet pas. Ni le texte de la réponse ni celui de la question |
| `assistant_escalated` | AssistantBloc._onEscalation — « Parler à un humain » : ticket créé dans Yadony Support avec l'échange recopié, confirmé par le serveur. Aucune propriété, ni texte ni identifiant du ticket. Le ticket passe par `SupportRepository` sans `SupportBloc` : `support_ticket_created` n'est pas émis, seul `assistant_escalated` mesure ce chemin. Non émis si la session a changé pendant l'envoi (déconnexion, autre compte) : le ticket de l'ancien compte n'est pas signalé au nouveau |
| `assistant_quota_reached` | AssistantBloc._ask — quota quotidien de questions atteint (429 du back). Aucune propriété |
| `assistant_screen_explained` | AssistantBloc._onScreenOpened — assistant ouvert depuis la bulle sur un écran qu'une fiche du back explique (`GET /assistant/screen`, ni IA ni quota) : l'explication et ses questions s'ajoutent à la conversation. Propriété `screen` : motif de route GoRouter (ex. `/bids/:bidId`), jamais d'identifiant |
| `assistant_screen_unexplained` | AssistantBloc._onScreenOpened — même ouverture, mais aucune fiche n'explique cet écran (204, back ancien ou injoignable) : rien ne s'affiche de plus. Propriété `screen` (motif de route). Sert à choisir les prochains écrans à expliquer |
| `assistant_quota_warning_shown` | AssistantBloc._ask — la réponse du back laisse 2 questions ou moins pour la journée (`remainingToday`, dès la 18e question sur 20) : un avertissement s'affiche sous la réponse, sans décompte permanent. Propriété `remaining` (2, 1 ou 0). Le blocage lui-même reste `assistant_quota_reached` |
| `assistant_parcel_choices_shown` | AssistantBloc._ask — la réponse propose des colis à choisir (question sur l'un de ses colis sans dire lequel, `parcels` du back, yadony-back `feature/assistant-colis`). Propriétés `count` (colis proposés, 5 au plus) et `active_count` (colis en cours parmi eux). Jamais le numéro, le trajet ni l'identifiant |
| `assistant_parcel_chosen` | AssistantBloc._onParcelChosen — colis touché parmi ceux proposés : la question est reposée avec son `parcelId`. Propriétés `role` (`SENDER`/`TRAVELER`/`RECIPIENT`), `active` (colis en cours) et `position` (place dans la liste, à partir de 0). Jamais le numéro, le trajet ni l'identifiant |
| `assistant_bubble_toggled` | SettingsScreen (section Assistant, interrupteur « Bulle de l'assistant ») — bulle flottante allumée ou éteinte, préférence enregistrée sur l'appareil. Propriété `enabled` (bool). Émis depuis l'écran (préférence locale sans BLoC métier). Remettre la bulle à sa place ne l'émet pas |
| `assistant_mascotte_shown` | AssistantBloc (`AssistantMascotteShown`, envoyé par `AssistantBubbleOverlay` via `AssistantBubble.onMascotteShown`) — la mascotte sort de la bulle flottante pour faire coucou et demander « Comment puis-je vous aider ? » (`AssistantMascottePeek`) : premier passage 1 min après l'affichage de la bulle, puis 3 min après la fin du premier, jusqu'à la première question posée à l'assistant (préférence Hive `assistant_question_asked`, posée par l'overlay dès qu'une question de l'utilisateur apparaît dans la conversation) ou jusqu'à deux passages vus en entier sans question (compteur Hive `assistant_mascotte_passes`, écrit à la fin de chaque passage ; un passage interrompu ne compte pas). Les deux préférences sont vidées avec la boîte `user_prefs` à la déconnexion. Jamais pendant un glissement de la bulle ni pendant l'aide de première fois. Propriété `count` : numéro du passage depuis le début (1 ou 2, lu dans le compteur Hive), pour mesurer la lassitude |
| `assistant_mascotte_tapped` | AssistantBloc (`AssistantMascotteTapped`) — mascotte ou phrase de la mascotte touchée, avant l'ouverture de l'assistant (`/assistant?source=bubble`, que l'écran mesure en `assistant_opened`). Aucune propriété |
| `ai_form_draft_opened` | AiFormDraftBloc (événement `AiFormDraftOpened`) — feuille « Créer avec l'IA » ouverte. Propriété `kind` (`trip`/`package_request`), commune à tous les `ai_form_draft_*`. Jamais le texte dicté ou saisi |
| `ai_form_draft_voice_used` | AiFormDraftBloc — un tour est parti de la dictée (et non du clavier). Propriété `kind` |
| `ai_form_draft_turn` | AiFormDraftBloc — réponse reçue pour un tour. Propriétés `kind`, `turns`, `missing_count` |
| `ai_form_draft_ready` | AiFormDraftBloc — tout est compris (`done`) ou limite de 8 tours. Propriétés `kind`, `turns`, `turn_limit` (bool) |
| `ai_form_draft_applied` | AiFormDraftBloc — « Remplir le formulaire » (ou « Remplir avec ce qui est compris ») touché. Propriétés `kind`, `fields_count` |
| `ai_form_draft_degraded` | AiFormDraftBloc — aucun fournisseur d'IA n'a répondu, ou l'assistant s'est éteint en cours de route. Propriété `kind` |
| `ai_form_draft_quota_exceeded` | AiFormDraftBloc — quota quotidien des formulaires IA atteint (429 `assistant-form-draft-quota-exceeded`). Propriété `kind` |
| `ai_consent_shown` | AiConsentService.markShown — feuille « Assistant IA : votre accord » (`AiConsentSheet.ensure`) ouverte avant le premier envoi à l'IA tierce (Apple 5.1.2(i)) : à l'ouverture de l'assistant (`AssistantScreen`) ou de « Créer avec l'IA » (`AiFormDraftLauncher.open`). Propriété `entry` : `assistant` / `form_trip` / `form_package_request`. Jamais émis une fois l'accord donné (clé Hive `ai_consent_granted`, vidée à la déconnexion) |
| `ai_consent_answered` | AiConsentService.answer — réponse à cette feuille (propriétés `granted`, `entry`). Fermer la feuille par geste vaut refus. Refus : rien n'est envoyé, l'assistant se referme, la feuille reviendra à la prochaine ouverture |
| `trip_matching_viewed` | PackageRequestSearchBloc._onFiltersChanged — chargement d'une recherche colis filtrée « Pour mes trajets » (propriété `count`) |
| `package_match_alert_toggled` | NotificationPrefsBloc._onPackageMatchAlertToggled — ligne « Nouveaux colis compatibles » des réglages de notifications (propriété `enabled`) |
| `announcements_inbox_opened` | AnnouncementsInboxBloc._onLoad — boîte « Annonces Yadony » chargée depuis la carte du sheet de notifications (propriétés `count`, `unread`), jamais le texte d'une annonce |
| `notification_detail_opened` | NotificationDetailCubit.load — écran de détail générique d'une notification chargé, réservé aux lignes sans deeplink (propriétés `type`, `category`), jamais le texte |
| `notification_pref_toggled` | NotificationPrefsBloc._onToggled — bascule d'une catégorie de push confirmée par le serveur (propriétés `pref`, `enabled`) ; non émis si l'écriture échoue |
| `subscription_push_toggled` | SubscriptionsBloc._onTogglePush — cloche d'un voyageur suivi, tracée avec l'état rendu par le serveur (propriété `enabled`). Ne mesure que le push : la notification reste inscrite au centre de notifications dans les deux cas |
| `subscription_removed` | SubscriptionsBloc._onUnsubscribe — désabonnement confirmé, après acquittement du serveur |
| `subscriptions_marked_all_seen` | SubscriptionsBloc._onMarkAllSeen — « Tout marquer comme vu » de l'en-tête (propriété `count` : pastilles réellement retirées). Non émis si l'appel échoue et que les pastilles reviennent |
| `subscription_last_trip_opened` | MesAbonnementsScreen — tap sur la ligne du dernier trajet d'une carte, raccourci vers l'annonce, distinct du tap sur la carte qui mène au profil du voyageur |
| `open_listings_viewed` | OpenListingsCubit.load — section « En cours » du profil d'un autre membre chargée (`GET /users/{id}/open-listings`, yadony-back #645), sur `/travelers/:id` (profil d'un voyageur suivi) et `/profile/public`. Propriétés `trip_count`, `request_count`. Non émis en cas d'échec ni sur un back sans la route (section masquée) |
| `open_listings_filter_changed` | OpenListingsCubit.selectFilter — filtre « Tout / Trajets / Demandes » de cette section touché (propriété `filter` : `all`/`trips`/`requests`). Le filtre n'apparaît que si le membre a les deux types d'annonces |
| `open_listings_toggled` | OpenListingsCubit.toggleExpanded — en-tête de la section « En cours » touché : la section se replie ou se déplie (propriété `expanded`, état après le geste), pour atteindre les avis plus bas dans la page. Dépliée par défaut ; le filtre choisi est gardé. Non émis avant le chargement |
| `open_listing_opened` | OpenListingsSection — carte de la section ouverte (propriété `kind` : `trip`/`request`). Jamais l'identifiant ni le membre consulté |
| `corridor_alert_toggled` | CorridorAlertListBloc._onToggle — actif/pause d'une alerte corridor (propriété `active`) |
| `corridor_alert_deleted` | CorridorAlertListBloc._onDelete — suppression d'une alerte corridor |
| `corridor_alert_created` | CorridorAlertFormCubit.submit() — création d'une alerte corridor |
| `corridor_alert_updated` | CorridorAlertFormCubit.submit() — édition d'une alerte corridor |
| `trip_space_alert_subscribed` / `trip_space_alert_unsubscribed` | TripSpaceAlertCubit.subscribe()/unsubscribe() — « Me prévenir si de la place se libère » sur la feuille d'un trajet complet, activé ou retiré, confirmé par le serveur (`PUT`/`DELETE /me/trip-space-alerts/{id}`, FLUTTER-JH). Non émis sur un échec ni sur le 409 `trip-not-full`. Aucune propriété |
| `favorites_opened` | FavoritesScreen.initState — ouverture du hub favoris |
| `recipient_picker_opened` | RecipientPickerSheet.initState — ouverture de la sheet de sélection destinataire |
| `recipient_selected` | RecipientBloc._onPicked — destinataire confirmé dans la sheet (propriété `source`: saved/phone_contact/new) |
| `recipient_created` | RecipientBloc._onCreated — destinataire ajouté au carnet |
| `recipient_default_set` | RecipientBloc._onDefaultSet — destinataire marqué par défaut |
| `recipient_invitation_sent` | InviteRecipientCubit.submit — invitation « destinataire Yadony » partie depuis la feuille « Ajouter un destinataire Yadony » du carnet (`POST /recipient-invitations`, 202 identique que le compte existe ou non), propriété `channel` : `phone`/`email`/`username` (identifiant Yadony, le cubit envoie `channel.name`). Non émis sur un 429 (quota) ni un 422. Jamais le numéro ni l'e-mail |
| `username_changed` | UsernameCubit.submit — identifiant Yadony changé depuis la feuille « Mon identifiant » (`PUT /auth/me/username` réussi), propriété `from_suggestion` : `true` si la saisie validée vient d'une puce de suggestion. Jamais la valeur de l'identifiant |
| `username_change_failed` | UsernameCubit.submit — changement refusé ou en échec, propriété `error_code` : slug du problème RFC 7807 (`username-taken`, `username-change-too-soon`, `username-reserved`...) ou `unknown`. Jamais la valeur de l'identifiant |
| `recipient_invitation_answered` | IncomingInvitationsCubit.accept()/decline() — l'invité répond à une demande depuis `/recipient-invitations`, réponse acceptée par le serveur (propriété `answer` : `accepted`/`declined`). Non émis sur le 409 `recipient-invitation-phone-required`. Jamais le prénom de l'expéditeur |
| `recipient_invitation_revoked` | SentInvitationsCubit.revoke() (`side: inviter`, « Annuler » d'une invitation envoyée du carnet) · IncomingInvitationsCubit.revoke() (`side: invitee`, « Retirer » un expéditeur autorisé), après le 204 du `DELETE /recipient-invitations/{id}` |
| `recipient_invitation_app_link_shared` | SentInvitationsCubit.trackAppLinkShared() — « Partager le lien de l'app » touché sur une invitation envoyée du carnet, à l'ouverture de la feuille de partage système (lien d'installation https://yadony.com). Aucune propriété : ni la cible, ni le canal choisi dans la feuille système |
| `recipient_designated_by_username` | DesignateYadonyUserCubit.choose — « Choisir » touché dans la feuille « Un utilisateur Yadony » (colis : formulaire d'envoi, négociation ou changement de destinataire), après une recherche réussie qui confirme `parcelDesignation`. Aucune propriété, jamais l'identifiant |
| `recipient_designation_by_username_failed` | DesignateYadonyUserCubit.committed — recherche refusée ou inutilisable : introuvable, soi-même, quota, route absente, échec technique, ou `parcel-designation-unavailable` (compte trouvé mais back sans la désignation de colis : le choix reste masqué pour la session). Propriété `error_code` seule, jamais l'identifiant |
| `activites_hub_trips_opened` / `activites_hub_envois_opened` / `activites_hub_demandes_opened` / `activites_hub_negotiations_opened` | ActivitesHubScreen — tap sur une tuile d'activité du hub. `activites_hub_envois_opened` porte la tuile « Mes colis », qui ouvre `/envois` (MesColisScreen : envois en route + demandes publiées) |
| `activites_hub_trip_create_opened` / `activites_hub_request_create_opened` | ActivitesHubScreen — CTA « Publier un trajet » / « Publier un colis » |
| `activites_hub_stats_period_changed` | ActivityStatsScreen (« Mes statistiques », `/announcements/stats`) — changement de période des statistiques. Les statistiques ont quitté le hub pour le menu ☰ ; le nom de l'événement est conservé pour garder l'historique |
| `activites_hub_stats_revenues_opened` / `activites_hub_stats_kg_sold_opened` / `activites_hub_stats_trips_opened` / `activites_hub_stats_parcels_opened` | ActivityStatsScreen._StatsGrid — tap sur une tuile de « Mes statistiques » (feuille Revenus, feuille Kg vendus, Mes trajets filtré Terminés, Mes colis filtré Livrés) |
| `activites_hub_stats_menu_opened` | ActivitesHubScreen._openMenu — entrée « Mes statistiques » de la feuille de menu ☰, qui ouvre l'écran des statistiques (`/announcements/stats`) |
| `activites_hub_flights_search_tapped` | ActivitesFlightsSection — bouton « Rechercher un vol » du bloc « Billets d'avion » du hub (flag `flights_enabled`), qui ouvre l'écran Billets prérempli (`/announcements/flights`) |
| `activites_hub_flights_see_all_tapped` | ActivitesFlightsSection — lien « Tout voir » du bloc « Billets d'avion », qui ouvre l'écran Billets |
| `activites_hub_flights_deal_opened` | ActivitesFlightsSection — mini-billet d'un bon plan touché dans le bloc « Billets d'avion » (propriété `discount_percent`) ; l'écran Billets s'ouvre et lance la recherche du bon plan (`flights_deal_opened` suit, émis par le cubit) |
| `activites_hub_flight_alerts_opened` | FlightAlertsCubit.trackHubOpened — ligne « Alertes prix vols » en tête des Outils du hub (flag `flights_enabled`, compte connecté) touchée, qui ouvre « Mes alertes » (`/flights/alerts`). Propriété `state` : `hit` (une alerte active a trouvé un prix sous son seuil), `no_hit` (des alertes, rien sous le seuil), `empty` (aucune alerte). Ni trajet ni prix. Le billet « Créer » de l'état vide ouvre la feuille de création sans émettre cet événement (`flights_alert_created`, source `hub`, suit si l'alerte est créée) |
| `activites_hub_menu_opened` | ActivitesHubScreen._openMenu — bouton burger du header, à l'ouverture de la feuille de menu (`ActivitesMenuSheet`). Émis même si la feuille est refermée sans choisir : c'est l'entrée de l'entonnoir |
| `activites_hub_search_opened` | ActivitesHubScreen._openMenu — entrée « Suivre un colis » de la feuille de menu (l'ancien bouton du header a été remplacé par le burger), qui ouvre l'onglet Suivi en mode Suivre (`/tracking?mode=suivre`) |
| `activites_hub_scan_opened` | ActivitesHubScreen._openMenu — entrée « Scanner un colis » de la feuille de menu, qui ouvre l'onglet Suivi en mode Valider (`/tracking?mode=valider`) |
| `activites_hub_settings_opened` | ActivitesHubScreen._openMenu — entrée « Paramètres » de la feuille de menu |
| `activites_hub_wallet_opened` | ActivitesHubScreen._openMenu — entrée « Portefeuille » de la feuille de menu |
| `activites_hub_history_opened` / `activites_hub_help_opened` / `activites_hub_alerts_opened` / `activites_hub_templates_opened` / `activites_hub_addresses_opened` / `activites_hub_recipients_opened` | ActivitesHubScreen — tuiles de la section Outils, et entrées correspondantes de la feuille de menu du burger (même événement des deux côtés : c'est la destination qui est mesurée, pas le chemin) |
| `activites_hub_tools_completion_loaded` | ToolsCompletionCubit.load — `GET /users/me/tools-completion` réussi (propriétés `ready`, `total`), non émis en cas d'échec |
| `activites_hub_tools_cta_tapped` | ActivitesHubScreen._onToolCta — tap sur le CTA de la carte « Publiez en 3 taps » (propriété `tool` : clé API de l'outil ouvert) |
| `profile_menu_opened` | ProfileScreen._openMenu — bouton burger de l'en-tête de l'onglet Moi, à l'ouverture de la feuille de menu (`ProfileMenuSheet`). Émis même si la feuille est refermée sans choisir : c'est l'entrée de l'entonnoir |
| `profile_menu_edit_opened` / `profile_menu_settings_opened` / `profile_menu_export_opened` | ProfileScreen._openMenu — entrées « Modifier le profil » (`/profile/edit`), « Paramètres » (`/settings`) et « Télécharger mes données » (`/settings/data`) de la feuille de menu. Ces trois destinations n'ont plus d'autre chemin depuis l'onglet Moi : le crayon du header et la tuile Paramètres ont été retirés |
| `profile_menu_gp_pro_opened` | ProfileScreen._openMenu — entrée « GP Pro » de la feuille de menu, qui ouvre `/profile/gp-pro` (candidature GP Pro). Aucune propriété |
| `gp_pro_application_opened` | GpProCubit.load — écran de candidature GP Pro (`/profile/gp-pro`) chargé, une fois par instance (propriété `status` : état de la candidature, valeur `wire`) |
| `gp_pro_application_submitted` | GpProCubit.submit (`source: profile`) — candidature acceptée par le serveur. Propriétés `source`, `frequency` (valeur `wire`), `document_count`, `has_commercial_name` (booléen, jamais le nom commercial) |
| `gp_pro_application_cancelled` | GpProCubit.cancel — candidature annulée, confirmée par le serveur. Aucune propriété |
| `gp_pro_application_failed` | GpProCubit.submit — candidature refusée ou impossible (réseau, 422 `gp-pro-business-incomplete`…). Propriété `error_code` seule : jamais la raison sociale, le numéro d'entreprise ni le pays saisis |
| `gp_pro_resigned` | GpProCubit.resign — « Redevenir particulier » accepté (`POST /gp-pro/resign`, aussi quand le back répond 409 `gp-pro-not-active` : le voyageur n'est déjà plus GP Pro). Aucune propriété |
| `gp_pro_resign_failed` | GpProCubit.resign — retrait refusé ou impossible, propriété `error_code` seule |
| `profile_gp_pro_row_tapped` | ProfileGpProSection — ligne « GP Pro » du Profil (entre Argent et Ma réputation) touchée, ouvre `/profile/gp-pro`. Propriété `state` : `none` (Devenir GP Pro), `open` (demande en cours), `active` (badge accordé). Jamais d'information d'entreprise |
| `company_stores_viewed` | StoresBloc._onListRequested (`StoresListRequested(trackView: true)`, posé par la route `/profile/stores`) — écran « Mes magasins » chargé (Moi › GP Pro › Mes magasins, société seulement). Propriété `count` (magasins actifs). Ni nom, ni adresse, ni téléphone. La ligne du profil lit aussi la liste sans rien tracer |
| `company_stores_load_failed` | StoresBloc._onListRequested (`trackView: true`) — lecture des magasins en échec sur l'écran. Propriété `error_code`. Un back sans la fonction (404) n'est pas tracé : l'écran se referme sans erreur |
| `company_store_archived` | StoresBloc._onArchiveRequested — magasin archivé après confirmation, accepté par le serveur. Aucune propriété |
| `company_store_archive_failed` | StoresBloc._onArchiveRequested — archivage refusé ou impossible. Propriété `error_code` (`store-in-use` : départ ou arrivée d'un trajet en cours, `unknown`…) |
| `company_store_saved` | StoreFormCubit.submit — magasin créé (`/profile/stores/new`) ou modifié (`/profile/stores/:id/edit`), accepté par le serveur. Propriétés `mode` (`create`/`edit`), `has_phone`, `open_days` (0 à 7), `max_ranges` (plages du jour qui en a le plus). Jamais le nom, l'adresse ni le téléphone |
| `company_store_save_failed` | StoreFormCubit.submit — création ou modification refusée ou impossible. Propriétés `mode`, `error_code` (`store-limit-reached`, `store-hours-invalid`, `store-phone-invalid`…) |
| `company_store_form_invalid` | StoreFormCubit.submit — « Enregistrer » touché avec des champs à corriger, rien n'est envoyé. Propriété `fields` : champs en cause séparés par des virgules (`name`, `address`, `city`, `phone`, `hours`), jamais leur valeur |
| `company_team_viewed` | TeamBloc._onListRequested (`TeamListRequested(trackView: true)`, posé par la route `/profile/team`) — écran « Mon équipe » chargé (Moi › GP Pro › Mon équipe, société seulement). Propriétés `count` (membres, demandes à confirmer comprises) et `pending` (demandes à confirmer). La ligne du profil lit aussi l'équipe (membres seuls, une fois les magasins reçus) sans rien tracer. Jamais de prénom, de pseudo ni de téléphone |
| `company_team_load_failed` | TeamBloc._onListRequested (`trackView: true`) — lecture de l'équipe en échec sur l'écran. Propriété `error_code`. Un back sans la fonction (404) n'est pas tracé : l'écran se referme sans erreur |
| `company_team_member_confirmed` / `company_team_member_rejected` | TeamBloc — « Confirmer » / « Refuser » d'une carte « À confirmer » (personne qui a accepté un lien d'invitation), accepté par le serveur. Propriété `role` (`traveler`/`storekeeper`) |
| `company_team_member_removed` | TeamBloc._onRemoveRequested — « Retirer de l'équipe » (ou « Annuler l'invitation » d'une invitation par pseudo sans réponse) confirmé dans le dialogue puis accepté par le serveur. Propriétés `role`, `status` (`accepted`/`invited`) |
| `company_team_store_changed` | TeamBloc._onStoreChangeRequested — magasin d'un magasinier changé (menu du membre, ou carte « À confirmer » dont le magasin a été archivé). Aucune propriété |
| `company_team_invite_link_revoked` | TeamBloc._onRevokeRequested — « Annuler » d'un lien de la section « Liens envoyés ». Aucune propriété, jamais d'URL ni de jeton |
| `company_team_action_failed` | TeamBloc — confirmation, refus, retrait, changement de magasin ou annulation de lien impossible. Propriétés `action` (`confirm`/`reject`/`remove`/`change_store`/`revoke_link`), `error_code` (`store-not-active` : magasin archivé, la demande reste à confirmer ; `company-member-state` / `company-member-not-found` : l'équipe est relue) |
| `company_team_invite_link_shared` | InviteLinksCubit.shareByWhatsApp — feuille « Ajouter une personne » (nommée `team/add-member`) : lien d'invitation créé (`POST /company/invite-links`) puis message prêt ouvert dans WhatsApp (`wa.me`), ou feuille de partage du système si WhatsApp ne s'ouvre pas. Propriétés `role` (`traveler`/`storekeeper`), `channel` (`whatsapp`/`share_sheet`). Jamais l'URL ni le jeton |
| `company_team_invite_link_failed` | InviteLinksCubit.shareByWhatsApp — lien non créé (`invite-link-limit-reached`…). Propriété `error_code` |
| `company_team_member_invited` | InviteLinksCubit.inviteByUsername — « Chercher par pseudo » puis « Envoyer l'invitation », accepté par le serveur (`POST /company/members`). Propriété `role`. Jamais le pseudo |
| `company_team_invite_failed` | InviteLinksCubit.inviteByUsername — invitation refusée. Propriété `error_code` (`user-not-found` : message sous le champ ; `company-member-self`, `company-invitation-cooldown`, `company-invitation-limit`, `company-member-exists`…) |
| `company_team_activity_viewed` | MemberActivityBloc (`MemberActivityRequested(trackView: true)`, route `/profile/team/:linkId/activity`) — activités d'un membre chargées. Propriétés `count` (étapes de la première page), `has_more` |
| `company_team_activity_load_failed` | MemberActivityBloc — activités illisibles. Propriété `error_code`. Un back sans la fonction n'est pas tracé : l'écran se referme |
| `company_invite_link_opened` | `handleInviteDeepLink` (`lib/app/invite_deep_link.dart`, appelé par `app.dart` avant les autres liens) — lien d'invitation d'équipe ouvert dans l'app : `https://yadony.com/i/{jeton}` (App Link / lien universel) ou `yadony://invite?token=` (bouton « Ouvrir dans Yadony » de la page `/i/`). Le jeton est gardé 7 jours dans `PendingInviteTokenStore` (SharedPreferences), jamais dans une route : l'aperçu s'ouvre sur `/invite`, retenu par la porte des liens pendant la connexion ou l'inscription, et rouvert après une connexion (`InviteSessionWatcher`, `shouldResumeInviteAfterSignIn`) ; effacé à la déconnexion (le compte suivant ne voit jamais l'invitation d'un autre). Un second lien pendant l'aperçu remplace l'écran (`inviteReplacesTop`), jamais empilé ; le cubit accepte toujours le jeton lu à l'ouverture de l'aperçu. Propriétés `signed_in`, `valid` (jeton au bon format). Jamais le jeton |
| `company_invite_preview_viewed` | InviteAcceptCubit.load — aperçu d'un lien valide affiché (`/invite`, écrans 20 à 23 : « {société} vous invite », rôle, magasin, « Accepter » / « Refuser » empilés). Identité lue en direct sur l'`AuthBloc` (pendant la relecture du profil au retour de la vérification, aucun bouton ; vérifiée : « Accepter »). Identité non vérifiée (maquette Lien-identite) : encadré ambre « Vérifiez d'abord votre identité », « Vérifier mon identité » puis « Plus tard » empilés à la place d'« Accepter » / « Refuser ». Propriété `role` (`traveler`/`storekeeper`). Ni société ni magasin |
| `company_invite_verify_tapped` | InviteAcceptCubit.verifyIdentityTapped — « Vérifier mon identité » de l'aperçu touché : la vérification s'ouvre (`/kyc/verify?next=%2Finvite`) et revient sur l'aperçu, jeton gardé. Propriété `role` |
| `company_invite_invalid` | InviteAcceptCubit — lien expiré, déjà utilisé ou annulé (tout 410, quel que soit le code), fonction absente, ou aucun jeton gardé : écran unique `/invite/invalid` (« Ce lien ne marche plus », « Demandez un nouveau lien à la société. », note « Invité par pseudo ? Ouvrez Moi. ») ; fonction absente : `?reason=unavailable`, texte neutre « Cette invitation n'est pas disponible pour le moment. », jeton gardé. Lien invalide : jeton effacé. Écran 25 : « Fermer » puis « Contacter le support » empilés. Propriété `reason` (`invalid`/`unavailable`/`missing`) |
| `company_invite_accepted` | InviteAcceptCubit.accept — lien accepté (`POST /company/invite-links/by-token/{jeton}/accept`, 204), jeton effacé, écran « En attente de la société » (`/invite/waiting`, trois étapes : compte, identité, confirmation). Propriété `role` |
| `company_invite_kyc_required` | InviteAcceptCubit.accept — 422 `kyc-required` : la vérification d'identité s'ouvre (`/kyc/verify?next=%2Finvite`) et revient sur l'aperçu, jeton gardé. Propriété `role` |
| `company_invite_refused` | InviteAcceptCubit.refuse — « Refuser » touché : l'aperçu se ferme tout de suite (jeton de cet aperçu oublié), puis `POST /company/invite-links/by-token/{jeton}/refuse` (204, le back révoque le lien ; chemin masqué `by-token/:token/refuse` dans les journaux et Sentry). Ancien back ou magasins éteints (404), lien déjà invalide (410), panne ou sans réseau : refus local comme avant, aucun message d'erreur. Un second toucher n'envoie rien. Propriétés `role`, `outcome` (`sent`/`unavailable`/`invalid`/`error` ; `local` sans jeton lu, rien envoyé). Jamais le jeton |
| `company_invite_failed` | InviteAcceptCubit — aperçu illisible (`stage: preview`, « Réessayer », jeton gardé) ou acceptation refusée (`stage: accept` : `company-member-exists`, `invite-self` ferment l'aperçu et effacent le jeton ; panne passagère : message, l'aperçu reste). Propriété `error_code` |
| `company_invitation_banner_shown` | CompanyInvitationsCubit.load (`trackBanner: true`, posé par `CompanyInvitationBannerHost` en tête de Moi) — bannière « {société} vous invite » ou « {n} invitations d'équipe » affichée, une fois par écran : au moins une invitation par pseudo attend (`GET /company/invitations`). Sans invitation, back ancien (404) ou en échec : rien, Moi reste identique. Propriété `count` |
| `company_invitation_answered` | CompanyInvitationsCubit.answer — « Accepter » ou « Refuser » de la feuille d'une invitation par pseudo (`team/invitation`, ouverte par la bannière, l'écran `/profile/invitations` ou la notification `COMPANY_INVITATION` / `yadony://invitation?linkId=`), accepté par le serveur. Un magasinier sans identité vérifiée peut accepter ; la feuille le prévient que l'identité sera demandée pour scanner. Propriétés `answer` (`accepted`/`refused`), `role` |
| `company_invitation_answer_failed` | CompanyInvitationsCubit.answer — réponse refusée ou impossible, l'invitation reste (`company-member-state`, `company-member-not-found` : la liste est relue). Propriétés `action` (`accept`/`refuse`), `error_code` |
| `store_work_block_shown` | MembershipsCubit.load — bloc « Je travaille pour {société} » affiché en tête d'Activités (maquette 11) : l'utilisateur est magasinier d'au moins un magasin actif (`GET /me/memberships`), ou voyageur d'équipe dont la ligne « Mes trajets à faire » s'affiche (route du back présente et détail du premier trajet lisible : un 404 du détail, drapeau des magasins éteint, masque la ligne). Une fois par écran. Propriété `stores` (nombre de magasins, 0 pour un bloc de voyageur seul). Sans équipe, sur un back sans la fonction (404) ou en échec : rien ne s'affiche, rien n'est tracé. Jamais de nom de société ni de magasin |
| `store_work_parcels_opened` | MembershipsCubit.trackParcelsOpened — tuile « Colis à recevoir » ou « Colis à livrer » du bloc touchée, ouvre « Colis du magasin » (`/work/stores/:storeId/parcels?tab=…`). Propriété `tab` (`to_receive`/`to_deliver`) |
| `store_work_scan_opened` | MembershipsCubit.trackScanOpened (`source: activities`, tuile « Scanner un colis » du bloc) · StoreParcelsBloc (`StoreParcelsScanTapped`, `source: store_parcels`, bouton du bas de « Colis du magasin ») — le mode Valider de Suivi s'ouvre sur le magasin en route poussée (`/tracking/store/:storeId`, retour vers l'écran d'origine, onglet Suivi inchangé) : la feuille liste ses colis « À recevoir », `getMyAnnouncements` n'est jamais appelé |
| `carrier_trips_opened` | MembershipsCubit.trackCarrierTripsOpened — ligne « Mes trajets à faire » du bloc « Je travaille pour {société} » touchée (voyageur d'équipe, ligne présente seulement si `GET /me/carrier-assignments` existe côté back), ouvre `/work/carrier-trips`. Ligne affichée seulement si le détail du premier trajet se lit : `MembershipsCubit` sonde `GET /me/carrier-assignments/{id}` en parallèle des compteurs des magasins (la sonde ne les retarde pas) ; un 404 ou la route absente (drapeau des magasins éteint) masque la ligne, une panne passagère la garde. Propriété `count` (trajets confiés par cette société). Jamais d'identifiant |
| `carrier_trips_viewed` | CarrierTripsCubit.load — « Mes trajets à faire » chargé (maquette 12), une fois par écran. Propriété `count` |
| `carrier_trips_load_failed` | CarrierTripsCubit.load (`screen: list`) · CarrierTripDetailCubit.load (`screen: detail`) — lecture en échec (pas sur un back sans la route, ni sur un 404 du trajet). Un 404 du détail ouvert depuis la liste (trajet connu, détails fermés par le back) donne l'état `detailsPending` : en-tête du trajet et « Les détails de ce trajet ne sont pas encore disponibles. », sans bouton ni événement ; ouvert sans la liste (lien direct), le même 404 donne « Ce trajet n'est plus à faire », sans événement. Propriété `error_code` |
| `carrier_trip_opened` | CarrierTripDetailCubit.load — « Mon trajet » chargé (maquette 32, `/work/carrier-trips/:announcementId`), une fois par écran. Propriétés `parcels` (nombre), `departure_store`, `arrival_store` (booléens). Ni nom, ni téléphone, ni montant (le modèle ne les lit pas). `parcels` ne compte que les colis Yadony ; les colis hors Yadony de l'écran (`TripExternalParcelsCubit`) et « Ajouter un colis » ont leurs propres événements `external_parcel_*` |
| `carrier_trip_action_tapped` | CarrierTripDetailCubit.schedule — « J'ai pris les colis » (lot `handover_batch`, magasin de départ et colis reçus) ou « Je suis arrivé » (lot `arrived_batch`, colis Yadony en route avec un magasin d'arrivée, ou colis hors Yadony à bord d'un trajet parti, même sans magasin d'arrivée) touché et programmé (10 s pour « Annuler », file hors ligne, un seul lot en attente par geste). Propriété `action` (`took`/`arrived`). L'envoi est mesuré par `suivi_step_validated` (`method: batch`) |
| `carrier_trip_action_failed` | CarrierTripDetailCubit.onOutcome — lot du voyageur refusé à l'envoi. Propriétés `action`, `error_code` |
| `store_parcels_viewed` | StoreParcelsBloc (`StoreParcelsRequested(trackView: true)`, posé par la route) — « Colis du magasin » chargé. Propriétés `tab`, `count` (colis de la page), `has_more`. Ni numéro, ni nom, ni téléphone |
| `store_parcels_tab_changed` | StoreParcelsBloc — onglet « À recevoir » / « À livrer » touché. Propriété `tab` |
| `store_parcels_searched` | StoreParcelsBloc — recherche par numéro ou prénom faite, 400 ms après la dernière touche. Propriété `matches` (colis trouvés). Jamais le texte saisi |
| `store_parcels_load_failed` | StoreParcelsBloc — liste ou page suivante illisible. Propriété `error_code` (`wrong-store` : « Vous ne travaillez plus pour ce magasin »). Un back sans la fonction (404) n'est pas tracé : l'écran se referme |
| `store_parcel_identified` | StoreScanCubit.lookUp — colis scanné (QR) ou saisi (numéro sous la caméra) par un magasinier dans l'onglet Suivi de son magasin (`/tracking/store/:storeId`), passage trouvé : la feuille « Colis scanné » (passages 1 et 3, `store/departure-received` / `store/arrival-received` ; passage 2, `store/handover`) ou « Colis déjà reçu » (`store/already-received`) s'ouvre. Passage tiré de la liste « À recevoir » (colis accepté = passage 1 ; colis `HANDED_OVER` avec `side: DEPARTURE`, pastille « Reçu, à remettre » = passage 2 sans lire les étapes, avec « Remettre les {n} colis » quand `announcementId` est donné et `tripParcelCount` > 1 ; colis remis ou en route côté arrivée = passage 3), sinon des étapes du colis (`GET /tracking/{bidId}/events`) ; un numéro absent de la liste (ancien back : colis remis au magasin de départ) est retrouvé par `GET /tracking/search`. Un 403 de ces lectures ouvre « Mauvais magasin », avec le nom de `expectedStoreName` (`wrong-store`) ou sans nom (403 générique) ; `storekeeper-kyc-required` ouvre « Vérifier mon identité ». Depuis T9, la liste « À livrer » (colis arrivé côté arrivée) et un colis reçu au magasin d'arrivée sans livraison (`STORE_ARRIVAL` sans `ARRIVEE`) ouvrent le passage 4 (« Livrer le colis », `/tracking/store/:storeId/deliver/:bidId`), jamais « Colis déjà reçu » ; un colis déjà livré (`ARRIVEE`) ouvre « Colis déjà livré » (`store/already-delivered`). Propriétés `method` (`qr`/`manual`), `passage` (`departure_receive`/`handover`/`arrival_receive`/`deliver`/`already_delivered`), `source` (`list`/`steps`). Jamais le numéro ni l'identifiant |
| `store_parcel_identify_failed` | StoreScanCubit.lookUp — colis scanné ou saisi sans passage possible : introuvable, sans réseau et absent de la liste déjà lue, lecture refusée. Propriétés `method`, `reason` (`not_found`/`offline`/`wrong_store`/`kyc_required`/`error`), `error_code` (`none` sans erreur du back) |
| `store_passage_confirmed` | StoreScanCubit.confirm — « Colis reçu », « Remettre ce colis » ou « Remettre les {n} colis » touché : le geste est programmé dans la file de l'onglet (10 s pour « Annuler », file Hive avec `offlineTimestamp` sans réseau) et son envoi se mesure en `suivi_step_validated`. Propriétés `passage`, `batch` (lot du trajet, proposé seulement quand le back donne `announcementId` et `tripParcelCount` sur la ligne du colis) |
| `store_passage_already_done` | StoreScanCubit.onOutcome — rejeu 200 d'un passage déjà fait (`DEPART` ou `STORE_ARRIVAL`, `TrackingEventModel.replayed`) : écran « Colis déjà reçu » (maquette 28), avec l'heure et l'auteur (`actorName`, prénom et initiale tels que donnés par le back) ; rejeu 200 d'une remise au voyageur (`TRANSIT`) : écran « Déjà remis » (`store/already-handed-over`), `passage: handover`. Propriété `passage` |
| `store_passage_refused` | StoreScanCubit.onOutcome — envoi d'un passage refusé : 403 `wrong-store` (écran « Mauvais magasin », maquette 29, magasin attendu `expectedStoreName`) ou `storekeeper-kyc-required` (feuille « Vérifiez votre identité », nommée `store/kyc-required`). Le message d'erreur habituel de l'onglet n'est pas affiché en plus. Propriété `error_code` |
| `store_parcel_delivered` | StoreDeliveryCubit.submit — colis livré au destinataire par un magasinier (passage 4, écran « Livrer le colis » `/tracking/store/:storeId/deliver/:bidId`, ouvert par le scan d'un colis « À livrer » dans l'onglet du magasin ou par une ligne « À livrer » de « Colis du magasin ») : code à 6 chiffres tapé sur le pavé, « Colis livré » puis « Oui, livrer le colis » dans la feuille « Confirmer la livraison » (`store/confirm-delivery`), `POST /tracking/{bidId}/confirm-delivery` accepté. Jamais en file hors ligne. Propriété `attempt` (essai, 1 à 3). Ni numéro, ni code, ni nom. Le voyageur garde son écran de remise (`ScanConfirmScreen`) sans cette feuille |
| `store_delivery_failed` | StoreDeliveryCubit.submit — livraison au magasin refusée ou impossible : code faux (« Il vous reste N essais »), code bloqué après 3 essais (l'expéditeur en crée un nouveau), sans réseau (le code reste saisi, rien en file), autre refus. Propriétés `error_code` (`code-incorrect`, `code-blocked`, `code-expired`, `OFFLINE`…) et, pour un code faux ou bloqué, `remaining` (essais restants : extension `remainingAttempts` si le back la donne, sinon le nombre du message du back, sinon le décompte local ; 0 une fois bloqué) |
| `store_recipient_notify_failed` | `notifyStoreRecipient`, appelé par StoreDeliveryCubit.notifyRecipient (lien « Prévenir par WhatsApp » de « Livrer le colis ») et StoreScanCubit.notifyRecipient (feuille « Prévenir {prénom} », `store/notify-recipient`, ouverte après l'envoi d'un « Colis reçu » au magasin d'arrivée quand la ligne « À livrer » relue porte `canNotifyRecipient`) — WhatsApp ne s'ouvre pas. L'URL `wa.me` est demandée au toucher seulement (`GET /company/stores/{storeId}/parcels/{bidId}/notify-link`) puis ouverte par `ContactLinkLauncher`. Propriétés `reason` (`not_opened`, `not_notifiable` 422/403/404, `offline`, `error`), `error_code` (`none` sans erreur du back). Jamais l'URL ni le numéro. La réussite part en `recipient_notified` avec `source: store` |
| `store_parcel_issue_reported` | ParcelIssueCubit.submit — « Signaler un problème » au guichet (lien sous « Colis reçu » des passages 1 et 3, feuille `store/parcel-issue`, maquette 13) : un des quatre motifs, photo facultative (`POST /reports/photos`), `POST /reports/parcel-issue {bidId, reason, photoKey?, side}` accepté. 201 : la feuille se ferme, message « Problème signalé » ; 200 (le même déjà ouvert) : la feuille le dit, sans second message. Propriétés `reason` (`PARCEL_DAMAGED`/`PARCEL_OPENED`/`WRONG_PARCEL`/`PARCEL_MISSING`), `side` (`DEPARTURE`/`ARRIVAL`), `has_photo`, `already_reported` |
| `store_parcel_issue_failed` | ParcelIssueCubit.submit — signalement au guichet refusé ou impossible (photo non envoyée, 403 `wrong-store`…). Propriétés `reason`, `error_code` |
| `store_scan_name_search_opened` | StoreScanCubit.nameSearchOpened — « Chercher par nom » touché sous la saisie du numéro : « Colis du magasin » s'ouvre (`/work/stores/:storeId/parcels`), sa recherche lit le prénom. Aucune propriété |
| `trip_store_chosen` | TripStoresCubit.storeChosen — magasin choisi dans la section « Mes magasins » d'une feuille d'adresse du formulaire d'un trajet (étape « Lieux et capacité », société seulement ; la feuille garde son comportement pour tout autre compte). Propriétés `side` (`departure`/`arrival`), `mode` (`create`/`edit`). Ni nom ni adresse |
| `trip_carrier_saved` | CarrierPickerCubit.confirm — « Voyageur du trajet » enregistré depuis « Gérer mon trajet » (ligne de l'écran du trajet ou entrée du menu ⋮, feuille nommée `trip/carrier`, `PUT /announcements/{id}/carrier`). Propriété `has_carrier` (faux pour « Aucun voyageur »). Rien quand le choix n'a pas changé. À la création, le choix part avec le trajet (`announcement_created.with_carrier`) |
| `trip_carrier_save_failed` | CarrierPickerCubit.confirm — voyageur du trajet refusé par le serveur, message dans la feuille. Propriété `error_code` (`trip-already-started`, `carrier-locked-parcel-remitted`, `carrier-not-member`, `carrier-kyc-required`, `weekly-limit-reached`…) |
| `traveler_status_declared` | TravelerStatusCubit.chooseIndividual — « Particulier » déclaré depuis la feuille « Vous voyagez en tant que ? » ou l'écran de blocage. Propriété `status` (`INDIVIDUAL`). « GP Pro » n'est pas une déclaration : c'est la demande GP Pro |
| `traveler_status_declare_failed` | TravelerStatusCubit.chooseIndividual — déclaration refusée ou impossible, propriétés `status` et `error_code` (`unknown` sans code métier) |
| `publish_blocked_shown` | PublishBlockedCubit.start — écran `/trips/publish-blocked` vu (limite mensuelle de trajets atteinte). Propriétés `reason` (`STATUS_REQUIRED`/`LIMIT_REACHED`/`GP_PRO_PENDING`) et `source` (`gate` : point d'entrée « Créer un trajet », `publish_error` : publication refusée par le back) |
| `publish_eligibility_failed` | PublishGateCubit.start / PublishBlockedCubit.refresh — lecture de `GET /travelers/me/publishing-eligibility` en échec (réseau, serveur) ; la publication n'est jamais bloquée pour autant. Propriété `error_code` seule. Un 404 (ancien back) n'est pas tracé |
| `gp_pro_document_added` | GpProCubit — pièce justificative envoyée avec succès (propriété `doc_type`, valeur `wire`). Jamais le fichier ni son nom |
| `gp_pro_document_removed` | GpProCubit — pièce justificative retirée, confirmée (propriété `doc_type`) |
| `tax_info_opened` | TaxInfoCubit.load — écran « Informations fiscales » (`/profile/tax-info`, déclaration DAC7) chargé, une fois par instance (propriétés `solicitation` : `SOLLICITER`/`DEJA_FOURNI`/`NE_PAS_SOLLICITER`, `provided` : booléen). Jamais le numéro fiscal, la TVA ni leur longueur |
| `tax_info_saved` | TaxInfoCubit.submit — informations fiscales acceptées par le serveur (`PUT /travelers/me/tax-info`). Propriété `edit` (booléen : modification d'informations déjà fournies). Aucune valeur saisie |
| `tax_info_save_failed` | TaxInfoCubit.submit — enregistrement refusé ou impossible (422 `tax-info-invalid`, 404 `dac7-disabled`, réseau). Propriété `error_code` seule |
| `tax_info_later` | « Plus tard » touché : TaxInfoCubit.later (propriété `source: screen`, l'écran se ferme) ou TaxInfoPromptCubit.dismiss (`source: banner`, bannière du Profil masquée pour la session). Rien n'est enregistré, aucune conséquence |
| `profile_tax_info_tapped` | TaxInfoPromptCubit.trackTapped — bannière (`variant: banner`, voyageur concerné) ou ligne « Informations fiscales » (`variant: row`, informations déjà fournies) du Profil touchée, ouvre `/profile/tax-info` |
| `gp_pro_badge_tapped` | GpProInfoSheet (`initState`, `addPostFrameCallback`) — badge GP Pro touché, feuille d'explication ouverte. Propriété `surface` (énumération fermée) : `bid_negotiation` (seulement quand l'identifiant de l'autre partie est inconnu, sinon la carte entière mène au profil), `sender_sheet`, `traveler_sheet`, `sender_public_profile`, `public_profile`. Les autres emplacements du badge (cartes, en-têtes, listes) sont non interactifs : le tap appartient à leur conteneur |
| `profile_header_tapped` | ProfileScreen — tap sur l'avatar ou le nom de l'en-tête de l'onglet Moi, ouvre « Modifier le profil » (`/profile/edit`), raccourci vers la même destination que l'entrée du menu (FLUTTER-9X) |
| `profile_photo_viewed` | ProfilePhotoViewer.show — photo de profil ouverte en grand depuis « Modifier le profil » (tap sur l'avatar quand une photo existe, FLUTTER-9Y). Aucune propriété |
| `profile_languages_picked` | SpokenLanguagesSheet — liste déroulante des langues parlées validée depuis « Modifier le profil » (FLUTTER-9Z), avant l'enregistrement du profil (propriétés `count` : langues retenues, `custom_count` : langues saisies par « Autre langue »). Jamais le nom des langues saisies |
| `profile_menu_logout_tapped` | ProfileScreen._openMenu — entrée « Se déconnecter » de la feuille de menu, avant le dialogue de confirmation (la déconnexion effective reste `AuthLogoutRequested`) |
| `profile_menu_delete_opened` | ProfileScreen._openMenu — entrée « Supprimer mon compte » de la feuille de menu, à l'ouverture de `DeleteAccountBottomSheet` (la demande effective reste `account_deletion_requested`). L'entrée est masquée quand une suppression est déjà en cours |
| `traveler_bids_filter_applied` | TravelerBidsBloc._onFilterChanged — chips « À traiter / Acceptées / Terminées » de l'écran Demandes (propriété `filter`) |
| `home_search_mode_changed` | HomeScreen._onModeChanged — bascule du sélecteur de mode Trajets/Colis (propriété `mode`) ; le mode par défaut dérivé de l'intention n'émet pas cet événement |
| `home_cross_discovery_tapped` | HomeScreen._onCrossDiscoveryTap — bascule proposée depuis l'état vide (propriétés `from_mode`, `count`) |
| `home_map_marker_tapped` | HomeScreen (`_trackMapMarker`, `onClusterTapped`) — tap sur un point de la carte de l'accueil. Propriétés `mode` (`trips`/`parcels`) et `kind` : `trip` (marqueur d'un trajet), `package_request` (marqueur d'une demande), `cluster` (groupe de trajets, avec `cluster_size`). Jamais la ville ni l'identifiant. Un marqueur de trajet ne fait que sélectionner le trajet : la carte-résumé s'affiche au-dessus de la pastille « Liste », et son tap ouvre la fiche (`home_card_opened`, `source: map`) |
| `home_carousel_swiped` | `NearMePackageRequestCarousel` (`onSwiped`) — glissement de l'utilisateur dans le carrousel « Près de moi » du mode Colis (propriétés `mode`, `position` : rang atteint à partir de 0). Les trajets n'ont plus de carrousel : un marqueur ouvre une carte-résumé. Le recalage automatique sur un marqueur touché (`_recentering`) n'est pas compté |
| `home_card_opened` | HomeScreen — fiche ouverte depuis l'accueil (propriétés `source` : `map` carte-résumé d'un marqueur (mode Trajets) ou marqueur de demande (mode Colis), `carousel` carrousel « Près de moi » du mode Colis, `list` liste plein écran ; `mode` ; `kind` : `trip`/`package_request`). Compare les trois chemins vers une fiche |
| `home_sheet_snapped` | HomeScreen (`_reportSheetSettled`) — l'écran s'est posé sur l'autre vue, 400 ms après la fin du mouvement : carte plein écran ou liste plein écran (propriétés `size` : `map` carte / `full` liste, `from` : vue précédente, absent à la première, `auto` : ouverture directe en liste à la première arrivée de la session plutôt que geste). Les positions traversées en glissant ne sont pas comptées |
| `home_series_card_shown` | HomeScreen (`_trackSeriesCardShown`) — carte de trajet de la liste affichée avec d'autres départs du même voyageur sur le même trajet (`otherDates`), une fois par trajet et par écran, après l'image. Propriétés `count` (autres départs), `mode`. Jamais l'identifiant |
| `home_series_dates_opened` | HomeScreen (`_openSeriesDatesSheet`) et HomeHubCubit.seriesDatesOpened — liste des autres départs d'un trajet ouverte. Propriétés `count`, `source` : `more_chip` (pastille « +N » de l'accueil actuel, feuille `SeriesDatesList`), `banner` / `card` (nouvel accueil, recherche `fromHub` : bandeau « Aussi les… » `SeriesBanner` ou toucher de la carte d'un trajet à plusieurs départs, feuille « Les N départs de … » `showSeriesDeparturesSheet`, une carte par départ, nommée `home/series-departures`), `hub_card` (carte du carrousel du nouvel accueil), `mode`, `experience`. Le choix d'un départ reste `home_card_opened` avec `kind: trip_series_date` (recherche). Les cartes du nouvel accueil (`TravelerCard(hubStyle: true)`) portent « J'aime / Partager / Favoris » en toutes lettres (`TripCardActions(labeled: true)`) |
| (test A/B de l'accueil) | Tous les événements de l'accueil passés par `HomeScreen._trackHome` (`home_card_opened`, `home_sheet_snapped`, `home_map_marker_tapped`, `home_carousel_swiped`, `home_series_*`) portent `experience` : `control` / `test`, groupe du flag PostHog multivarié `accueil-nouvelle-experience` (`HomeExperienceCubit`, singleton GetIt, lu une fois par session à l'ouverture de l'accueil par `FeatureFlagsService`, `lib/core/services/feature_flags_service.dart`). Le flag est relu à chaque session et prime : PostHog rend toujours la même variante à la même personne, et un changement fait dans PostHog s'applique au lancement suivant. **Arrêt d'urgence : passer le flag à 100 % `control`** (l'éteindre ne suffit pas : le SDK rend `null`, comme un flag pas encore chargé). La dernière variante reçue est gardée dans Hive (`home_experience_v1`, `user_prefs`, vidée à la déconnexion) et ne sert que de secours quand le flag ne répond pas (mesure inactive, hors ligne, pas encore chargé, plus de 2 s) ; le flag est alors relu au prochain affichage de l'accueil. Sans variante ni secours : `control`. `getFeatureFlag` envoie `$feature_flag_called`, l'exposition lue par l'expérience PostHog. Lot 1 : mesure seulement, les deux groupes voient le même accueil |
| `home_hub_service_tapped` | Nouvel accueil (`HomeHubScreen`, groupe `test` seulement, `HomeEntryScreen` choisit l'écran du premier onglet) — service touché dans la rangée « Nos services » ou la feuille « Tous les services » (`openHubService`, `home_hub_services.dart`). Propriétés `service` (`HubService.analyticsName`), `source` (`row`/`sheet`), `soon` (Shopping : rien ne s'ouvre, message « Bientôt disponible sur Yadony »), `mode`, `experience: test` |
| `home_hub_all_services_opened` | `showHubAllServices` — « Tout voir » de « Nos services », feuille `home/all-services`. Propriétés `mode`, `experience` |
| `home_hub_actions_shown` | `_HubActionsSection` — bloc « En ce moment » affiché, seulement quand une action attend la personne (demandes reçues à traiter `TravelerBidsLoaded.pendingCount`, discussions de prix où c'est à elle `negotiationsShortcutCounts(...).awaitingMe`), une fois par écran ; jamais pour un visiteur. Propriétés `count`, `requests`, `negotiations`, `experience` |
| `home_hub_action_tapped` | Bouton d'une ligne de « En ce moment » (« Voir » → `/demandes`, « Répondre » → `/negotiations`). Propriétés `action` (`requests`/`negotiations`), `count`, `experience` |
| `home_hub_results_see_all` | « Voir les N voyageurs / colis » ou « Voir tout » du carrousel (5 premiers résultats sans filtre) : la recherche complète s'ouvre sur `/home/recherche` (`?mode=parcels` en mode voyage, `HomeScreen(initialMode:)`). Propriétés `mode`, `count`, `source` (`button`/`header`), `experience`. La liste porte en haut une flèche de retour (sans texte, lue « Retour »), la barre de recherche et les favoris (`HomeFavoritesButton`). Le choix du mode du nouvel accueil part en `home_search_mode_changed` avec `source: hub` |
| `home_hub_offer_tapped` | Carte « Invitez vos proches » de « Nos offres » → `/profile/referral`. Propriétés `offer` (`referral`), `experience` |
| (recherche depuis le nouvel accueil) | `HomeScreen(fromHub: true)` sur `/home/recherche` : liste toujours en premier, poignée et glissement inactifs (hauteur minimale de la feuille à 1 tant que « Carte » n'a pas été touché, `_hubMapRequested`), pastille de retour « Trajets » / « Colis » au lieu de « Liste », rangée du haut « ← Accueil » (`HomeHubBackButton`, `pop` ou `go('/home')`) + barre de recherche, sans favoris, « + » ni cloche. Aucun événement propre : `home_sheet_snapped` (avec `experience: test`) mesure carte et liste comme avant |
| `home_publish_sheet_opened` | HomePublishButton — bouton rond « + Publier » de la rangée du haut de l'accueil, à côté de la cloche (FLUTTER-B8), utilisateur connecté seulement : ouvre la feuille de choix (propriété `active_role` : `sender`/`traveler`). Différent du bouton flottant `home_publish_parcel_tapped` retiré en #442 |
| `home_publish_tapped` | HomePublishButton — choix retenu dans cette feuille, juste avant de pousser `/parcels/send-intro` ou `/trips/publish-intro` (propriétés `choice` : `parcel`/`trip`, `active_role`) |
| `home_matching_trips_filter_toggled` | HomeScreen — filtre « Pour mes trajets » du mode Colis posé ou retiré (propriétés `active`, `active_trips` quand le nombre est connu, `source` : `user` pastille ou écran de recherche / `default` activation d'office à l'ouverture du mode Colis pour un voyageur qui a un trajet actif et n'a jamais retiré le filtre / `success_screen` ouverture depuis « Voir les colis pour ce trajet »). Retirer le filtre soi-même mémorise le refus (Hive `home_matching_trips_opted_out`), le reposer le lève |
| `settings_flights_visibility_changed` | FlightsVisibilityCubit.setVisible — interrupteur « Afficher les billets d'avion » de Paramètres › Apparence (visible seulement avec le flag `flights_enabled`), préférence propre à l'appareil (Hive `flights_visible`, activée par défaut). Éteinte, le hub Activités masque le bloc « Billets d'avion » et la ligne « Alertes prix vols » et ne charge plus leurs données ; les routes `/flights...` (deep links, notification d'alerte prix) restent ouvertes. Propriété `visible` (bool) |
| `settings_flights_alerts_pause_prompt` | FlightAlertsPauseCubit.pause/keep/dismiss — réponse à la feuille « Mettre aussi vos alertes prix en pause ? », ouverte quand l'utilisateur coupe « Afficher les billets d'avion » avec au moins une alerte prix active (`GET /me/flight-alerts`). Sans alerte active, ou si la lecture échoue (hors ligne), rien n'est proposé et le masquage reste acquis. Propriétés `active_count`, `choice` : `pause` / `keep` (« Garder les alertes ») / `dismiss` (feuille fermée par geste, vaut garder). Réafficher les billets ne relance rien |
| `settings_flights_alerts_paused` | FlightAlertsPauseCubit.pause — alertes actives coupées une à une (`PATCH /me/flight-alerts/{id}`, `active=false`), propriétés `count` (réussies) et `failed` (refusées, à réessayer depuis « Mes alertes prix »). Ni trajet ni prix |
| `accessibility_setting_changed` | AccessibilityBloc — un réglage d'accessibilité est modifié (propriétés `setting`, `value`) ou réinitialisation complète (`setting: reset`) |
| `trip_marked_arrived` | AnnouncementBloc._onTripMarkArrivedRequested() — voyageur marque son trajet arrivé à destination (action « Arrivé à destination » de « À traiter » : grosse carte, file ou pied collant, proposée seulement sur un trajet parti `IN_PROGRESS` avec un colis remis ou en transit, feuille nommée `trip-owner/mark-arrived`) |
| `arrival_instructions_updated` | AnnouncementBloc._onArrivalInstructionsUpdateRequested() — édition des instructions de retrait après le marquage initial (feuille nommée `trip-owner/arrival-instructions` ; la feuille du report du trajet est nommée `trip-owner/reschedule`) |
| `trip_price_suggestion_loaded` | TripPriceSuggestionCubit.load — prix conseillés de la route chargés à l'étape « Prix & conditions » d'un trajet (création ou modification). Propriétés `has_kg_price` (médiane du back présente), `sample_size_bracket` (`0`/`1-2`/`3-9`/`10-49`/`50+`, jamais le compte exact), `items_count`, `source` (`backend` ou `fallback` : back ancien 404, hors ligne, route trop peu fréquentée), `currency`. Jamais les villes |
| `trip_price_adjusted` | TripPriceSuggestionCubit.priceAdjusted — prix au kilo monté ou baissé d'un pas (« − / + »). Propriétés `direction` (`up`/`down`), `from_suggested` (le prix valait le prix conseillé avant le geste) |
| `trip_price_reset_to_suggested` | TripPriceSuggestionCubit.priceResetToSuggested — lien « Revenir au prix conseillé ». Propriété `source` (`backend`/`fallback`) |
| `trip_item_prices_opened` | TripPriceSuggestionCubit.itemPricesOpened — ouverture de l'écran des prix par article (grille du profil) depuis l'étape prix. Émis aussi par l'écran 7 « Des prix par article ? » du parcours en neuf écrans (`ItemPricesStep` ; `step` : interrupteur allumé sans grille, `card_edit` : « Modifier mes prix »). Propriétés `source` (`step` : « Ajouter mes prix », `card_edit` : « Modifier »), `suggested_items_count` |
| `trip_published_item_prices_shown` | TripPublishedItemPricesCubit.start / _resolve — carte « Prix par article » de l'écran de succès d'un trajet tout juste publié (création, trajet direct ou voyage à étapes, hors brouillon et modification ; `TripPublishedItemPricesCard`, dans `extra` de `DonySuccessScreen` au-dessus de la carte de série) affichée. Propriétés `variant` (`filled` : le trajet publié porte des prix par article, rappelés en pastilles « Libellé · prix » / `proposal` : grille du profil vide, 2 à 4 prix pratiqués sur la route proposés avec « Modifier » et « Ajouter » / `none` : grille vide sans prix de route (back ancien, hors ligne, devise du trajet différente de la grille), seul « Ajouter mes prix »), `suggestions_count`. Non émis quand la carte reste masquée (grille illisible, ou grille déjà remplie alors que le trajet n'en porte pas). Jamais les villes ni les prix |
| `trip_published_item_prices_added` | TripPublishedItemPricesCubit.gridLoaded — « Ajouter » de cette carte : prix de la route ajoutés à la grille du profil par `PriceGridBloc` (`PriceGridSuggestionsAddRequested`, qui émet aussi `price_grid_item_added` `source: route_suggestion` et `price_grid_created`). Propriété `count` (articles dans la grille ensuite). La grille est figée sur le trajet à la publication (`snapshotToAnnouncement`) : ces prix valent pour les trajets suivants, la carte le dit |
| `trip_published_item_prices_add_failed` | TripPublishedItemPricesCubit.gridFailed — ajout refusé ou impossible, la proposition reste avec un message. Propriété `error_code` (`AppException.code`, sinon `unknown`) |
| `trip_published_item_prices_edit_opened` | TripPublishedItemPricesCubit.editOpened — vitrine « Mes prix par article » (`/profile/price-grid`) ouverte depuis cette carte (« Modifier », avec les prix proposés passés via `extra` : prix de départ des cartes correspondantes ou cartes « pas prises » de plus, jamais ajoutés sans un toucher du voyageur ; « Ajouter mes prix » ou « Voir mes prix », sans prix de route). La grille est relue au retour. Aucune propriété |
| `trip_kg_price_added_on_edit` | TripPriceSuggestionCubit.kgPriceAddedOnEdit — modification d'un trajet publié sans prix au kilo (prix par article seuls) : lien « Ajouter un prix au kilo » touché, la carte − / + apparaît au prix conseillé et le trajet sera enregistré en MIXED avec ce prix. Aucune propriété |
| `trip_kg_price_removed_on_edit` | TripPriceSuggestionCubit.kgPriceRemovedOnEdit — même écran : lien « Retirer le prix au kilo » touché, le trajet repart sans prix au kilo (envoi identique à avant : mode d'origine). Aucune propriété |
| `trip_publish_blocked_payment` | AnnouncementFormBloc._onPublishBlockedPayment — publication d'un trajet arrêtée faute de moyen de paiement coché (section paiement en orange). Propriété `action` (`publish` : aperçu en création, `save` : modification, `draft` : brouillon serveur). Le parcours en neuf écrans l'émet aussi (`TripWizardCubit.ensurePaymentMethod`, « Publier mon trajet » ou « Enregistrer en brouillon » de la feuille de confirmation `trip-create/publish-confirm` du récapitulatif, écran 9, avec tous les moyens éteints ou indisponibles : carte « Comment voulez-vous être payé ? » en orange), avec `action` `publish` / `draft` et `flow: wizard` en plus |
| `trip_negotiable_toggled` | AnnouncementFormBloc._onNegotiableChanged — bascule « J'accepte les propositions de prix » de l'étape Prix & Conditions du wizard de publication d'un trajet (propriété `enabled`), émis aussi depuis l'étape Prix & conditions de l'écran modèle de trajet (même bloc `AnnouncementFormBloc`) |
| `trip_item_prices_toggled` | AnnouncementFormBloc._onItemPricesToggled — interrupteur « Ajouter ces prix à ce trajet » de la carte « Vos prix par article » (propriété `enabled`) ; éteint, le trajet part au kilo seulement. Parcours en neuf écrans : `TripWizardCubit.setItemPrices`, interrupteur « Vos prix par article » de l'écran 7 (`ItemPricesStep`) ou « Non, c'est bon comme ça » qui les écarte (`declineItemPrices`, `enabled: false` seulement s'ils étaient inclus), propriétés `enabled` et `flow: wizard`. Émis au geste du voyageur seulement : la valeur d'office (GP Pro ou société qui a déjà une grille, `itemPricesDefaultOn`) n'émet rien, et un interrupteur allumé sans grille ouvre la vitrine « Mes prix par article » (prix de la route montrés comme prix habituels des cartes, rien d'ajouté sans un toucher du voyageur) et n'émet qu'à son retour, si la grille a été enregistrée |
| `trip_negotiation_opened` | BidNegotiationBloc._onOpen — l'expéditeur ouvre le mode négociation depuis le second CTA « Proposer un prix » du détail du trajet (propriété `announcement_id`). Aucun appel réseau : c'est l'entrée de l'entonnoir, mesurée même si aucune proposition n'est envoyée |
| `trip_negotiation_proposed` | BidNegotiationBloc._onPropose — première proposition de prix envoyée avec succès (propriétés `announcement_id`, `has_custom_items`, `custom_item_count`, `payment_method` : mode choisi à l'étape « Comment veux-tu payer ? », `STRIPE`/`CASH`/`MOBILE_MONEY`). Ni description, ni destinataire, ni montant : seul le motif de négociation est mesuré. Propriété `parcel_kind: shopping` en plus pour un achat en ligne seulement (absente pour un colis ordinaire), et dans ce cas `shopping_parcel_created` |
| `trip_negotiation_countered` | BidNegotiationBloc._onCounter — contre-offre acceptée par le serveur (propriétés `bid_id`, `round`, `actor`: `sender`/`traveler`). `actor` est dérivé du `role` servi par le fil (`TRAVELER`/`SENDER`), jamais de `netEur`. Le voyageur contre-propose en net (`proposedNetEur`, FLUTTER-NS) : le montant envoyé ne change pas l'acteur |
| `trip_negotiation_accepted` | BidNegotiationBloc._onAccept — l'une des parties accepte le prix en discussion (propriétés `bid_id`, `round`, `actor`) |
| `trip_negotiation_rejected` | BidNegotiationBloc._onReject — l'une des parties refuse et clôt le fil (propriétés `bid_id`, `round`, `actor`) |
| `trip_negotiation_payment_started` | BidNegotiationBloc._onCheckout — l'expéditeur lance le paiement d'un accord scellé côté carte depuis le fil, `POST /bids/{bidId}/negotiation/checkout` accepté (propriété `bid_id`). Un accord en espèces (`PENDING`) ne l'émet jamais : c'est le voyageur qui règle la commission par le geste existant |
| `trip_liked` | TripLikesCubit.toggle — ajout d'un j'aime sur une carte de trajet (cœur défini dans `trip_like_button.dart`, `TripLikeButton`, que la ligne d'actions `trip_card_actions.dart` pose sous la carte), émis seulement APRÈS la réponse du serveur (`PUT` like). Aucune propriété. Jamais émis sur le retour arrière d'un échec, ni si la réponse arrive après un `reset()` (changement de compte), ni pour un visiteur |
| `trip_unliked` | TripLikesCubit.toggle — retrait d'un j'aime, émis seulement APRÈS la réponse du serveur (`DELETE` like). Aucune propriété. Mêmes exclusions que `trip_liked` |
| `trip_like_failed` | TripLikesCubit.toggle — l'appel like/unlike échoue (l'état optimiste est annulé puis l'erreur est relancée à l'appelant). Propriété `error_code` (`AppException.code`, `unknown` sans code). Jamais émis si l'échec arrive après un `reset()` |
| `trip_like_login_prompted` | TripLikesCubit.trackLoginPrompted — un visiteur sans session réelle touche le cœur (`TripLikeButton`) OU l'icône de partage de la carte (`trip_card_actions.dart`) et reçoit l'`AuthRequiredSheet`. Aucune propriété : le motif (`like` ou `share`) ne change que le texte de la feuille, il n'est pas mesuré. Jamais émis pour un utilisateur connecté |
| `trip_card_share_tapped` | TripLikesCubit.trackShareTapped — tap sur l'icône de partage d'une carte de trajet par un utilisateur connecté, à l'ouverture de l'affiche (`openTripPoster`, qui émet ensuite `trip_poster_opened`). Aucune propriété. Jamais émis pour un visiteur (c'est alors `trip_like_login_prompted`) ; le partage lui-même reste mesuré par `trip_poster_shared` |
| `trip_poster_opened` | TripPosterScreen.initState — ouverture de l'affiche partageable d'un trajet, depuis le détail propriétaire, pour un visiteur depuis l'icône de partage de l'en-tête de la feuille « Détail du trajet », ou, pour un utilisateur connecté, depuis l'icône de partage de la carte du trajet (ligne d'actions `trip_card_actions.dart`, précédée de `trip_card_share_tapped`). Propriété `shared_by_owner` (bool) |
| `trip_poster_shared` | TripPosterScreen — partage de l'image via la feuille système (`action: share`) ou enregistrement galerie (`action: save`) ; non émis si le partage est annulé |
| `trip_poster_link_copied` | TripPosterScreen — tap sur « Copier le lien » ou « Copier la légende ». Le canal réel est porté par le lien lui-même (`?c=lien` / `?c=post` / `?c=partage`, `?c=qr` pour le QR code imprimé sur l'affiche), pas par une propriété : il doit survivre au partage hors de l'app |
| `gallery_save_failed` | GallerySaveService.save (`lib/core/services/gallery_save_service.dart`) — enregistrement d'une image dans la galerie refusé ou en échec, depuis l'affiche d'un trajet, celle d'une demande ou le QR code du colis (YADONY-FLUTTER-PROD-T). Propriétés `context` (`trip_poster`/`trip_poster_group`/`package_request_poster`/`bid_qr`), `stage` (`request_access`/`write`) et `error_code` (`access_denied`/`not_enough_space`/`not_supported_format`/`unexpected`/`unknown`). Accès refusé : message dédié avec « Ouvrir les Réglages ». Doublé d'un `AppLog` (warn, ou error avec capture Sentry pour une erreur inattendue) |
| `package_request_poster_opened` | PackageRequestPosterScreen.initState — ouverture de l'affiche partageable d'une demande d'envoi (succès de publication « Partager mon affiche », « Partager » de « Ma demande », ou, pour un voyageur, icône de partage de la fiche publique de la demande). Propriété `shared_by_owner` (bool) |
| `package_request_poster_shared` | PackageRequestPosterScreen — partage de l'image via la feuille système (`action: share`) ou enregistrement galerie (`action: save`) ; non émis si le partage est annulé |
| `package_request_poster_link_copied` | PackageRequestPosterScreen — tap sur « Copier le lien » ou « Copier la légende ». Comme pour le trajet, le canal voyage dans le lien (`?c=lien` / `?c=post` / `?c=partage` / `?c=qr` pour le QR code imprimé sur l'affiche) |
| `search_composer_opened` | SearchComposerBloc._onStarted() — déclenché par `SearchComposerStarted`, émis depuis `SearchComposerScreen.initState` (`addPostFrameCallback`) à l'ouverture de l'écran de composition de recherche, avant le premier comptage sur les filtres hérités de l'onglet (propriété `mode`) |
| `search_submitted` | HomeScreen._openComposer() — retour de l'écran de composition de recherche (bouton « Rechercher »). Aussi HomeHubCubit.searchSubmitted (nouvel accueil, groupe `test`) : la barre de recherche de l'accueil ouvre directement l'écran de recherche, et sa validation ouvre la liste `/home/recherche` déjà filtrée (`extra` : `HomeSearchFilters`), avec `source: home_hub` et `experience: test` en plus. Ce sont les seuls points d'émission : les chips et feuilles de filtres ne l'émettent pas, ils passent par `search_filter_applied` / `search_filter_cleared` (propriétés `mode`, `filter_count`). `came_from_phrase` a disparu avec le bloc « En une phrase », retiré (2 % des recherches validées du test du 27/09 au 12/10) |
| `search_filter_applied` | HomeScreen._trackFilterDiff — un filtre passe d'inactif à actif, quel que soit le chemin (chip, feuille de filtres, composeur, bascule « Pour mes trajets »). Propriétés `filter` (énumération fermée de `HomeSearchFilters.activeKeys` : `departure`, `arrival`, `date`, `urgent`, `near_me`, `gp_pro` (remplace `kilo_pro` depuis GP Pro), `suitcase_23` (puce « 🧳 Valise 23 kg » du mode Trajets, au moins 23 kg disponibles, YADONY-FLUTTER-PROD-Z), `rating`, `weight`, `price`, `weekend`, `transport_mode`, `kyc_verified`, `content_type`, `urgency`, `max_weight`, `parcel_size`, `matching_my_trips`, `stops` (FLUTTER-GD), `payment_methods` (FLUTTER-G0)) et `mode`. Jamais la valeur choisie (ville, poids, prix). Sert à classer les filtres les plus et les moins utilisés |
| `search_similar_shown` | AnnouncementBloc._onSearchRequested — une fois par recherche (page 0 uniquement) quand le bloc « Autres annonces » (`similar`) est non vide après la dédup « exact gagne ». Propriétés `similar_count` (annonces proches affichées) et `exact_count` (résultats exacts de la première page). Jamais sur « charger plus », ni sur un rechargement sans similaires, ni pour l'appel du compteur. Aucune donnée personnelle ni valeur de filtre (ville, date, poids, prix) |
| `search_filter_cleared` | HomeScreen._trackFilterDiff — un filtre passe d'actif à inactif (mêmes propriétés `filter`, `mode`) |
| `preferred_language_synced` | LanguageSyncCubit.sync() — langue effective de l'app (`fr`/`en` résolue, jamais `system`) écrite avec succès dans `preferredLanguage` du compte serveur, au démarrage, à la connexion ou à un changement de langue (propriété `language`). Non émis quand la langue était déjà à jour côté serveur, sur un backend ancien (404) ou en cas d'échec réseau |
| `flights_prefill_applied` | FlightSearchCubit.loadDefaults — écran Billets prérempli à l'ouverture (propriété `source` : `search` dernière recherche de billets du compte et `corridor` corridor le plus récent, tous deux servis par `GET /flights/defaults` ; `recent` repli sur la recherche la plus récente gardée sur le téléphone quand le serveur ne propose rien). Le départ suffit, la destination peut rester vide. Jamais émis quand l'utilisateur a déjà saisi une ville |
| `search_quick_result_tapped` | ComposerQuickSearchCubit.resultTapped — écran de recherche du nouvel accueil (groupe `test`, `SearchComposerScreen(hubStyle: true)`, ouvert par la barre de l'accueil ou par la liste `/home/recherche`) : suggestion du champ unique « Ville, voyageur ou n° de colis » (mode trajets) / « Ville, expéditeur ou n° de colis » (mode colis) touchée. Suggestions : villes (`/cities/search`), personnes par leur nom (yadony-back #831 : `GET /travelers/search`, voyageurs qui ont un trajet en ligne, ou `GET /package-requests/authors/search`, auteurs d'une demande en ligne ; 404, 403 ou 429 : section masquée pour la session, sans message), numéro `DON-…` (ouvre `/tracking?mode=suivre&number=…`, suivi aussitôt par `SuiviCubit.trackRequestedNumber`). Propriétés `kind` (`city` ville posée en arrivée, ou en départ si seule l'arrivée est choisie / `person` profil du voyageur `/travelers/:id`, ou demande la plus proche de l'auteur / `listing` un trajet `/traveler/:id` ou une demande `/package-requests/:id/public` / `tracking`), `mode`, `experience: test`. Jamais le texte saisi, un nom ni un identifiant |
| `search_recent_tapped` | ComposerQuickSearchCubit.recentTapped — raccourci « Récemment » du même écran touché (champ vide) : recherche de villes déjà validée (les deux villes sont posées) ou voyageur déjà ouvert (son profil). Gardés sur l'appareil (Hive `user_prefs` `search_recents_v1`, `SearchRecentsStore`, six au plus, vidés à la déconnexion) ; les auteurs de demandes ne sont pas gardés (pas de profil à rouvrir). Propriétés `kind` (`corridor`/`person`), `mode`, `experience` |
| `search_destination_tapped` | ComposerQuickSearchCubit.destinationTapped — destination du moment (Dakar, Abidjan, Bamako, Douala, `kComposerDestinations`) touchée sous les villes du même écran : posée en arrivée. Propriétés `mode`, `experience`. Le même écran sort aussi « Contenus » de « Plus de filtres » sous le titre « Ce que j'envoie » (mode trajets) ; le groupe `control` garde l'écran d'avant |
| `flights_search_submitted` | FlightSearchCubit.search — recherche de billets réussie (propriétés `round_trip`, `direct_only`, `date_mode` : `day`/`month`/`none`, `from_deal` : lancée depuis un bon plan, `count` : offres reçues, `passengers` : total des passagers choisis sur la ligne « Passagers » du formulaire, `adults`, `children`, `infants` : détail par catégorie). Jamais les villes ni les dates |
| `flights_search_failed` | FlightSearchCubit.search — recherche refusée ou impossible (propriété `reason` : code back `flights-*` ou `unknown`) |
| `flights_deal_opened` | FlightSearchCubit.openDeal — mini-billet du carrousel « Bons plans pour vous » touché, dans l'écran Billets ou dans le bloc « Billets d'avion » du hub Activités (propriétés `discount_percent`, `personalized`) |
| `flights_filter_applied` | FlightSearchCubit.applyFilters — feuille de filtres validée (propriétés `sort` : onglet de tri affiché, `stops`, `airlines_count`, `gates_count`, `price_range`, `slots_count` : tranches horaires cochées). Jamais les compagnies ni les prix choisis |
| `flights_offer_clicked` | FlightLinkCubit.open — « Voir l'offre » : lien affilié obtenu (`POST /flights/clicks`) et ouvert dans le navigateur externe (propriétés `source` : `search`/`deal`/`alert` (carte de l'écran « Vols trouvés » d'une alerte)/`similar` (carte de la section « Séjours de X à Y jours » des résultats ; le clic part au back avec la source `search`, seule l'analytics distingue), `airline_code`, `stops`, `round_trip`, `passengers` : total des passagers de la recherche, envoyés au back avec le clic pour réécrire le lien Aviasales ; 1 pour une alerte). Jamais le prix |
| `flights_offer_open_failed` | FlightLinkCubit.open — lien non obtenu ou navigateur introuvable (propriété `reason` : code back ou `launch`) |
| `flights_alert_created` | FlightAlertsCubit.create — alerte prix créée (`POST /me/flight-alerts`), propriétés `round_trip`, `has_period`, `direct_only`, `source` : `results` (bouton « Alerte prix » en bas des résultats, ou suggestion « Me prévenir » de l'écran « Aucun vol » ; la cloche de l'en-tête des résultats a été retirée) / `alerts` (écran des alertes) / `hub` (billet « Créer » de la ligne des Outils d'Activités). Jamais le trajet ni le seuil |
| `flights_alert_toggled` | FlightAlertsCubit.setActive — interrupteur d'une alerte prix confirmé par le serveur (propriété `active`) |
| `flights_alert_deleted` | FlightAlertsCubit.delete — alerte prix supprimée (glissement), confirmée par le serveur |
| `flights_sort_tab_changed` | FlightSearchCubit.selectTab — onglet de tri des résultats touché (propriété `tab` : `cheapest`/`fastest`/`direct`) |
| `flights_recent_search_opened` | FlightSearchCubit.openRecent — recherche récente relancée depuis « Vos recherches » (propriétés `position`, `age_days`). Jamais les villes |
| `flights_recent_searches_cleared` | FlightSearchCubit.clearRecents — « Effacer » des recherches récentes. Aucune propriété |
| `flights_all_airlines_opened` | FlightLinkCubit.openAllAirlines — « Voir toutes les compagnies » : recherche Aviasales du trajet (`searchPath`) ouverte dans le navigateur (propriété `from` : `results` encart de la liste / `empty` écran « Aucun vol » / `alert` écran « Vols trouvés » d'une alerte, encart de fin de liste ou bouton de l'état vide). Remplace `flights_offer_clicked` pour ce clic |
| `flights_similar_offers_shown` | FlightSearchCubit.search — la recherche renvoie des allers-retours de durée de séjour proche (`similarOffers` du back, autres dates des mois voisins), affichés en section « Séjours de X à Y jours » sous la liste, ou sous le bloc de l'écran « Aucun vol » (propriétés `count` : offres de la section, `empty` : aucune offre aux dates demandées). Une fois par recherche, jamais émis quand la liste est vide ou sur un back antérieur. Ni trajet, ni dates, ni prix |
| `flights_empty_suggestion_tapped` | FlightSearchCubit.trackSuggestion / searchFromParis / searchWholeMonth — suggestion de l'écran « Aucun vol » touchée (propriété `kind` : `paris`/`wholeMonth`/`aviasales`/`alert`) |
| `flights_location_used` | FlightPlacesCubit.locate — « Utiliser ma position » du choix de la ville de départ, proposé seulement si la permission est déjà accordée (propriété `found` : un aéroport à moins de 150 km). Jamais les coordonnées |
| `flights_alert_offers_viewed` | FlightAlertOffersCubit.load — écran des vols d'une alerte prix (`/flights/alerts/:id/offers`, `GET …/offers?scope=all`) chargé, une fois par écran, y compris vide ou sur un back sans la route (404). Propriétés `count` (vols sous le seuil affichés, 0 si aucun), `has_below` (au moins un vol sous le seuil : titre « Vols trouvés », sinon « Vols de votre alerte »), `above_count` (vols de la section « Au-dessus de votre prix », 0 sur un back antérieur à `scope`) et `source` : `list` (bloc résultat d'une carte de « Mes alertes », quel que soit son état) / `notification` (notification `FLIGHT_PRICE_ALERT`). Ni trajet ni prix. Non émis sur une erreur |
| `maintenance_screen_shown` | MaintenanceCubit._show — l'écran de maintenance recouvre l'app (mode maintenance activé depuis le back-office), une fois par période de maintenance. Propriété `source` : `status` (relecture de `GET /config/maintenance`, déclenchée par le document Firestore `config/maintenance`, le démarrage ou le retour au premier plan) / `api` (503 `maintenance` d'une requête). Jamais émis pour un compte exempté |
| `maintenance_ended` | MaintenanceCubit._hide — l'écran de maintenance se referme à la réouverture. Propriété `duration_s` : secondes passées sur l'écran |
| `app_update_banner_shown` | AppUpdatePromptCubit.check — modal « Nouvelle version disponible » affiché sur le shell principal : le build installé est inférieur à la clé Remote Config `recommended_build` (0 ou absente = jamais). Évalué au lancement, au retour au premier plan et, app ouverte, dès que la clé change dans la console (Remote Config temps réel `onConfigUpdated` ; une valeur qui monte ignore le « Plus tard », une valeur qui baisse retire le modal). Aucune propriété |
| `app_update_banner_tapped` | AppUpdatePromptCubit.update — « Mettre à jour » du modal touché, la fiche du store s'ouvre. Aucune propriété |
| `app_update_banner_dismissed` | AppUpdatePromptCubit.later — « Plus tard » du modal (repoussé 12 h, sauf nouvelle valeur plus haute de `recommended_build`). Aucune propriété |
| `maintenance_retry_tapped` | MaintenanceCubit.retry — « Réessayer » touché sur l'écran de maintenance. Aucune propriété |
| `pending_confirmation_shown` | PendingConfirmationBloc — fenêtre des confirmations affichée sur un nouvel écran (clé : `kind` + identifiants). Propriétés `kind` (`ask_sender_handover`, `confirm_handover`, `handover_denied_notice`, `ask_traveler_delivery`, `confirm_delivery`, `delivery_denied`, `ask_external_delivery`) et `count` (colis concernés). Doublé de `logScreen('confirmations/<écran>')` (`confirmations/external-delivery` pour un colis hors Yadony) |
| `pending_confirmation_answered` | PendingConfirmationBloc._answer — réponse acceptée par le serveur. Propriétés `kind`, `answer` (`handed_over`, `not_yet`, `received`, `not_received`, `certify_all`, `acknowledge`, `withdraw`, `contest`, `delivered`, `returned` pour un colis hors Yadony), `count` ; `with_photo` pour `delivered` |
| `pending_confirmation_failed` | PendingConfirmationBloc._answer — réponse refusée ou impossible, périmée comprise. Propriétés `kind`, `answer`, `error_code` |
| `pending_confirmation_exit_tapped` | PendingConfirmationBloc (`PendingExitTapped`) — sortie de la fenêtre touchée. Propriétés `kind`, `exit` (`conversation`/`messages`/`support`) |
| `declaration_photo_added` | PendingConfirmationBloc / ParcelDeclarationCubit — photo d'une remise confirmée (`stage: handover`, `surface: single`/`all`) ou de la livraison (`stage: delivery`, `surface: window`/`parcel`) envoyée. Jamais le fichier |
| `declaration_photo_failed` | Mêmes émetteurs — photo non envoyée. Propriétés `stage`, `error_code` |
| `parcel_declaration_submitted` | ParcelDeclarationCubit — déclaration ou réponse faite depuis la fiche du colis ou la conversation. Propriétés `action` (`handed_over`, `received`, `delivered`, `correct_to_received`, `withdraw`), `surface` (`parcel`/`chat`), `with_photo` |
| `parcel_declaration_failed` | ParcelDeclarationCubit — déclaration refusée ou impossible (`delivery-photo-failed` quand la photo ne part pas, `delivery-dispute-decided` quand l'équipe a déjà tranché un litige sur la livraison). Propriétés `action`, `surface`, `error_code` |
| `bloc_error` | AnalyticsBlocObserver.onError() — global |

---

## Critical Rules

### NEVER
1. Commit directly on `main` — always use a feature branch
2. Add `Co-Authored-By: Claude` in commit messages
3. `setState` → BLoC
4. `Navigator.push()` → GoRouter
5. Package `http` → Dio
6. Instancier services dans widgets/BLoCs → GetIt
7. Données sensibles dans Hive en clair
8. Tokens Firebase dans Hive → `FirebaseAuth.instance.currentUser`
9. Photos > 10 MB
10. Contourner `requirePaymentAuth` avant un paiement (il décide seul si une vérification s'applique)
11. GPS oublié dans les métadonnées EXIF
12. URLs/clés hardcodées → `--dart-define-from-file`
13. PII dans les properties analytics (téléphone, email, nom, adresse exacte)
14. Appeler `Posthog()` directement → passer par `AnalyticsService`
15. Créer un BLoC sans injecter `AnalyticsService` en paramètre
16. Ajouter un nom d'event inline → toujours passer par `AnalyticsEvents.xxx`
17. **Icône camion (`Icons.local_shipping*`)** → JAMAIS l'utiliser dans le projet (mode de transport, envoi, livraison, ou autre). dony = transport par voyageur (bagage en avion), pas par camion. Préférer `Icons.inventory_2_rounded` (colis), `Icons.flight_rounded` (trajet/transport), `Icons.outbox_rounded` (envoi). Exception : uniquement si je le précise explicitement.
18. Laisser du code mort dans le repo — un widget/écran/service sans aucun appelant doit être supprimé, pas laissé "au cas où". Vérifier par `grep` avant de le garder ; supprimer aussi ses tests dédiés

### ALWAYS
1. BLoC pour tout état de feature
2. GoRouter avec auth guard
3. Dio + `AuthInterceptor`
4. Hive pour queue QR offline
5. Synchro automatique à la reconnexion
6. GPS capturé avant la photo
7. `requirePaymentAuth` avant paiement — biométrie et PIN restant facultatifs côté utilisateur
8. ACK FCM pour notifications critiques
9. FCM token mis à jour sur `onTokenRefresh`
10. Validation côté client (backend = source de vérité)
11. Tracking sur tout nouvel écran (screen auto + events métier si applicable)
12. Mettre à jour le tracking lors de toute modification d'écran existant
13. `unawaited()` sur tous les appels `_analytics.logEvent()`

---

## Règle — Rafraîchissement des données après navigation (OBLIGATOIRE)

> **Contexte :** Chaque route crée une nouvelle instance BLoC (`registerFactory`). L'écran parent et l'écran fils ont donc des BLoCs distincts. Sans signal explicite, le parent ne sait jamais qu'une donnée a changé.

### Pattern selon le type de navigation

**A — `context.push()` vers un écran d'édition/création :**

```dart
// ✅ CORRECT — écran liste
onTap: () async {
  final changed = await context.push<bool>('/profile/addresses/${address.id}');
  if ((changed ?? false) && context.mounted) {
    context.read<XxxBloc>().add(const XxxListRequested());
  }
},

// ✅ CORRECT — écran d'édition (dans le BlocListener après succès)
if (state.status == XxxStatus.success) {
  context.pop(true);  // true = signale un changement réel
}

// ❌ INTERDIT
onTap: () => context.push('/profile/addresses/${address.id}'),  // non awaité
context.pop();  // sans valeur après une sauvegarde
```

**B — BottomSheet de création/édition :**

```dart
// ✅ CORRECT — toujours awaiter les bottom sheets qui modifient des données
onPressed: () async {
  await CreateXxxBottomSheet.show(context);
  if (context.mounted) {
    context.read<XxxBloc>().add(const XxxListRequested());
  }
},

// ❌ INTERDIT
onPressed: () => CreateXxxBottomSheet.show(context),  // non awaité
```

**C — Exception : BLoC partagé (pas de refresh nécessaire)**

Si le bottom sheet utilise `context.read<XxxBloc>()` depuis le provider du parent (même instance), le parent se reconstruit automatiquement. Pas besoin du pattern await/refresh.

Cas typiques en shared BLoC : `HandoverBottomSheet` (BidBloc), bottom sheets de négociation (NegotiationBloc), `EditProfileBottomSheet` (AuthBloc).

### Règles de diagnostic

Avant de naviguer vers un écran fils, se poser ces questions :
1. **Est-ce que cet écran peut modifier des données ?** Si non → pas de refresh nécessaire.
2. **Le BLoC parent et le BLoC fils sont-ils la même instance ?** Si oui → pas de refresh (shared BLoC).
3. **C'est `context.push()` ?** → `await context.push<bool>()` + `if (result == true) reload`.
4. **C'est un bottom sheet qui modifie des données ?** → `await Sheet.show()` + reload.
5. **L'écran fils appelle `context.pop()` après save ?** → `context.pop(true)` si le caller conditionne le reload sur le résultat.

### Checklist à appliquer à chaque nouvel écran/bottom sheet

- [ ] Tout `context.push()` vers écran qui crée/modifie → `await context.push<bool>()` + reload conditionnel
- [ ] Tout `BottomSheet.show()` qui modifie des données → `await Sheet.show()` + reload
- [ ] Tout `context.pop()` dans un BlocListener après succès → `context.pop(true)`
- [ ] Pas de `unawaited(context.push(...))` vers un écran d'édition

---

## Feature Implementation Checklist

**Avant de commencer :**
- [ ] Lire la story dans `/docs-claude/docs/stories/epic-XX-*.md`
- [ ] BLoC (events + states + bloc)
- [ ] Data models (`fromJson`/`toJson`) + repository + datasource
- [ ] Routes dans `lib/app/router.dart`
- [ ] DI dans `lib/core/di/injection.dart`

**Avant de marquer complète :**
- [ ] Tous les critères Given/When/Then couverts
- [ ] BLoC (no `setState`), GoRouter (no `Navigator`)
- [ ] Loading + Error states gérés avec messages utilisateur
- [ ] Support offline si requis · Biométrie/PIN si paiement · ACK FCM si notifications
- [ ] Tests unitaires BLoC + widget tests écrans critiques
- [ ] Couverture ≥ 90 % (`flutter test --coverage`)
- [ ] **Analytics** : nouveaux events ajoutés dans `AnalyticsEvents`, tirés dans le BLoC, `AnalyticsService` injecté, aucune PII
- [ ] **Analytics** : table des events dans `CLAUDE.md` mise à jour

---

## Testing

- BLoC : `blocTest<XBloc, XState>` → `build` / `act` / `expect`
- Widgets : `tester.pumpWidget(BlocProvider(...))` + `find.byType()` / `find.text()`
- Couverture ≥ 90 % — tous les tests passent avant tout commit

---

## Design et UI — HIG + Material 3

> **RÈGLE ABSOLUE :** Tout écran doit être conforme aux Apple HIG et Material Design 3. Un refus App Store / Play Store pour non-conformité est inacceptable.

### Bibliothèques obligatoires

| Package | Usage |
|---------|-------|
| `flutter_animate` | Micro-animations et transitions |
| _(polices embarquées)_ | **Plus Jakarta Sans**, Hanken Grotesk, Caveat — fichiers dans `assets/fonts/`, déclarés en `fonts:` dans le pubspec. `google_fonts` a été retiré : il les téléchargeait au premier lancement et l'échec remontait en erreur fatale (Sentry FLUTTER-2) |
| `pinput` | Champ PIN/OTP |
| `flutter_secure_storage` | Stockage PIN (Keystore/Keychain) |

### Palette (source de vérité : `lib/core/design/tokens/color_tokens.dart`)

Les couleurs vivent dans `DonyColors` (détail et usages : `lib/core/design/CLAUDE.md`). Dans un `build()`, lire le `ColorScheme` (`cs.primary`, `cs.onSurface`...) plutôt que `DonyColors` directement : seul le `ColorScheme` suit le mode sombre. Valeurs de référence (clair), contrastes mesurés :

| Rôle | Token | Valeur | Contraste |
|------|-------|--------|-----------|
| CTA, liens, actifs | `primary` | `#0B5FFF` | 5,13:1 sur blanc |
| Fond de puce active | `primarySoft` | `#EDF2FF` | `primary` dessus : 4,58:1 |
| Accent chaud (CTA d'écran de succès) | `accent` | `#B95524` | blanc dessus : 4,79:1 |
| Fond d'écran | `bgApp` | `#FAFAF8` | jamais blanc pur |
| Cartes, champs, barre d'app | `surface` | `#FFFFFF` | |
| Texte principal | `textPrimary` | `#0A2540` | 14,87:1 sur `bgApp` |
| Texte secondaire | `textMuted` | `#54504A` | 7,66:1 sur `bgApp` |
| Texte discret | `textSubtle` | `#797367` | 4,50:1 sur `bgApp`, 4,71:1 sur blanc : limite exacte |
| Bordure de carte (décorative) | `borderDefault` | `#E8E5DF` | |
| Contour de champ | `borderInput` | `#948E80` | 3,26:1 sur blanc |
| Succès / alerte / erreur | `success` / `warning` / `error` | `#0C7A54` / `#96631A` / `#C42A22` | 5,35 / 5,13 / 5,67:1 sur blanc |

Les anciens noms `kGreenPrimary`, `kTextSecondary`, `kBorder`... des exemples plus bas sont historiques : ils décrivaient une ancienne palette verte qui n'existe plus dans le code. Un nouvel écran n'y revient pas.

### Règles HIG obligatoires

**Typographie :** `Theme.of(context).textTheme.X` partout, jamais de `fontFamily` en dur. `fontSize < 12` interdit. Contraste ≥ 4.5:1.
- Grand titre : `28–32 / w800 / letterSpacing -0.5`
- Titre nav : `17–18 / w700` · Section : `15–16 / w600` · Corps : `14–15 / w400` · Caption : `12–13 / w500`

**Touch targets :** min 44×44 pt pour tout élément interactif. `InkWell`/`GestureDetector` avec padding suffisant.

**Navigation :**
- Back iOS → `Icons.arrow_back_ios_rounded` (taille 20, `kGreenPrimary`), Android → `Icons.arrow_back_rounded`
- `centerTitle: false`. Écrans principaux : `SliverAppBar(expandedHeight: 100–120)`.

**Bottom sheets :**
- Handle : `Container(width: 40, height: 4, color: kBorder)`
- `isScrollControlled: true` · `borderRadius: BorderRadius.vertical(top: Radius.circular(DonyRadius.sheet))`
- Respecter `MediaQuery.of(context).viewInsets.bottom`
- Tout `DonyButton` d'un `DonyBottomSheet` vit dans le pied collant, jamais dans le `child` qui défile : `stickyBottom: bouton`, ou, quand le bouton apparaît et disparaît selon les données relues, `footer: DonyBottomSheetFooter(child: condition ? bouton : null)` (sans bouton, ni bordure ni ombre : seule la marge de la zone sûre reste). `stickyBottom` et `footer` s'excluent. Seule exception : les actions par ligne d'une liste, qui portent sur une ligne et non sur le sheet (« Refuser » / « Accepter » sous chaque demande du sheet des demandes de l'écran du trajet, `openTripActivitySheet` `requests`) ; elles restent sous leur ligne, et le sheet n'a alors pas de pied.
- Dialogs uniquement pour actions destructives irréversibles.

**Couleurs :** jamais `0xFFFFFFFF` en fond → `kBackground`. **Jamais de dégradé** (`LinearGradient`, `RadialGradient`, `SweepGradient`, `ShaderMask` coloré), ni sur les boutons ni sur les cartes héros : uniquement des couleurs unies, demande du propriétaire pour ne pas faire « généré par IA ». Voir `lib/core/design/DARK_MODE.md`.

**Espacement :** padding horizontal 20 pt. Entre sections 24–28 pt. Interne cards 16 pt.  
Border radius (`DonyRadius`) : cards 23 · boutons, filtres et badges entièrement arrondis · inputs 20 · bottom sheets 30 · cartes de trajet 16 (dessin figé).

**Animations (`flutter_animate`) :** entrée 250–300 ms `easeOutCubic`, sortie 150–200 ms `easeInCubic`. Stagger : 60 ms × index. Max 500 ms.

**États :**
- Loading → `CircularProgressIndicator(color: kGreenPrimary)` centré
- Erreur → icône + titre + description + "Réessayer"
- Vide → illustration + titre + CTA
- Désactivé → `opacity: 0.4`

**Formulaires :** labels flottants (`labelText`). Validation à la perte de focus. Submit désactivé (`onPressed: null`) pendant loading. `suffixText` pour les unités (€, kg).

**Accessibilité :** `Semantics` sur icônes sans label. `tooltip` sur `IconButton`. Info jamais transmise par couleur seule.

### Material 3

`useMaterial3: true`. `ElevatedButton` elevation 0. Cards elevation 0 + border `kBorder`. `SnackBarBehavior.floating` radius 12. `AppBar scrolledUnderElevation: 0`.

### PIN — standard dony

Utiliser `DonyKeypad` (`lib/core/widgets/dony_keypad.dart`) — ne jamais recréer le clavier.
```dart
PinTheme(width: 56, height: 64,
  decoration: BoxDecoration(color: kGreenLight,
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: kGreenPrimary, width: 2)))
```

### Templates d'écrans

**Écran secondaire :**
```dart
Scaffold(
  backgroundColor: kBackground,
  appBar: AppBar(
    title: Text('Titre', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, fontSize: 18)),
    backgroundColor: kSurface, elevation: 0,
    bottom: const PreferredSize(preferredSize: Size.fromHeight(1), child: Divider(height: 1)),
  ),
  body: SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
    child: Column(children: [/* contenu */])
        .animate().fadeIn(duration: 300.ms).slideY(begin: 0.04, curve: Curves.easeOutCubic),
  ),
)
```

**Écran principal (Large Title) :**
```dart
Scaffold(
  backgroundColor: kBackground,
  body: CustomScrollView(slivers: [
    SliverAppBar(
      pinned: true, expandedHeight: 110,
      backgroundColor: kSurface, elevation: 0, surfaceTintColor: Colors.transparent,
      flexibleSpace: FlexibleSpaceBar(
        titlePadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        title: Text('Grand titre', style: GoogleFonts.plusJakartaSans(fontSize: 17, fontWeight: FontWeight.w700)),
        expandedTitleScale: 1.5,
      ),
      bottom: PreferredSize(preferredSize: const Size.fromHeight(1), child: Container(color: kBorder, height: 1)),
    ),
    SliverPadding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
      sliver: SliverList(delegate: SliverChildListDelegate([/* contenu */])),
    ),
  ]),
)
```

---

## Performance

- Images : max 10 MB, qualité 85 %, 1920×1080. `CachedNetworkImage` dans les listes.
- Listes longues : `ListView.builder` + pagination 20 items.
- `dispose()` : fermer BLoCs, désabonner streams, annuler timers.
- Réseau : retry exponential backoff. Cache si possible.

---

## Security Checklist

- [ ] Aucun secret dans le code → `--dart-define-from-file`
- [ ] Biométrie/PIN pour paiements
- [ ] Firebase token auto-refreshed (jamais stocké dans Hive)
- [ ] HTTPS uniquement + SSL pinning en production
- [ ] ProGuard/R8 + obfuscation activés (release)
- [ ] Aucune donnée sensible dans les logs en production
- [ ] Sentry configuré

---

## Documentation story complète

Créer `docs/stories-done/story-<epic>.<num>-<slug>.md` quand la story est **100% terminée**.

```markdown
# Story X.Y — Titre (Flutter)
**Date:** YYYY-MM-DD | **Status:** ✅ Complète

## Résumé
## Fichiers créés / modifiés
## Comment ça fonctionne
### Flux utilisateur (étape par étape)
### BLoC : events, states, transitions importantes
### Écrans et widgets clés (ce qu'ils affichent, quel BLoC, quelle navigation)
### Appels API (endpoint, body, gestion erreurs)
### Pièges et points d'attention
## Critères d'acceptation couverts
## Décisions techniques
```

**Règles :** ne pas créer avant 100% terminé · inclure les critères d'acceptation · "Comment ça fonctionne" doit permettre la maintenance sans relire tout le code.

---

## Documentation

- Architecture : `/docs-claude/docs/planning-artifacts/architecture.md`
- Stories : `/docs-claude/docs/stories/epic-*.md`
- PRD : `/docs-claude/docs/planning-artifacts/prd.md`
