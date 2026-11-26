# Notes de nuit — Purlword (27/11/2026)

Branche : `purlword/night-2026-11-27` (créée depuis `store/knotlight-play-kit`).
Seuls `games/letter-loom/` et `play-store/purlword/` sont commités cette nuit. Les autres
changements en cours dans le dépôt (Tidy Tubes 1.3.9…) ne sont pas touchés.

## Question pour toi
_(aucune pour l'instant)_

## Plan de la nuit
1. Mettre le travail Purlword en sécurité dans git — FAIT (`356f0a0`).
2. Refaire les captures Play Store (accueil-carte, boutique…) et valider le kit.
3. Idées « de moi » (tu as dit « continue des idées de toi ») : coffres d'étoiles, missions
   du jour, roue de la chance. Une par une, tests après chacune, un commit par idée.
4. Résumé du matin.

## Journal des décisions
- **Branche dédiée** plutôt que de commiter sur `store/knotlight-play-kit` : cette branche
  porte d'autres travaux non commités ; on garde Purlword isolé et facile à fusionner.
- **Pas d'upload, pas de publication** : règle n°5 du projet. Les AAB restent locaux.
- **Étape 2 — captures Play refaites** (validation `overall=PASS`) :
  01 = un niveau avec une colonne qui glisse (avant : l'ancien accueil avec logo, qui n'existe
  plus) ; 05 = la carte vivante, légende changée en « Travel a living map, from dawn to night »
  (l'ancienne parlait d'une « sewing map ») ; 08 = la boutique avec le Purl Arc-en-ciel porté,
  Gold/Galaxy verrouillés. Textes alternatifs 01/05/08 réécrits dans `listing.json`, Word + CSV
  régénérés. L'AAB versionCode 11 n'a pas besoin d'être refait (seul le script de capture a changé).
- **Étape 3a — coffres d'étoiles** (`src/logic/star_chests.gd`, 7 tests) : un coffre tous les
  50 étoiles au total, 60 pièces puis +20 à chaque coffre (max 200) + 1 indice. Troisième rond
  à gauche de la carte, avec un anneau qui se remplit (« 44/50 ») et « Open! » quand il est prêt.
  Hors ligne il attend (« Connect »), comme les autres récompenses gratuites.
  *Pourquoi* : les portes d'étoiles poussent déjà à refaire les niveaux pour 3 étoiles ; le
  coffre récompense ce même effort sans pub obligatoire. Pas de vidéo dessus (déjà 6/jour).
- **Étape 3b — missions du jour** (`src/logic/missions.gd`, 14 tests ; page `missions_screen.gd`) :
  3 missions par jour, différentes et identiques pour tout le monde le même jour (graine = jour),
  parmi 7 (gagner 3/5 niveaux, 3 étoiles 2/4 fois, mot bonus, 2 victoires sans indice, puzzle du
  jour) ; 40 à 80 pièces chacune, puis un coffre bonus 100 pièces + 1 indice quand les 3 sont
  réclamées. La progression compte aussi hors ligne ; réclamer demande une connexion (« Connect »).
  4e rond à gauche de la carte (presse-papiers + anneau « 1/3 », « Claim! » quand prêt) ; la page
  glisse comme les autres et a la bannière tout en bas, loin des boutons.
  *Pourquoi pas de vidéo « doubler »* : 6 vidéos/jour suffisent déjà ; les missions doivent
  surtout faire revenir chaque jour.
- **Étape 3c — roue de la chance** (`src/logic/lucky_wheel.gd`, 9 tests ; page `wheel_screen.gd`) :
  8 cases pondérées (20/40/60/100/150/300 pièces, 1 ou 2 indices ; le 300 sort 1 fois sur 92),
  1 tour gratuit par jour (en ligne), puis 2 tours max avec une vidéo choisie. Le lot est payé
  dès le lancement (quitter pendant que ça tourne ne perd rien), la roue tourne ~3 s avec un
  petit tic à chaque case et des confettis. Rond « Free! » à droite de la carte ; la note
  « hors ligne » passe au centre (la droite est prise par la roue).
  *Pourquoi seulement 2 vidéos* : Tidy Tubes fait pareil, et AdMob n'aime pas les boucles de
  récompense sans fin.
