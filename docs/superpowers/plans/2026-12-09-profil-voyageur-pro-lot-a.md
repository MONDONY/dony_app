# Profil du voyageur pro, lot A : plan

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans. Steps use checkbox (`- [ ]`) syntax.

**Goal:** le profil public d'un GP Pro devient une vitrine (onglets Trajets, Prix, Avis, Infos) d'où l'on demande des kilos ou pose une question.

**Architecture:** le back expose la grille de prix publique d'un GP Pro et le nombre de trajets réalisés. L'app affiche une vue dédiée dans `ProfilePublicScreen` quand `profile.gpPro` ; les autres profils gardent l'écran actuel. La sélection d'articles vit dans un cubit et part pré-remplie vers `/bids/new`.

**Tech Stack:** Spring Boot 3.4 / Java 21 ; Flutter, BLoC, GoRouter.

**Spec:** `docs/superpowers/specs/2026-12-09-profil-voyageur-pro-design.md`

## Global Constraints
- Back fusionné avant l'app ; l'app tolère l'ancien back (404/405 sur la grille publique → onglet Prix masqué ; `completedTripsCount` absent → chiffre masqué).
- Jamais le net du voyageur à un tiers : seulement `PriceGridService.displayPrice`, avec la devise active du voyageur et le drapeau « prix hors frais ».
- Blocage : même 404 qu'un compte inexistant. Grille publique : GP Pro seulement, sinon 404.
- Cartes de trajet actuelles (`TravelerCard`), inchangées. Nouveau style : `DonyRadius.card` 23, `field` 20, `sheet` 30, boutons pilule, actif bleu marine. Ni jaune, ni billet, ni italique, ni dégradé.
- Pas de `setState` ni `Navigator.push`. Boutons des feuilles dans `stickyBottom`. Libellés de bouton sur une ligne en FR et EN à 360 dp.
- Textes FR et EN ; fiches assistant `ecran-profil-public` FR et EN mises à jour dans la PR back.
- Couverture ≥ 90 % des deux côtés.

## Review Focus
1. GP Pro sans grille de prix : onglet Prix montre seulement « au kilo », pas d'erreur.
2. Aucun trajet ouvert : « Envoyer un colis » et « Écrire » proposent de s'abonner, aucun écran vide.
3. Article choisi absent de la grille du trajet choisi : la demande s'ouvre sans lui et le dit.
4. Profil du pro lui-même : aperçu sans barre d'action.
5. Expéditeur sans identité vérifiée qui touche « Écrire » : feuille de vérification, comme aujourd'hui.

---

### Task 1 (back) : grille de prix publique
**Files:** `matching/PublicPriceGridController.java`, `matching/dto/PublicPriceGridResponse.java`, `PriceGridService.getPublicGrid`, tests `PublicPriceGridControllerTest`, `PriceGridServiceTest`.
- `GET /travelers/{travelerId}/price-grid`, `hasAnyRole('SENDER','TRAVELER')`.
- Réponse `{currency, priceBeforeServiceFee, items:[{label, unitPriceDisplay}]}`, ordre `position`.
- 404 `user-not-found` : inconnu, masqué par blocage, ou pas GP Pro. Liste vide permise.
- Tests : GP Pro → prix affichés et devise ; non GP Pro → 404 ; bloqué → 404 ; net jamais présent dans le JSON.

### Task 2 (back) : trajets réalisés et fiches
- `ProfilePublicResponse.completedTripsCount` (`user.getTotalTrips()`), porté par `withStores`.
- Test service. Fiches `ecran-profil-public.md` FR et EN : onglets, envoyer un colis, écrire.

### Task 3 (app) : données
- `ProfilePublicModel.completedTripsCount` (`int?`).
- `PublicPriceGrid` (`currency`, `priceBeforeServiceFee`, `items`) + `PriceGridRepository.fetchPublic(travelerId)` → `null` sur 404/405.
- Tests JSON et repository.

### Task 4 (app) : `GpProShowcaseCubit`
- État : `tab`, `grid` (chargé, absent, chargement), `quantities` (label → qté).
- `selectTab`, `increment(label)`, `decrement(label)`, `total`, `selectedCount`.
- Tests bloc_test.

### Task 5 (app) : la vue vitrine
- `gp_pro_showcase_view.dart` (part de `profile_public_screen.dart`, pour réutiliser ses sections privées).
- Bandeau bleu marine bas, carte d'identité bleue (photo, nom, badges, 3 chiffres), onglets pilule, contenu par onglet, barre du bas.
- Prix : étiquettes avec icône, prix, −/+ ; « Tout le reste, au kilo, dès X » d'après les trajets ouverts ; barre total + « Choisir un trajet ».
- Avis : note, répartition, derniers avis, « Voir tous les avis ».
- Infos (« Magasins » si magasins) : magasins, vérifications, entreprise, langues, à propos.
- Tests widget : onglets, sans grille, sans trajet, sans avis, propre profil, FR/EN 360 dp.

### Task 6 (app) : envoyer et écrire
- `CreateBidArgs.initialGridQuantities` (`Map<String,int>` par libellé) appliqué à l'ouverture de `CreateBidScreen`, libellés comparés sans casse ni espaces ; articles absents signalés.
- Feuille « Quel départ ? » (plusieurs trajets) : par trajet, kilos libres et « vos articles passent » / « au kilo seulement ».
- « Écrire » : un trajet → `AskQuestionCubit.ask` ; plusieurs → même feuille ; aucun → s'abonner.
- Tests widget et du pré-remplissage.

### Task 7 : vérification
- `./mvnw test` ciblé puis CI ; `flutter analyze`, suite complète, couverture.
- Émulateur staging (back staging déployé seulement après fusion back : tester d'abord l'app contre staging actuel = repli sans grille, puis avec).
