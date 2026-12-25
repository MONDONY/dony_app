# Design System — dony

**Source de vérité:** `lib/core/design/` — toujours importer depuis ici.

```dart
import 'package:dony/core/design/design_system.dart';
```

---

## Tokens

### Couleurs — `DonyColors`

**Rôles sémantiques (à préférer dans tous les widgets) :**

| Token | Valeur | Usage |
|-------|--------|-------|
| `DonyColors.primary`       | `#0B5FFF` (blue500) | CTA, liens, focus, actifs ★ |
| `DonyColors.primaryHover`  | `#0A4DD9` (blue600) | Hover sur primary |
| `DonyColors.primaryPress`  | `#083CAB` (blue700) | Pressed/active |
| `DonyColors.primarySoft`   | `#EDF2FF` (blue50)  | Fond chips/badges actifs |
| `DonyColors.accent`        | `#D96A3A` (terra500) | Accent ★ — highlights chauds |
| `DonyColors.accentSoft`    | `#FCF0E9` (terra50) | Fond accent |
| `DonyColors.bgApp`         | `#FAFAF8` (neutral50) | Fond d'écran ★ |
| `DonyColors.surface`       | `#FFFFFF` | Cards, champs, AppBar |
| `DonyColors.surfaceWarm`   | `#F7F3ED` (sand100) | Sections communautaires |
| `DonyColors.textPrimary`   | `#0A2540` (ink800)  | Texte principal ★ |
| `DonyColors.textMuted`     | `#54504A` (neutral600) | Labels, sous-titres |
| `DonyColors.textSubtle`    | `#797367` (neutral500) | Hint, placeholders |
| `DonyColors.textOnBrand`   | `#FFFFFF` | Texte blanc sur fond bleu |
| `DonyColors.borderDefault` | `#E8E5DF` (neutral200) | Bordures cards/inputs |
| `DonyColors.borderFocus`   | `#0B5FFF` (blue500) | Bordure focus input |
| `DonyColors.success`       | `#0E8A5F` | Confirmations |
| `DonyColors.warning`       | `#E8A23B` | Avertissements |
| `DonyColors.error`         | `#D9342B` | Erreurs |
| `DonyColors.shadow`        | `#1A0A2540` | Ombre cards (ink800 @ 10%) |

**Palettes primitives (pour const contexts) :**
`DonyColors.blue{50-900}`, `DonyColors.terra{50-900}`, `DonyColors.neutral{0-900}`, `DonyColors.sand{50-500}`, `DonyColors.ink{50-900}`

**Aliases legacy** (deprecated, seront supprimés en Phase 5) :
`green400 → blue500`, `grey200 → neutral200`, `bg → neutral50`, `white → neutral0`

### Espacement — `DonySpacing`

```dart
DonySpacing.xs   = 4    // gaps internes icon+text
DonySpacing.sm   = 8    // padding chip/badge
DonySpacing.md   = 12   // padding input vertical
DonySpacing.base = 16   // padding card, padding horizontal écran
DonySpacing.lg   = 20   // padding horizontal screens
DonySpacing.xl   = 24   // entre sections
DonySpacing.xxl  = 32   // entre grandes sections
DonySpacing.huge = 48   // espaces hero/onboarding
```

### Rayons — `DonyRadius`

```dart
DonyRadius.button   = 999 // boutons ★ (tous, via le thème)
DonyRadius.card     = 23  // cards, dialogues, bulles ★
DonyRadius.sheet    = 30  // bottom sheets ★
DonyRadius.field    = 20  // champs de formulaire ★
DonyRadius.tripCard = 16  // cartes de trajet, leur squelette et l'affiche : dessin figé
DonyRadius.full     = 999 // filtres, sélecteur, recherche, badges
DonyRadius.xl       = 20
DonyRadius.lg       = 14
DonyRadius.md       = 12  // petites surfaces intérieures
DonyRadius.iconBtn  = 10  // tuiles d'icônes
DonyRadius.sm       = 8   // snackbars, petit coin d'une bulle
```

---

## Couleurs en contexte `build()`

Dans tout widget avec `BuildContext`, utiliser le ColorScheme pour les couleurs sémantiques :

```dart
final cs = Theme.of(context).colorScheme;

cs.primary          // bleu #0B5FFF
cs.onPrimary        // texte sur primary (blanc)
cs.secondary        // terracotta #D96A3A
cs.surface          // fond card/page (blanc)
cs.onSurface        // texte principal (ink800)
cs.onSurfaceVariant // texte secondaire (neutral600)
cs.outline          // bordures (neutral200)
cs.error            // rouge erreur #D9342B
```

Pour les couleurs de statut (non Material) :

```dart
cs.success      // via extension DonyStatusColors
cs.warning
cs.info
cs.errorLight
```

---

## Dark mode

L'app supporte le dark mode via `ThemeMode.system` — adaptation automatique au réglage OS.

### Règle d'or

**Tout widget DS doit lire ses couleurs sémantiques via `Theme.of(context).colorScheme.X`, JAMAIS via `DonyColors.surface`, `DonyColors.textPrimary`, `DonyColors.bgApp`, `DonyColors.borderDefault` directement.** Ces tokens sont light-only.

| Hardcodé (interdit) | À utiliser à la place |
|---|---|
| `DonyColors.surface` | `cs.surface` |
| `DonyColors.bgApp` | `Theme.of(context).scaffoldBackgroundColor` |
| `DonyColors.textPrimary` | `cs.onSurface` |
| `DonyColors.textMuted` | `cs.onSurfaceVariant` |
| `DonyColors.borderDefault` | `cs.outline` |
| `DonyColors.primary` | `cs.primary` |
| `DonyColors.success`, `successLight` | `cs.success`, `cs.successLight` (extension) |

`DonyColors.blue500`, `DonyColors.terra500`, etc. (palette primitive) restent autorisés en contexte `const` ou pour un aplat fixe identique dans les deux thèmes ; ils ne sont pas brightness-aware par design. Jamais de dégradé (voir `DARK_MODE.md`).

### Extension `DonyStatusColors`

Pour les couleurs de statut (success / warning / info / error light variants + surfaceWarm), passer par l'extension :

```dart
final cs = Theme.of(context).colorScheme;
cs.success      // brightness-aware
cs.successLight // brightness-aware
cs.warning
cs.warningLight
cs.info
cs.infoLight
cs.errorLight
cs.surfaceWarm  // sand100 ↔ sandDark100
```

Voir `DARK_MODE.md` pour le guide d'auteur complet.

---

## Typographie — `DonyTypography`

Le système typographique combine deux familles :
- **Hanken Grotesk** — display et headlines (titres, AppBar, hero)
- **Plus Jakarta Sans** — body et labels (corps, métadonnées, boutons)

```dart
// Display / Headlines → Hanken Grotesk
Theme.of(context).textTheme.displayLarge    // 32px w800 — splash, hero
Theme.of(context).textTheme.headlineLarge   // 22px w700 — titre section/AppBar
Theme.of(context).textTheme.headlineMedium  // 18px w700 — sous-titres

// Titres intermédiaires → Hanken Grotesk
Theme.of(context).textTheme.titleLarge      // 15px w700 — titre card, nom utilisateur
Theme.of(context).textTheme.titleMedium     // 14px w600 — métadonnées card

// Corps → Plus Jakarta Sans
Theme.of(context).textTheme.bodyLarge       // 16px w400 — texte principal
Theme.of(context).textTheme.bodyMedium      // 14px w400 — descriptions secondaires
Theme.of(context).textTheme.bodySmall       // 12px w400 — timestamps, notes

// Labels → Plus Jakarta Sans
Theme.of(context).textTheme.labelLarge      // 14px w700 — texte bouton
Theme.of(context).textTheme.labelMedium     // 11px w600 — badges, chips (minuscules, sans espacement de lettres depuis le lot 2 du nouveau style)
Theme.of(context).textTheme.labelSmall      // 10px w600 — bottom nav, mini labels
```

### Accents cursifs — `DonyTypography.caveat()`

Pour les accents décoratifs (ex: slogans, textes manuscrits sur cartes hero) :

```dart
Text(
  'Envoyé avec soin',
  style: DonyTypography.caveat(fontSize: 18, color: DonyColors.terra500),
)
```

---

## Composants

### `DonyButton`

```dart
DonyButton(
  label: 'Publier un colis',
  onPressed: () {},
  variant: DonyButtonVariant.primary,   // primary | secondary | ghost | destructive | destructiveGhost (texte rouge, action destructive secondaire)
  icon: Icons.send,                     // optionnel
  isLoading: false,                     // optionnel
)
```

Hauteur fixe 54px (défini dans `AppTheme` via `FilledButton.styleFrom`, nouveau style lot 3a). Toujours pleine largeur. Entièrement arrondi (`DonyRadius.button`). `secondary` : fond `cs.primaryContainer`, sans contour sauf en contraste élevé.

Un `OutlinedButton` est le bouton secondaire (nouveau style lot 3b) : le thème lui donne le fond `primaryContainer`, le texte `primary` et aucun contour gris (contour seulement en contraste élevé) ; ne pas lui redonner de `side`. Une action destructive secondaire est un texte rouge (`destructiveGhost` ou `TextButton` en `cs.error`), jamais un contour.

Un bouton Material écrit à la main (`FilledButton`, `OutlinedButton`, `TextButton`…) prend sa forme du thème : ne jamais lui donner de `shape`. `test/core/design/button_shape_guard_test.dart` le refuse.

### `DonyActionBar` / `DonyActionRow` — barres du bas

Toute barre d'actions fixe en bas d'un écran passe par `DonyActionBar` : fond, filet, 10 px en haut, et marge du bas unique (`DonyLayout.actionBarBottom`). Ne **jamais** écrire `MediaQuery.padding.bottom + DonySpacing.x` sous un bouton : les deux marges s'additionnaient et laissaient 50 px de vide sur un iPhone. Règle : 24 px au-dessus d'une barre de gestes, zone des trois boutons Android + 8, 12 sans marge système ou clavier ouvert. `aboveKeyboard: true` dans un `bottomNavigationBar` qui doit remonter avec le clavier. Le pied des `DonyBottomSheet` suit la même règle.

Deux ou trois actions : `DonyActionRow`, jamais une `Row` ou une `Column` à la main.

```dart
DonyActionBar(
  child: DonyActionRow(
    lead: DonyBarAction(label: 'Précédent', iconAsset: 'arrow-left', onPressed: ...),   // rond, icône seule
    secondary: DonyBarAction(label: 'Refuser', variant: ..., onPressed: ...),
    primary: DonyBarAction(label: 'Accepter', onPressed: ...),
  ),
)
```

La rangée mesure les libellés à l'échelle de texte du téléphone. S'ils ne tiennent pas (petit écran, texte agrandi), les icônes partent, puis les boutons passent sur deux lignes (`lead` retrouve son texte), puis chacun prend toute la largeur, le principal en haut. Rien ne rétrécit, rien n'est coupé.

### `DonyChip` — filtres et puces de choix

Pilule de 44 de haut, choisie en bleu nuit (`cs.inverseSurface` / `cs.onInverseSurface`), sinon gris clair (`cs.surfaceContainerHighest` / `cs.onSurface`), sans contour ni ombre (contour seulement en contraste élevé). `leading` / `trailing` (icône `DonyIcon`, émoji, point rouge) et `singleLine: true` dans une rangée qui défile. Tout filtre ou puce de choix fait à la main (accueil, listes, formulaires : poids, montant, jours, contenu, dates) délègue à `DonyChip` ou en reprend exactement la forme (nouveau style lot 3b, décision du 10/12/2026 : bleu nuit aussi dans les formulaires). Aucun `BorderRadius.circular(n)` en dur avec n ≥ 10 : `test/core/design/filter_chip_guard_test.dart` le refuse.

### `DonyTextField`

```dart
DonyTextField(
  label: 'Email',
  hint: 'exemple@email.com',
  prefixIcon: Icons.email_outlined,
  keyboardType: TextInputType.emailAddress,
  onChanged: (v) {},
  validator: (v) => v!.isEmpty ? 'Requis' : null,
)
```

Rayon : `DonyRadius.field` (20). Le contour reste visible (3:1 exigé par `theme_contrast_audit_test.dart`).

### `DonyCard`

```dart
DonyCard(
  onTap: () {},          // optionnel — ajoute InkWell
  padding: EdgeInsets.all(DonySpacing.base),  // optionnel
  child: ...,
)
```

Rayon : `DonyRadius.card` (23), ombre `DonyShadow.sm`, **sans contour en thème clair** ; contour fin en sombre, plein en contraste élevé (`donyCardBorder`).

**Carte faite à la main** : `border: donyCardBorder(context)` (jamais `Border.all(color: cs.outline…)`). Posée sur la page : fond `cs.surface` + `DonyShadow.sm`. Posée sur du blanc (feuille du bas, autre carte) : fond `donyInsetCardColor(context)` (gris clair en clair), sans ombre. Décision du propriétaire du 10/12/2026 : plus aucun contour gris de carte en thème clair.

Les cartes de trajet (`TravelerCard`, `TripCard`) ne suivent pas `DonyCard` : leur dessin est figé sur `DonyRadius.tripCard`, décision du propriétaire (08/12/2026).

### `DonyBadge`

```dart
DonyBadge(
  label: 'TRAJET',
  type: DonyBadgeType.info,    // info | success | warning | error
  icon: Icons.flight,          // optionnel
)
```

### `DonyAvatar`

```dart
DonyAvatar(
  name: 'Ibrahima Diallo',   // initiales extraites automatiquement
  imageUrl: user.photoUrl,   // optionnel
  size: DonyAvatarSize.md,   // sm=32 | md=44 | lg=56 | xl=72
  verified: false,           // optionnel — badge check vert
)
```

### `DonySnackbar`

```dart
DonySnackbar.show(
  context,
  message: 'Colis envoyé !',
  type: DonySnackbarType.success,  // info | success | warning | error
);
```

### `DonyMascotteAnimated` (à utiliser pour tout nouvel usage)

Widget animé avec presets flutter_animate par type. Chaque type a une animation d'entrée distincte (< 500 ms).

```dart
// Entrée standard
DonyMascotteAnimated(
  type: DonyMascotteType.joyeux,
  size: DonyMascotteSize.lg,   // sm=64 | md=96 | lg=160 | xl=240
)

// Succès avec halo ambient (écrans confirmation/KYC)
DonyMascotteAnimated(
  type: DonyMascotteType.identite,
  withGlow: true,
)
```

**Mapping des mascottes (assets/mascotte/) :**

La mascotte est une valise personnifiée, en 3D. Chaque geste a deux fichiers :
la boucle `<geste>.webp` (480 px, 15 images/s, fond transparent) et l'image fixe
`<geste>_fixe.webp`. Ils sortent du modèle 3D (dépôt `yadony-video`,
`hyperframes/mascotte-3d`, `node work/webp.mjs <dossier> <Action>`), jamais
d'un dessin fait à la main.

| Type | Geste | Entrée | Usage recommandé |
|------|-------|--------|------------------|
| `joyeux` | `coucou` | scaleXY easeOutBack | Auth, accueil, assistant |
| `bienvenue` | `coucou` | scaleXY easeOutBack | Onboarding, premier lancement |
| `confiant` | `valise` (tire sa valise) | slideY | Invitation à se lancer (GP Pro…) |
| `enCourse` | `valise` | slideX | Trajet, retrait, transit |
| `securise` | `piece` (pièce validée) | scaleXY easeOutBack | Argent : paiement, séquestre, portefeuille |
| `identite` | `passeport` | scaleXY easeOutBack | KYC validé, déverrouillage |
| `succes` | `saut` | scaleXY easeOutBack ample | Succès terminal (`DonySuccessScreen`) |
| `colisScanne` | `scan` | slideY | Lecture d'un QR enregistrée |
| `colisLivre` | `livraison` (tend un colis) | scaleXY easeOutBack ample | Colis livré, réception |
| `assis` | `loupe` | fadeIn + scaleXY | `DonyEmptyState` vide (aucun contenu) |
| `aucunResultat` | `epaules` | fadeIn + scaleXY | Recherche ou filtres sans résultat |
| `attente` | `attente` (assise) | fadeIn + scaleXY | Vérification en cours, statut pending |
| `erreur` | `oups` | fadeIn + slideX | Erreur sans issue (pas de bouton d'action) |
| `erreurLegere` | `oups` | fadeIn + slideY | Erreur récupérable (« Réessayer ») |

**Choisir entre `erreur` et `erreurLegere` :** si l'écran propose une action de
reprise, prendre `erreurLegere` (ton léger) ; sinon `erreur` (ton inquiet).

**Choisir entre `assis` et `aucunResultat` :** `assis` pour « il n'y a rien
encore » (liste vierge, premier lancement) — son illustration est neutre et
curieuse, pas découragée. `aucunResultat` pour « ta recherche n'a rien donné »,
là où l'utilisateur a saisi des critères.

**Fichiers et types se recouvrent exactement.** Le test
`dony_mascotte_test.dart` échoue si un type pointe vers un fichier absent, et
aussi si un fichier du dossier n'est référencé par aucun type : un asset
embarqué mais inutilisé pèse dans l'APK sans jamais s'afficher. Il borne aussi
le poids (750 Ko par boucle, 40 Ko par image fixe).

**Boucles :** `DonyMascotteAnimated` joue le geste une dizaine de secondes
(trente pour `attente`), puis la mascotte se pose ; elle rejoue à la visite
suivante. Le nombre de tours est inscrit dans le fichier WebP : jamais de boucle
sans fin, elle occupait 71 % d'un cœur du Redmi A5. La boucle vit derrière un
`RepaintBoundary`. Quand la réduction du mouvement est active, l'image fixe la
remplace. `Image` suspend la boucle sous un écran qui la recouvre
(`TickerMode`).

### `DonyMascotte` (widget statique — usage restreint)

Image fixe. À utiliser uniquement quand l'animation est indésirable (liste
dense, ou mascotte déjà animée par son parent comme `AssistantMascottePeek`).

```dart
DonyMascotte(
  type: DonyMascotteType.assis,
  size: DonyMascotteSize.lg,
  borderRadius: BorderRadius.circular(DonyRadius.card),  // optionnel
)
```

**Avec `DonyEmptyState` :**

```dart
DonyEmptyState(
  title: 'Aucune livraison',
  description: 'Vos livraisons terminées apparaîtront ici.',
  type: DonyEmptyStateType.empty,
  mascotte: DonyMascotteType.assis,  // DonyMascotteAnimated automatique
)
```

**Règles :**
- **Jamais** `Image.asset('assets/mascotte/...')` — toujours `DonyMascotteAnimated(type:)` ou `DonyMascotte(type:)`
- **Préférer** `DonyMascotteAnimated` pour tout nouvel usage
- `DonyEmptyState(mascotte:)` utilise `DonyMascotteAnimated` automatiquement
- Ne pas mettre `mascotte:` dans un `DonyEmptyState(type: loading)` (la branche loading l'ignore)
- `withGlow: true` réservé aux écrans de succès / confirmation finale

### `DonyBrandMark` / `DonyOperatorTile`

Pastille d'un réseau mobile money (initiale sur la couleur de la marque, `size` par défaut 40, rayon `size / 4`) et ligne de réseau (pastille, nom, sous-titre, case ou radio dessinée à droite, ligne entière tappable, 44 px minimum). L'état de sélection vit chez l'appelant.

```dart
DonyOperatorTile(
  brand: 'ORANGE',                 // null → ligne d'en-tête sans pastille
  title: 'Orange Money',
  subtitle: 'Détecté pour ce numéro',
  control: DonyOperatorControl.checkbox,   // checkbox | radio
  selected: true,
  onChanged: (v) => ...,
)
```

### `DonyActionTile` / `DonyActionTileGrid`

Tuile d'action façon « Outils » d'Activités : icône teintée, pastille d'état facultative, titre (2 lignes max) et description (2 lignes max, `subtitleMaxLines: 3` pour une échéance qui doit rester entière, comme la date limite de dépôt de la tuile Lieux du voyageur). Un tap ouvre l'écran ou la feuille annoncée. Lue par le lecteur d'écran comme un seul bouton (titre, pastille et description fusionnés). Utilisée par le hub Activités et par la grille « Votre envoi » de la fiche colis expéditeur.

```dart
DonyActionTileGrid(
  tiles: [
    DonyActionTile(
      iconName: 'bell',               // nom d'icône `DonyIcon`
      label: 'Alertes',
      subtitle: 'Paris → Dakar',      // optionnel
      color: cs.primary,              // bleu ou terracotta (cs.secondary) : teinte l'icône et son fond, jamais d'aplat plein
      badge: ToolStatusBadge(...),    // optionnel, sur sa propre ligne sous l'icône
      showNotificationDot: true,      // point ambre : du nouveau depuis la dernière visite (alertes seulement)
      onTap: () {},
    ),
    ...
  ],
)
```

La grille place deux tuiles par ligne (`DonySpacing.md` entre elles), lignes de hauteur égale (`IntrinsicHeight`). Une dernière tuile en nombre impair reste sur sa demi-largeur : elle ne s'étire jamais, sinon elle se lit comme une section à part. `ToolStatusBadge` (`ToolStatusTone` : `ready`, `todo`, `news`, `inProgress`) est la pastille habituelle.

---

## Règles obligatoires

1. **Jamais** de `Color(0xFF...)` hardcodé — toujours `DonyColors.X` ou `cs.X`
2. **Jamais** de `TextStyle(fontFamily: ...)` écrit à la main dans les widgets — `Theme.of(context).textTheme.X`. Polices embarquées, déclarées en `fonts:` dans le pubspec ; `google_fonts` retiré (téléchargement au démarrage, Sentry FLUTTER-2)
3. **Jamais** de `EdgeInsets.all(16)` en dur — `EdgeInsets.all(DonySpacing.base)`
4. **Jamais** de `BorderRadius.circular(23)` en dur pour les cards — `BorderRadius.circular(DonyRadius.card)`
5. **Jamais** de `shape` dans le `styleFrom` d'un bouton — le thème donne la forme ; `DonyRadius.button` pour un bouton dessiné sans widget Material
6. **Jamais** de `BorderRadius.circular(30)` en dur pour les sheets — `BorderRadius.circular(DonyRadius.sheet)`
7. **Toujours** `Theme.of(context).colorScheme` dans `build()` pour les couleurs sémantiques
8. `DonyColors.X` uniquement pour les contextes `const` ou les couleurs primitives non-sémantiques
9. `DonyTypography.caveat()` uniquement pour les accents cursifs décoratifs — jamais sur le corps du texte
10. **Jamais** `Image.asset('assets/mascottes/...')` direct — utiliser `DonyMascotte(type:)`

---

## Template écran secondaire

```dart
Scaffold(
  appBar: AppBar(
    title: Text('Titre'),  // style vient de textTheme.headlineLarge via AppTheme (Hanken Grotesk)
    centerTitle: false,
  ),
  body: SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(
      DonySpacing.lg, DonySpacing.xl, DonySpacing.lg, DonySpacing.huge,
    ),
    child: Column(children: [...]),
  ),
)
```

## Template écran principal

```dart
Scaffold(
  body: CustomScrollView(slivers: [
    SliverAppBar(
      pinned: true,
      expandedHeight: 110,
      centerTitle: false,
      flexibleSpace: FlexibleSpaceBar(
        title: Text('Titre'),  // Hanken Grotesk via textTheme
        expandedTitleScale: 1.5,
      ),
    ),
    SliverPadding(
      padding: const EdgeInsets.fromLTRB(
        DonySpacing.lg, DonySpacing.xl, DonySpacing.lg, DonySpacing.huge,
      ),
      sliver: SliverList(...),
    ),
  ]),
)
```
