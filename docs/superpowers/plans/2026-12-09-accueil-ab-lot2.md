# Accueil A/B — lot 2 : le nouvel accueil (groupe `test`)

Maquettes : canevas « Nouvel accueil Yadony », page Accueil, rangée « Proposition A détaillée » (AccueilEnvoi, AccueilVoyage, AccueilSansAction, Services).
Prérequis : lot 1 fusionné (PR #919, `HomeExperienceCubit`), nouveau style fusionné (PR #916).

## Règle d'aiguillage

- Branche 0 du shell (`router.dart` ~l.2345) : `HomeExperienceCubit.state == test` → `HomeHubScreen` ; sinon `HomeScreen` inchangé.
- La recherche complète du groupe test reste `HomeScreen` sur une route poussée (`/recherche`), retouchée au lot 3 (liste par défaut, « ← Accueil », bouton Carte).
- Barre du bas (`main_shell.dart` l.553) : groupe test → libellé « Accueil » (nouvelle clé `shellTabHome`), icône maison ; control inchangé.

## Écran `HomeHubScreen` (feature `home`, bloc/data/presentation)

Ordre, de haut en bas :
1. En-tête actuel : favoris, pilule « Tous les trajets » (ouvre `/recherche`), `HomePublishButton`, cloche. Extraire `_FavoritesButton`, `_CorridorBar`, `_NotificationBell` de `home_screen.dart` vers `widgets/` (publics, sans changement de rendu pour control).
2. `SearchModeSelector` (J'envoie / Je voyage), mode gardé dans un `HomeHubCubit`.
3. **En ce moment**, seulement s'il y a des actions à faire, avant les services :
   - Demandes reçues à traiter : `TravelerBidsState.pendingCount` → `/demandes`.
   - Discussions de prix où c'est à moi : `negotiationsShortcutCounts(...).awaitingMe` → `/negotiations`.
   - Confirmations en attente : `PendingConfirmationState.items` (vide tant que `kHandoverConfirmationsLive` est éteint).
   - Jamais « Aucune… » ; liste avec bouton par ligne ; rien à faire → bloc absent.
4. **Nos services**, une ligne qui défile : Envoyer un colis, Publier un trajet, Billets d'avion, Suivre un colis, Mes alertes, Mon portefeuille, Parrainage, Shopping « Bientôt » ; « Tout voir » ouvre la feuille « Tous les services » (familles Envoyer, Voyager, Billets et alertes, Mon compte, Bientôt).
5. **Voyageurs disponibles** (mode envoi) ou **Colis à transporter** (mode voyage) : 5 premiers résultats en cartes qui défilent (`AnnouncementBloc` / `PackageRequestSearchBloc`, même requête par défaut que l'accueil actuel), bouton « Voir les N voyageurs » → `/recherche`. Au lot 2 la carte est la carte actuelle en largeur fixe ; la carte compacte B arrive au lot 4.
6. **Nos offres** : parrainage (« Invitez vos proches ») ; alerte prix vols si `FlightAlertsCubit` en a une.
7. **Billets d'avion** : `ActivitesFlightsSection` réutilisé tel quel, puis « Rechercher un vol ».

## Mesure

- `logScreen` automatique (`/home` reste le nom d'écran) + événements `home_hub_*` : `home_hub_service_tapped` (`service`), `home_hub_action_tapped` (`action`), `home_hub_see_all_tapped` (`section`), `home_hub_shopping_soon_tapped` ; tous avec `experience`.
- `home_card_opened` réutilisé pour les cartes du carrousel (`source: hub`).

## Textes

Nouvelles clés FR + EN : `shellTabHome`, `homeHubServicesTitle` (« Nos services »), `homeHubOffersTitle`, `homeHubSoon` (« Bientôt »), `homeHubShopping`, `homeHubAllServicesTitle`, `homeHubSeeTravelers(count)`, `homeHubSeeParcels(count)`, libellés des actions. Vérifier FR et EN à 360 dp (libellés d'une ligne).

## Tests

Widget tests de `HomeHubScreen` (avec et sans actions, deux modes, services, carrousel vide), du cubit, de l'aiguillage du shell (control → `HomeScreen`, test → `HomeHubScreen`), golden-free ; couverture ≥ 90 % sur le nouveau code.

## Hors lot 2

Lot 3 : liste par défaut, « ← Accueil » sur la ligne de recherche, bouton Carte / Trajets / Colis. Lot 4 : carte compacte B, bandeau B1, feuille des départs. Fiche assistant « accueil » dans une PR back jumelle avant l'allumage du flag.
