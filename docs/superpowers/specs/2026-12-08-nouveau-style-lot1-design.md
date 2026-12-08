# Nouveau style de l'app, lot 1 : boutons, arrondis et composants communs

Statut : à valider par le propriétaire. Relevé fait sur `origin/main` (cb7efd640, 08/12/2026).

## Pourquoi

Le 08/12/2026, devant les maquettes du profil voyageur pro, le propriétaire a validé leur façon de dessiner les boutons et les arrondis, et l'a demandée pour toute l'app. Il a aussi demandé de garder les cartes de trajet actuelles.

Maquettes : https://claude.ai/artifact/AQLThgpbUZjUTCwcHeqgMm (planche « Les règles du style » et 15 écrans).

## Objectif

Après ce lot, toute l'app a les nouveaux boutons, arrondis, filtres, cartes et feuilles, sans qu'aucun parcours, texte ou règle métier ne change.

## Ce qui change

| Élément | Aujourd'hui | Nouveau |
|---|---|---|
| Bouton principal | arrondi 14 | arrondi complet, hauteur 52 inchangée |
| Bouton secondaire | contour bleu | fond bleu clair, sans contour |
| Retour, fermer, appeler | carré arrondi (10) | rond |
| Cartes | arrondi 16, contour gris | arrondi 26, ombre légère, contour atténué |
| Feuilles du bas | arrondi 24 | arrondi 32 |
| Fenêtres de dialogue | arrondi 20 | arrondi 26 |
| Champs de formulaire | arrondi 12 | arrondi 24, contour gardé |
| Recherche, saisie de message | complet / 20 avec contour | fond gris, sans contour |
| Filtres (`DonyChip`) | petit, contour | plus grand ; actif en bleu marine, texte blanc |
| Sélecteur à deux choix | capsule blanche | capsule bleu marine, texte blanc |
| Bulles de message | arrondi 16 | arrondi 26, petit coin 8 |

## Ce qui ne change pas

- Les cartes de trajet : recherche (`traveler_card.dart`) et Mes trajets (`trip_card.dart`) gardent l'arrondi 16, leur contour et leur contenu. Même chose pour leur squelette de chargement et l'affiche partagée d'un trajet.
- Les couleurs, les textes, les icônes, la police, les parcours.
- Aucun dégradé.

## Écarts assumés avec la planche

- **Hauteur des boutons : 52, pas 54.** Une quarantaine de tests vérifient 52 ; deux points ne se voient pas.
- **Les champs de formulaire gardent leur contour.** Sans lui, le fond du champ (#F2F1ED) ne se distingue presque pas de l'écran (#FAFAF8, contraste 1,08). Le projet exige 3 pour 1 (`theme_contrast_audit_test.dart`). Décision à confirmer par le propriétaire.

## Hors de ce lot

- Grands titres, états en minuscules, fiche du colis sans billet, barre du bas : lot 2, écran par écran.
- Profil voyageur pro et écrans jamais dessinés : lot 3.

## Approches

1. **Retenue : changer les jetons et les composants communs, figer les cartes de trajet.** Les écrans suivent d'un coup. Il faut protéger ce qui ne doit pas bouger et relire les écrans à l'œil.
2. Créer un second thème derrière un drapeau. Retour arrière instantané, mais deux styles à maintenir et à tester partout.
3. Refaire écran par écran. Moins de surprises, mais l'app resterait à moitié ancienne pendant des semaines.

## Accessibilité

- Bouton secondaire : `primary` sur `primaryContainer` donne 4,58 en clair et 4,85 en sombre (minimum 4,5).
- En contraste élevé, le bouton secondaire, les filtres, les cartes et la saisie gardent un contour visible.
- Zones tactiles : 44 points au minimum, comme aujourd'hui.

## Livraison

Une seule PR sur `dony_app`, sans PR backend. La fusion sur `main` envoie automatiquement un build aux testeurs internes (TestFlight et Play interne) ; la production reste une décision du propriétaire.

## Ajustement du 08/12, après essai dans l'app

Le propriétaire trouve les bordures trop arrondies. Valeurs finales : cartes, dialogues et bulles 20 (au lieu de 26), champs 16 (au lieu de 24), feuilles du bas 28 (au lieu de 32). Boutons et filtres restent entièrement arrondis. Les cartes de demande d'envoi gardent 16, comme les cartes de trajet de la même liste.

## Ajustement du 09/12

Le propriétaire demande d'augmenter un peu les arrondis. Valeurs finales, entre les deux essais : cartes, dialogues et bulles 23, champs 20, feuilles du bas 30. Boutons, filtres et cartes de trajet inchangés.
