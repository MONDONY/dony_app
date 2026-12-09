# Nouveau style, lot 1 : plan d'implémentation

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Donner à toute l'app les nouveaux boutons, arrondis, filtres, cartes et feuilles, sans toucher aux cartes de trajet ni aux parcours.

**Architecture:** On change les jetons `DonyRadius` et les composants de `lib/core/design/`, puis les 36 boutons qui écrivent leur propre arrondi. Les cartes de trajet passent sur un jeton figé `tripCard` avant que `card` ne change.

**Tech Stack:** Flutter, Material 3, tests de widgets `flutter_test`.

**Spec:** `docs/superpowers/specs/2026-12-08-nouveau-style-lot1-design.md`

## Global Constraints

- Valeurs : `card` 26, `sheet` 32, `button` 999, `field` 24, `tripCard` 16. `xs`, `sm`, `md`, `lg`, `xl`, `iconBtn`, `full` ne changent pas.
- Hauteur des boutons : 52.
- Couleurs unies uniquement, via `Theme.of(context).colorScheme`. Aucun dégradé.
- Aucun texte modifié, donc aucun fichier `.arb` modifié.
- Contraste élevé (`context.a11y.highContrast`) : tout élément qui perd son contour le retrouve, couleur `cs.outline`, épaisseur 1,5.
- Pas de `setState` ajouté, pas de `Navigator.push`.
- Un seul processus Flutter à la fois. Branche dédiée, aucun `Co-Authored-By`.

## Review Focus

1. Un libellé long dans un bouton entièrement arrondi à 360 dp, en français et en anglais : il reste sur une ligne, sans déborder (tâche 2).
2. Le contraste élevé : bouton secondaire, filtre et carte gardent un contour (tâches 2, 4 et 6).
3. Un champ de plusieurs lignes avec un arrondi de 24 : le texte n'est pas rogné dans les coins (tâche 5).
4. Le compteur gris d'un segment actif : il doit rester lisible sur le bleu marine (tâche 4).
5. Le chargement de la recherche : le squelette a le même arrondi que la carte qui le remplace (tâche 1).

---

### Task 0: Préparer l'espace de travail

- [ ] **Step 1:** Depuis `dony_app/`, créer le worktree : `git fetch origin main && git worktree add ../dony_app-worktrees/nouveau-style-lot1 -b feature/nouveau-style-lot1 origin/main`
- [ ] **Step 2:** Copier dans le worktree les fichiers non suivis nécessaires au build (`env.*.json`, fichiers Firebase) et les deux documents de ce lot (`docs/superpowers/specs/` et `plans/`), puis `flutter pub get`.
- [ ] **Step 3:** Relever l'état de départ : `flutter analyze && flutter test --exclude-tags golden`. Attendu : aucun problème, tout vert. Un échec déjà présent est noté, pas corrigé ici.

### Task 1: Jetons, et cartes de trajet figées

**Files:**
- Modify: `lib/core/design/tokens/spacing_tokens.dart` (classe `DonyRadius`)
- Modify: `lib/features/matching/presentation/widgets/traveler_card.dart:226`
- Modify: `lib/features/matching/presentation/widgets/trip_card.dart:176`
- Modify: `lib/core/design/widgets/poster/poster_parts.dart:149`
- Modify: `lib/core/design/widgets/dony_card.dart`, `lib/core/design/widgets/dony_skeleton.dart` (`DonyTripCardSkeleton`)
- Create: `test/core/design/tokens/radius_tokens_test.dart`
- Test: les fichiers de test existants de `TravelerCard` et `TripCard`

**Interfaces:**
- Produces: `DonyRadius.button`, `DonyRadius.field`, `DonyRadius.tripCard` (`static const double`) ; `DonyCard({..., double radius = DonyRadius.card})`.

- [ ] **Step 1: Écrire les tests**

```dart
test('rayons du nouveau style', () {
  expect(DonyRadius.card, 26);
  expect(DonyRadius.sheet, 32);
  expect(DonyRadius.button, 999);
  expect(DonyRadius.field, 24);
  expect(DonyRadius.tripCard, 16);
});
```

Plus trois tests de widget, « garde l'arrondi 16 », pour `TravelerCard`, `TripCard` et `DonyTripCardSkeleton` : le `borderRadius` du conteneur de la carte vaut `BorderRadius.circular(16)`, avec 16 écrit en dur pour qu'un futur changement de jeton casse le test.

- [ ] **Step 2:** `flutter test test/core/design/tokens/radius_tokens_test.dart`. Attendu : échec, `button` n'existe pas.
- [ ] **Step 3:** Ajouter les trois jetons et passer sur `tripCard` les quatre usages ci-dessus : recherche, Mes trajets, affiche, squelette (le squelette via `DonyCard(radius: DonyRadius.tripCard)`). Ensuite seulement, passer `card` à 26 et `sheet` à 32.
- [ ] **Step 4:** Relancer ces tests et `flutter test test/core/design test/features/matching --exclude-tags golden`. Attendu : vert.
- [ ] **Step 5:** `git commit -am "feat(design): nouveaux rayons, cartes de trajet figées à 16"` (après `git add` du nouveau test).

### Task 2: `DonyButton` et boutons du thème

**Files:**
- Modify: `lib/core/design/widgets/dony_button.dart`
- Modify: `lib/core/design/theme/app_theme.dart:164-197`
- Test: `test/core/design/widgets/dony_button_test.dart`, `test/core/design/theme/app_theme_test.dart`

**Interfaces:**
- Consumes: `DonyRadius.button`.

- [ ] **Step 1: Écrire les tests**
  - `primary` : le conteneur a `BorderRadius.circular(DonyRadius.button)` et une hauteur de 52.
  - `secondary` : fond résolu égal à `cs.primaryContainer`, `side` égal à `BorderSide.none`, hauteur 52.
  - `secondary` en contraste élevé : `side` de couleur `cs.primary` et d'épaisseur 1,5.
  - Pour « Changer de destinataire » et « Request a new appointment », à 360 dp de large : `tester.takeException()` est nul et la hauteur vaut 52.
  - Thème : `filledButtonTheme`, `outlinedButtonTheme` et `textButtonTheme` ont une forme d'arrondi `DonyRadius.button`.
- [ ] **Step 2:** Lancer les deux fichiers. Attendu : échecs sur l'arrondi et le fond.
- [ ] **Step 3:** Modifier `_GlowButton` (arrondi), la variante `secondary` (fond `cs.primaryContainer`, texte `cs.primary`, sans contour hors contraste élevé) et les trois thèmes de boutons. Les ombres et la variante `flat` ne changent pas.
- [ ] **Step 4:** Relancer, puis `flutter test test/a11y`. Attendu : vert.
- [ ] **Step 5:** Commit `feat(design): boutons entièrement arrondis, secondaire en fond clair`.

### Task 3: Les 36 boutons qui écrivent leur arrondi (22 fichiers)

**Files (Modify), `lib/features/` sous-entendu :**
- `ai_form_draft/presentation/widgets/ai_entry_card.dart` (1)
- `auth/presentation/screens/auth_method_screen.dart` (2, et le rayon local ligne 754)
- `company_stores/presentation/widgets/store_place_card.dart` (1)
- `matching/presentation/widgets/` : `bid_detail/sender_hero_card.dart` (1), `bid_detail/traveler_hero_card.dart` (1), `billet/billet_talon.dart` (5), `block_user_action.dart` (2), `cancellation_dialog.dart` (2), `create_announcement/trip_price_section.dart` (1)
- `package_request/presentation/` : `screens/sender/create_wizard/steps/step_3_recap_budget.dart` (1), `screens/traveler/package_request_public_detail_screen.dart` (1), `widgets/request_detail/compatible_traveler_card.dart` (1)
- `payments/presentation/widgets/dony_payment_sheet.dart` (1)
- `profile/presentation/screens/profile_public_screen.dart` (2, via la variable `shape` ligne 1742)
- `referral/presentation/screens/referral_screen.dart` (3)
- `support/presentation/widgets/support_whatsapp_card.dart` (1)
- `tracking/presentation/` : `screens/scan_confirm_screen.dart` (2), `screens/scan_identify_screen.dart` (1), `screens/scan_photo_screen.dart` (2), `widgets/suivi_track_panel.dart` (1), `widgets/suivi_validate_content.dart` (3), `widgets/suivi_validation_toast.dart` (1)
- Ne pas toucher, déjà entièrement arrondis : `tracking/presentation/screens/suivi_screen.dart` et `auth/presentation/screens/onboarding_screen.dart`.
- Create: `test/core/design/button_shape_guard_test.dart`

- [ ] **Step 1: Écrire le test de garde**

Il lit tous les `.dart` de `lib/`, isole chaque appel `ElevatedButton|FilledButton|OutlinedButton|TextButton.styleFrom(...)` jusqu'à sa parenthèse fermante, et échoue en listant `fichier:ligne` si l'appel contient `circular(` avec autre chose que `DonyRadius.button` ou `DonyRadius.full`.

- [ ] **Step 2:** `flutter test test/core/design/button_shape_guard_test.dart`. Attendu : échec, avec la liste ci-dessus.
- [ ] **Step 3:** Pour chaque bouton, supprimer `shape:` quand le thème suffit, sinon utiliser `DonyRadius.button`. Les hauteurs, couleurs et marges ne changent pas. Le bouton d'un `InkWell` voisin prend le même arrondi.
- [ ] **Step 4:** Relancer le test de garde, puis `flutter test test/features --exclude-tags golden`. Attendu : vert.
- [ ] **Step 5:** Commit `feat(design): mêmes boutons arrondis sur tous les écrans`.

### Task 4: Retour, filtres et sélecteur

**Files:**
- Modify: `lib/core/design/widgets/dony_app_bar.dart:129,194`, `lib/features/messaging/presentation/chat_screen.dart:1010`
- Modify: `lib/core/design/widgets/dony_chip.dart`, `lib/core/design/widgets/dony_segmented_control.dart`
- Test: `dony_app_bar_test.dart`, `dony_input_widgets_test.dart`, `dony_segmented_control_test.dart` (dans `test/core/design/widgets/`)

- [ ] **Step 1: Écrire ou mettre à jour les tests**
  - Retour : conteneur rond de 40, fond `cs.surfaceContainerHighest`, icône `cs.onSurface`. Les assertions sur `iconBtn` du fichier existant sont remplacées.
  - `DonyChip` actif : fond `cs.inverseSurface`, texte `cs.onInverseSurface`, sans contour. Inactif : fond `cs.surfaceContainerHighest`, texte `cs.onSurface`, sans contour. Les deux : hauteur visible d'au moins 40, zone tactile d'au moins 44.
  - `DonyChip` inactif en contraste élevé : contour `cs.outline` de 1,5.
  - `DonySegmentedControl` : capsule active `cs.inverseSurface`, libellé actif `cs.onInverseSurface`, compteur `neutral` du segment actif en `cs.onInverseSurface`, hauteur 46.
- [ ] **Step 2:** Lancer les trois fichiers. Attendu : échecs sur ces valeurs.
- [ ] **Step 3:** Implémenter. `DonyChip` : marges 16 et 10. Sélecteur : arrondi `DonyRadius.full` dehors et dedans. Bouton d'appel de la conversation : rond, couleurs inchangées. Le jeton `iconBtn` reste pour les tuiles d'icônes.
- [ ] **Step 4:** Relancer, puis `flutter test test/a11y test/features/messaging test/features/home --exclude-tags golden`. Attendu : vert.
- [ ] **Step 5:** Commit `feat(design): retour rond, filtres et sélecteur en bleu marine`.

### Task 5: Champs, saisie de message et bulles

**Files:**
- Modify: `lib/core/design/theme/app_theme.dart:133-163`, `lib/core/design/widgets/dony_text_field.dart:273`, `lib/core/widgets/parcel_value_field.dart:219`
- Modify: `dony_chat_composer.dart:109`, `dony_chat_bubble.dart:30-31`, `dony_nego_bubble.dart:42-43` (dans `lib/core/design/widgets/`)
- Modify: les `OutlineInputBorder` locaux d'arrondi `DonyRadius.md`, `DonyRadius.lg` ou 12 trouvés par `git grep -n "OutlineInputBorder(" -- lib/features` (22 fichiers)
- Test: `app_theme_test.dart`, `dony_chat_composer_test.dart`, `dony_chat_bubble_test.dart`, `dony_nego_widgets_test.dart`

- [ ] **Step 1: Écrire ou mettre à jour les tests**
  - Thème : les quatre bordures de champ ont l'arrondi `DonyRadius.field` et gardent leurs couleurs actuelles.
  - `DonyTextField(maxLines: 5)` rempli de cinq lignes à 360 dp : `tester.takeException()` est nul et le texte commence à au moins 16 du bord gauche.
  - Saisie de message : fond `cs.surfaceContainerHighest`, sans contour ; contour `cs.outline` de 1,5 en contraste élevé.
  - Bulle : grands coins `DonyRadius.card`, petit coin `DonyRadius.sm`.
- [ ] **Step 2:** Lancer ces fichiers. Attendu : échecs sur l'arrondi et le fond.
- [ ] **Step 3:** Implémenter. Les champs locaux sans contour et ceux déjà en `DonyRadius.full` ne changent pas. La saisie de message prend l'arrondi 26 : elle peut grandir jusqu'à 132 de haut.
- [ ] **Step 4:** Relancer, puis `flutter test test/a11y test/features/messaging --exclude-tags golden`. Attendu : vert, y compris « contour des champs », qui n'est pas modifié.
- [ ] **Step 5:** Commit `feat(design): champs, saisie et bulles plus arrondis`.

### Task 6: Cartes et fenêtres de dialogue

**Files:**
- Modify: `lib/core/design/widgets/dony_card.dart`, `lib/core/design/widgets/dony_dialog.dart:98,218`
- Test: `dony_form_widgets_test.dart`, `dony_dialog_test.dart`

**Interfaces:**
- Consumes: `DonyCard.radius` (tâche 1).

- [ ] **Step 1: Écrire les tests**
  - `DonyCard`, avec et sans `onTap` : arrondi `radius`, ombre `DonyShadow.sm`, contour `cs.outline` à 60 %.
  - `DonyCard` en contraste élevé : contour `cs.outline` plein, 1,5.
  - `DonyTripCardSkeleton` : toujours arrondi 16 (test de la tâche 1 encore vert).
  - Dialogues : arrondi `DonyRadius.card`.
- [ ] **Step 2:** Lancer les deux fichiers. Attendu : échecs sur l'ombre et l'arrondi.
- [ ] **Step 3:** Donner à toutes les `DonyCard` la décoration de la version surélevée actuelle. `elevated` ne garde que l'effet d'appui. `CardThemeData` garde son contour pour les `Card` écrites à la main.
- [ ] **Step 4:** Relancer, puis `flutter test test/core/design --exclude-tags golden`. Attendu : vert.
- [ ] **Step 5:** Commit `feat(design): cartes et dialogues plus arrondis, ombre légère`.

### Task 7: Documentation, relecture à l'œil et PR

**Files:**
- Modify: `lib/core/design/CLAUDE.md` et `lib/core/design/AGENTS.md` (rayons, bouton, champ, carte, règles 4 à 6), `CLAUDE.md` à la racine (ligne « Border radius » et arrondi des bottom sheets)
- Modify: `test/core/design/widgets/golden/dony_widgets_golden_test.dart` (son thème recopié) et ses images

- [ ] **Step 1:** Mettre à jour les trois documents avec les valeurs de « Global Constraints », et y écrire que les cartes de trajet utilisent `tripCard`.
- [ ] **Step 2:** Aligner le thème recopié du test golden, puis `flutter test --update-goldens --tags golden`. Regarder chaque image modifiée avant de la garder.
- [ ] **Step 3:** `flutter analyze && flutter test --coverage --exclude-tags golden`. Attendu : aucun problème, tout vert, couverture d'au moins 90 %.
- [ ] **Step 4:** Relire dans l'app (simulateur, environnement staging), en clair puis en sombre, en français puis en anglais, à 360 dp : connexion, recherche, détail d'un trajet, demande en 4 écrans, Mes colis, fiche du colis, suivi, messages, conversation, discussion de prix, publier un trajet, Mes trajets, Mon argent, Moi, une feuille du bas, une fenêtre de dialogue. Refaire recherche, demande et conversation en contraste élevé. Noter et corriger : texte rogné dans un coin, bouton sur deux lignes, coins intérieurs qui jurent avec la carte.
- [ ] **Step 5:** Pousser la branche et ouvrir la PR. La description dit que les cartes de trajet sont figées et qu'aucune PR backend n'est nécessaire.
- [ ] **Step 6:** Fusionner seulement quand tous les checks sont « pass », puis supprimer le worktree et la branche. La fusion envoie un build aux testeurs internes.
