# Notes de nuit — Purlword (27/11/2026)

## ☕ Pour démarrer avec ton café (2 minutes)

**Aucune question bloquante.** Rien d'irréversible n'a été fait, rien n'a été envoyé sur Play.

**Fini cette nuit** (branche `purlword/night-2026-11-27`, 7 commits, tous les tests verts) :
1. Tout Purlword mis en sécurité dans git (il n'était pas suivi du tout).
2. Captures Play Store refaites pour le nouvel accueil-carte et la boutique (validation PASS).
3. **Coffres d'étoiles** : un coffre tous les 50 étoiles (pièces + indice).
4. **Missions du jour** : 3 missions par jour + coffre bonus, sur une page dédiée.
5. **Roue de la chance** : 1 tour gratuit par jour + 2 tours avec vidéo.
6. **Nouvel AAB prêt** : `play-store/purlword/store-assets/purlword-1.0.0-versionCode12.aab`
   (vrais IDs AdMob, signé, vérifié). Le 11 est rangé dans `superseded/`.

**Cassé** : rien de connu. Tests : 5732 OK + parcours complet de tous les écrans OK.

**Par où commencer** (dans cet ordre) :
1. Ouvre le jeu sur l'émulateur ou ton téléphone et regarde l'accueil : 4 ronds à gauche
   (pièces gratuites, coffre cadeau, coffre d'étoiles, missions) + la roue à droite. Dis-moi si
   c'est trop chargé (je peux les regrouper dans un seul bouton « Offres »).
2. Si ça te va : envoie `purlword-1.0.0-versionCode12.aab` sur Play (pas le 11).
3. Côté AdMob : app-ads.txt + message de consentement RGPD (voir en bas).

---

Branche : `purlword/night-2026-11-27` (créée depuis `store/knotlight-play-kit`).
Seuls `games/letter-loom/` et `play-store/purlword/` sont commités cette nuit. Les autres
changements en cours dans le dépôt (Tidy Tubes 1.3.9…) ne sont pas touchés.

## Question pour toi
_(aucune)_

## Plan de la nuit
1. Mettre le travail Purlword en sécurité dans git — FAIT (`356f0a0`).
2. Refaire les captures Play Store et valider le kit — FAIT (`72c49da`).
3. Idées « de moi » (tu avais dit « continue des idées de toi ») :
   a. coffres d'étoiles — FAIT (`637b48f`) ; b. missions du jour — FAIT (`d858709`) ;
   c. roue de la chance — FAIT (`ce8e7be`).
4. AAB versionCode 12 + capture 05 à jour + README — FAIT (`6da8dcc`).

## Journal des décisions
- **Branche dédiée** plutôt que de commiter sur `store/knotlight-play-kit` : cette branche
  porte d'autres travaux non commités ; on garde Purlword isolé et facile à fusionner.
- **Pas d'upload, pas de publication** : règle n°5 du projet. Les AAB restent locaux.
- **Étape 2 — captures Play refaites** (validation `overall=PASS`) :
  01 = un niveau avec une colonne qui glisse (avant : l'ancien accueil avec logo, qui n'existe
  plus) ; 05 = la carte vivante, légende changée en « Travel a living map, from dawn to night »
  (l'ancienne parlait d'une « sewing map ») ; 08 = la boutique avec le Purl Arc-en-ciel porté,
  Gold/Galaxy verrouillés. Textes alternatifs 01/05/08 réécrits dans `listing.json`, Word + CSV
  régénérés.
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
- **Étape 4 — AAB versionCode 12** (et pas un nouveau 11) : je ne sais pas si tu as déjà envoyé
  le 11 hier soir ; Play refuse un versionCode réutilisé, donc 12 est sûr dans tous les cas.
  Vérifié : ID d'app AdMob de production dans le manifeste, aucun ID de démo, `admob_ids.cfg`
  dans le pack, `jar verified`. versionName reste 1.0.0 (première sortie). Capture 05 refaite
  (on y voit les 5 offres), texte alternatif mis à jour.

## Pas fait (et pourquoi)
- **Événement de la semaine / collection / trophées** (idées 4-6) : gardés pour plus tard, pour
  ne pas surcharger l'accueil avant d'avoir ton avis sur les 5 ronds actuels.
- **Test sur vrai téléphone** : impossible la nuit (ton téléphone était « non autorisé » en USB).

## Toujours à faire de ton côté
- **app-ads.txt** sur ton site : `google.com, pub-7073496581095135, DIRECT, f08c47fec0942fa0`.
- **AdMob → Confidentialité et messages** : créer le message RGPD pour Purlword.
- Envoyer l'AAB **versionCode 12** sur Play quand tu es prêt (je ne publie jamais moi-même).
- Fusionner la branche `purlword/night-2026-11-27` quand ça te va.
