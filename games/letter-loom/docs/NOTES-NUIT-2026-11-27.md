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
