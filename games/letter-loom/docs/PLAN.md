# Purlword : plan 2.5D et qualité (proposé le 14 décembre 2026)

Suite de `docs/AUDIT.md`. **Aucun code n'est écrit tant que tu n'as pas validé.** Tu peux valider tout le plan,
ou seulement certaines étapes, ou changer l'ordre.

Règles pour chaque étape : changements ciblés, pas de réécriture ; les images passent par
`tools/render_icons_3d.gd` ; aucun addon ajouté ; à la fin de l'étape je liste les fichiers touchés, j'explique
comment tester dans Godot, je lance les tests, et je fais un commit.

## Ce que « 2.5D » veut dire pour Purlword

Un puzzle de mots ne devient pas isométrique. Le 2.5D ici, c'est quatre règles appliquées partout :

1. **Un seul angle de vue** : tout est vu d'un peu au-dessus (environ 30 degrés), jamais de face ni de dessus.
2. **Une seule lumière** : en haut à gauche, donc une ombre portée en bas à droite sous chaque objet.
3. **Des couches** : fond, décor, plateau, objets, interface, qui bougent à des vitesses différentes.
4. **De l'épaisseur** : chaque objet montre sa tranche (tuiles, cadre, boutons de niveau).

## Étapes

### Étape 0 : mettre le travail à l'abri (P0)
- Un commit de tout l'état actuel (AAB 1.0.4), sur la branche en cours.
- Test : `git status` propre.
- Durée : courte. **À faire en premier, quoi qu'on décide ensuite.**

### Étape 1 : vérité du téléphone (P0)
- Tu installes l'AAB 1.0.4 sur ton téléphone ; je te donne les commandes.
- Je mesure avec toi : fluidité sur la carte et en jeu, mémoire, temps de démarrage, encoche.
- Livrable : une courte note de mesures dans `docs/`. Elle peut changer l'ordre des étapes suivantes.

### Étape 2 : zone sûre (P0 si l'étape 1 montre un recouvrement)
- Un seul endroit (`Look` ou `main.gd`) lit la zone sûre de l'écran et donne les marges ; le HUD, les boutons
  du haut et la barre du bas s'y calent.
- Test : capture avec une encoche simulée, et sur ton téléphone.

### Étape 3 : plateau de jeu en 2.5D (P1)
- Cadre du métier en creux : fond avec ombre intérieure, bords en bois avec épaisseur.
- Tuiles : tranche visible en bas, ombre portée commune ; une colonne soulevée monte vraiment (ombre plus
  large et décalée).
- Léger effet de couches : le fond se décale un peu quand on fait glisser une colonne.
- Test : `tests/capture_screens.gd` et jeu dans Godot ; le respect de « Animations calmes » est vérifié.

### Étape 4 : carte en 2.5D (P1)
- Tous les objets re-rendus avec le même angle de vue (pont, fleurs, arbres, parasol).
- Une seule fonction d'ombre portée, appliquée à tous les objets ; suppression des ellipses au cas par cas.
- Tri du haut vers le bas pour que l'objet le plus proche passe devant.
- Couches : nuages et oiseaux défilent plus vite que le sol.
- Test : `tests/capture_map.gd` à midi, au crépuscule et de nuit ; `tests/bench_map.gd` avant et après.

### Étape 5 : Purl en 3D (P1)
- Corps rendu en 3D, yeux et bouche en couches séparées pour garder clignement, regard et humeurs.
- Les apparences de la boutique passent par teinte ; je liste avant de coder celles qui ne se transposent pas.
- Test : écran de niveau, victoire, boutique de styles.

### Étape 6 : accueil et roue (P1)
- Écran de la grande roue en 3D, comme la petite roue de l'accueil.
- Accueil allégé : les six offres rondes regroupées en un bouton « Cadeaux » (tâche H-01 du backlog).
  **Changement visible de l'interface : je te montre une maquette avant.**

### Étape 7 : performance (P1)
- Styles de boîtes créés une fois au lieu d'à chaque image.
- Fond animé moins coûteux quand le joueur ne touche pas l'écran.
- Génération des niveaux hors du fil principal.
- Test : mêmes mesures qu'à l'étape 1, avant et après, sur ton téléphone.

### Étape 8 : difficulté et mots (P0 avant sortie publique)
- Re-mesurer les chiffres du backlog, puis traiter B-01 à B-03 et C-01 (générateur versionné, anti-répétition,
  courbe de difficulté, liste de mots élargie).
- C'est le seul chantier qui ne peut plus se faire après la sortie sans changer les niveaux des joueurs.

### Étape 9 : AAB 1.0.5
- versionCode 19, captures du store refaites et relues une par une, kit validé.
- Aucun envoi sur Google Play sans ton accord explicite.

## Ordre conseillé

0, 1, 2, puis 3 et 4 (le cœur du 2.5D), puis 5, 6, 7. L'étape 8 peut passer avant si tu veux sortir vite :
c'est elle qui décide si les joueurs restent, plus que le look.

## Ce que je ne propose pas

- Grille isométrique, trafic, économie de ville : hors sujet pour un puzzle de mots.
- Passage en vraie 3D temps réel : coûteux sur téléphone d'entrée de gamme, sans gain pour ce jeu.
- Refonte de `Game` ou découpage des gros fichiers : aucun bénéfice visible pour le joueur aujourd'hui.

## Ta décision

Dis-moi : « valide tout », ou les numéros d'étapes à faire, ou ce que tu veux changer.
