# Demande de colis : articles visibles, contenu et photo obligatoires

**Date :** 2026-12-21. Validé sur maquette par le propriétaire (version C).

## Pourquoi

Sur un trajet au kilo avec prix par article, le bloc du poids occupait l'écran 1 : 2 articles sur 8 visibles (390 × 844). « Autre » s'affichait deux fois à l'écran 2.

## Approches

- A. Kilos sur une ligne, articles en liste : écartée.
- B. Deux onglets : écartée, un des deux choix reste caché.
- **C. Tuiles sur deux colonnes (retenue)** : kilos dans une bande compacte, articles dessous.
- D. Liste unique, E. Un écran par question : écartées.

## Écran 1

- Prix au kilo seul : écran inchangé.
- Prix au kilo et prix par article : « Composez votre colis », bande bleue (prix au kilo, reste, − / +, raccourcis), puis les tuiles.
- Ancien trajet sans prix au kilo : les tuiles seules.
- Dessins : ceux de « Mes prix par article » (`PriceItemArt`), colis ficelé pour un article libre.
- Total frais inclus au-dessus de « Suivant » dès qu'il y a quelque chose à payer (hors proposition de prix, où le champ « Votre prix » porte le montant).

## Écran 2

- Photo et contenu portent « Obligatoire ».
- Un contenu est toujours exigé, même avec des articles choisis.
- Un seul « Autre » : celui du voyageur ou du catalogue est retiré, l'app garde le sien, qui ouvre le champ. S'il est refusé par le voyageur, il n'est pas proposé.
- « Autre » coché sans texte bloque toujours (il disparaissait en silence).

## Hors périmètre

Le serveur accepte encore une demande sans photo : l'exiger casserait les anciennes versions de l'app.
