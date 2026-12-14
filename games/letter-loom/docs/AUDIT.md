# Purlword : audit du 14 décembre 2026

État audité : arbre de travail après l'AAB 1.0.4 (versionCode 18), Godot 4.7.2, rendu `gl_compatibility`.
Le brief d'origine visait un city builder ; il est appliqué ici à Purlword. Les chantiers propres à un city
builder (grille isométrique `TileMapLayer`, trafic `AStarGrid2D`, économie de ville) ne s'appliquent pas à un
puzzle de mots et sont remplacés par leur équivalent : plateau et carte en 2.5D, monde vivant, mobile.

Priorités : **P0** bloquant avant sortie, **P1** important, **P2** confort.
Chaque constat dit s'il est **mesuré** (commande lancée pendant l'audit) ou **lu** (vu dans le code, pas mesuré).

## 1. Résumé

Le jeu est sain côté règles et tests, et le look a beaucoup progressé en une journée. Les trois vrais risques
sont ailleurs :

1. **Rien n'est commité depuis `def0ef4`** : 65 fichiers modifiés, et trois AAB (1.0.2, 1.0.3, 1.0.4) sortis
   d'un arbre non enregistré. Un fichier a déjà été abîmé une fois aujourd'hui, réparé à la main.
2. **Aucun essai sur téléphone** depuis le nouveau look : ni fluidité, ni mémoire, ni encoche.
3. **Le look est « 3D posé sur du plat », pas encore du 2.5D** : les objets ont du volume, mais ni l'angle de
   vue, ni la lumière, ni les ombres ne sont communs.

## 2. Architecture

| # | Constat | Preuve | Priorité |
|---|---|---|---|
| A1 | Règles bien séparées de l'affichage : `src/logic/` (24 fichiers) sans dessin, `src/ui/` dessine et route les gestes | lu | bon point |
| A2 | `Game` (autoload, 719 lignes) porte sauvegarde, pièces, étoiles, styles, série, pubs, horloge ; l'UI y accède 363 fois en direct | mesuré (`grep "Game\."`) | P2 |
| A3 | Seulement 3 signaux dans tout le projet ; les écrans appellent `main.show_*()` (19 appels) | mesuré | P2 |
| A4 | Deux gros fichiers de dessin : `map_world.gd` (1209 lignes), `loom_screen.gd` (1079) | mesuré | P2 |
| A5 | Une seule scène (`main.tscn`), tout le reste est construit par code : cohérent, mais rien n'est réglable dans l'éditeur | lu | P2 |
| A6 | Les images 3D sont produites par `tools/render_icons_3d.gd` (48 images) ; chaque image a un dessin vectoriel de secours | lu | bon point |

Le couplage à `Game` ne gêne pas aujourd'hui. Il ne justifie pas une réécriture.

## 3. Bugs, dette et code mort

| # | Constat | Preuve | Priorité |
|---|---|---|---|
| B1 | 65 fichiers modifiés non commités ; les AAB 1.0.2 à 1.0.4 ne correspondent à aucun commit | mesuré (`git status`) | **P0** |
| B2 | Aucune prise en compte de la zone sûre (encoche, caméra percée, barre de gestes) : le code ne lit jamais `get_display_safe_area` ; le HUD commence à y = 28 | mesuré (`grep`) | **P0** à vérifier sur téléphone |
| B3 | Les 8 captures du store 1.0.4 n'ont pas été relues une par une | fait connu | P1 |
| B4 | Parasol, palmier, bateau, pont, canard, banc, tronc, champignons en 3D : jamais vus à leur place sur la carte | fait connu | P1 |
| B5 | La fumée des cheminées ne tombe plus exactement sur la cheminée 3D | vu sur capture | P2 |
| B6 | Interstitiel de Word Rush jamais essayé avec une vraie pub | fait connu | P1 |
| B7 | Le GDD (section 8) donne encore les anciens chiffres de rythme des pubs | lu | P2 |
| B8 | Dessins vectoriels de secours conservés partout : utiles si une image manque, mais c'est du code que plus personne ne voit tourner | lu | P2 |
| B9 | Aucun `TODO` / `FIXME` dans `src/` | mesuré | bon point |

## 4. Performance mobile

| # | Constat | Preuve | Priorité |
|---|---|---|---|
| P1 | Aucune mesure sur téléphone (FPS, mémoire, chauffe, démarrage) depuis les 48 images | fait connu | **P0** |
| P2 | Carte sur PC : dessin moyen 0,5 à 0,75 ms, pire cas 1,2 ms | mesuré (`tests/bench_map.gd`) | bon point, PC seulement |
| P3 | Le fond animé est redessiné en entier à chaque image sur tous les écrans (`main._process`), même quand le joueur réfléchit : dégradé, 4 pelotes, 9 halos, 5 fils, 7 tuiles | lu | P1 (batterie) |
| P4 | Des `StyleBoxFlat.new()` sont créés à chaque dessin : 9 endroits dans `loom_screen.gd`, 5 dans `look.gd`, 3 dans `home_screen.gd`, 3 dans `map_screen.gd` | mesuré (`grep`) | P1 |
| P5 | Beaucoup de tableaux de points recréés par image (`PackedVector2Array` : 32 endroits dans `map_world.gd`, 28 dans `look.gd`) | mesuré (`grep`) | P2 |
| P6 | Génération et résolution d'un niveau sur le fil principal (jusqu'à 152 ms sur PC selon `BACKLOG.md`) ; aucun `Thread` dans `src/` | mesuré (`grep`), chiffre repris | P1 |
| P7 | Images 3D : 1 Mo sur disque au total, mipmaps activés. Poids faible ; la mémoire vidéo réelle n'est pas mesurée | mesuré (`du`) | P2 |
| P8 | Pas de plafond d'images par seconde ni de mode économie quand l'écran est immobile | mesuré (`grep`) | P2 |

## 5. Rendu : où en est le « 2.5D »

| # | Constat | Priorité |
|---|---|---|
| R1 | **Angles de vue mélangés** sur la carte : maisons de trois quarts, pont et fleurs vus de dessus, arbres de face, sol à plat | P1 |
| R2 | **Ombres incohérentes** : ellipses grises dessinées sous certains objets, rien sous d'autres ; la lumière des images vient d'en haut à gauche mais les ombres tombent à droite sans règle | P1 |
| R3 | **Plateau de jeu à plat** : les tuiles ont un coussin 3D, mais le cadre est un rectangle crème uni, sans creux ni ombre intérieure | P1 |
| R4 | **Pas de profondeur en mouvement** : aucun effet de parallaxe entre le fond, le plateau et les éléments flottants ; sur la carte, nuages et sol défilent à la même vitesse | P1 |
| R5 | **Purl** : corps ombré mais visage dessiné à plat ; c'est le personnage, il mérite mieux | P1 |
| R6 | Modèles 3D très géométriques (cubes, cônes, sphères), sans biseaux ni détails | P2 |
| R7 | Écran de la grande roue, roseaux, étoiles de mer, champs, rivière, mer : encore en dessin | P2 |
| R8 | Tri en profondeur de la carte : les objets sont dessinés dans l'ordre de leur création, pas du haut vers le bas ; un objet du fond peut passer devant | P2, à confirmer en jeu |

## 6. Game design

Repris de `docs/BACKLOG.md` (diagnostic mesuré le 27 novembre). **Je n'ai pas re-mesuré ces chiffres
aujourd'hui** ; des variantes ont été ajoutées depuis (colonne clouée, lettres voilées, colonnes miroir), donc
une partie est peut-être déjà traitée.

| # | Constat | Priorité |
|---|---|---|
| G1 | Difficulté plafonnée : le par ne dépasse pas « colonnes - 1 » ; les niveaux tardifs ressemblent aux premiers | **P0** avant sortie (le générateur ne peut plus changer après) |
| G2 | Vocabulaire étroit (667 mots de 5 lettres), répétition dès le niveau 10 | P1 |
| G3 | Accueil chargé : 6 offres rondes et 6 boutons sur un écran (tâche H-01) | P1 |
| G4 | Pas de sauvegarde en ligne : changer de téléphone fait tout perdre | P1 |
| G5 | Rythme des pubs augmenté aujourd'hui (interstitiel dès le niveau 3, toutes les 2 victoires, 45 s d'écart) sans mesure de l'effet sur la rétention | P1 |
| G6 | Boucle quotidienne présente : puzzle du jour, série, missions, roue, coffres, tapisserie | bon point |

## 7. Ce qui est solide

- Tests : 10 733 vérifications réussies, 0 échec ; ouverture de tous les écrans ; essai des gestes (mesuré aujourd'hui).
- Sauvegarde versionnée (`SAVE_VERSION`) avec écriture via fichier temporaire puis remplacement.
- Pubs derrière `AdProvider`, rythme dans `AdPacing` (classe testée), récompense seulement après confirmation.
- Kit Play validé (`overall=PASS`), AAB 1.0.4 signé (`jar verified`).

## 8. Questions ouvertes pour toi

1. Firebase : le jeu utilise le projet `purlword` ; tu as aussi créé `purlword-53d79`. Lequel est le bon pour la sortie ?
2. Les chiffres de difficulté du backlog : veux-tu que je les re-mesure avant de toucher au générateur ?
3. Purl en 3D : acceptes-tu de perdre une partie des apparences de la boutique si elles ne se transposent pas ?

## 9. Mise à jour après exécution du plan (14 décembre 2026, soir)

Mesuré avec `tools/level_report.gd` sur 1000 niveaux : le diagnostic du backlog du 27 novembre est dépassé.

| Point de l'audit | Mesure d'aujourd'hui | Statut |
|---|---|---|
| G1 difficulté plafonnée | Niveaux 401 à 1000 : par 3 pour 78 %, par 4 pour 7 %, par 2 pour 15 % ; vagues de 10 niveaux (par moyen 2,0 à 3,5) ; 4 variantes (clou, lien, voile, miroir) et leurs combinaisons | traité avant cet audit ; le par 4 reste rare |
| G2 vocabulaire étroit | 1450 mots de 5 lettres, 1571 mots différents sur 1000 niveaux, un mot ne revient pas avant 212 niveaux | traité |
| P6 calcul sur le fil principal | Construction d'un niveau : 0,6 ms en moyenne, 13,7 ms au pire (PC) | plus un risque ; pas de fil séparé nécessaire |
| B1 rien de commité | 5 commits faits (état 1.0.4, zone sûre, plateau, carte, roue et Purl) | traité |
| B2 zone sûre | `main.safe_insets()` et `_fit()` ; vérifié avec une encoche simulée, pas encore sur téléphone | traité côté code |
| R2, R3, R4, R5, R7 (roue), R8 | Ombre unique, plateau creusé avec montants, parallaxe, corps de Purl en 3D, grande roue en 3D, tri du fond vers l'avant | traités |
| P3 fond redessiné à chaque image | Une image sur deux, sauf pendant un glissement | réduit de moitié |
| P1 mesures sur téléphone | Téléphone branché mais débogage USB non autorisé | **toujours ouvert** |
| G3 accueil chargé | Maquette à te montrer avant de changer l'interface | **toujours ouvert** |
