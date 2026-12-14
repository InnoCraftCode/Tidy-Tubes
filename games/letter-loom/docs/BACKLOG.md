# Purlword (letter-loom) : backlog d'amélioration

Établi le 2026-11-29 sur la version 1.0.0 (versionCode 12), à partir du code, du GDD et d'une mesure des
niveaux 1 à 1000. Les chiffres marqués **[mesuré]** viennent de cette mesure ; les autres cibles sont des
objectifs à ajuster dès qu'on aura de vraies données joueurs.

## 1. Le diagnostic

Purlword a beaucoup de choses **autour** du puzzle (carte, roue, missions, coffres, boutique, tapisserie).
Le **puzzle lui-même** cesse presque d'évoluer au niveau 31. C'est le premier problème à régler.

| Constat | Valeur | Conséquence |
|---|---|---|
| Difficulté plafonnée | Niveaux 61 à 1000 : 72 % ont un par de 3, 25 % un par de 2, 3 % un par de 4, aucun plus **[mesuré]** | Le niveau 900 ressemble au niveau 61 |
| La difficulté ne monte pas | 31-60 : 100 % par 3. Après 60, un quart des niveaux redescend à par 2 **[mesuré]** | Les niveaux tardifs sont parfois plus courts |
| Plafond mathématique | Le par ne peut pas dépasser `colonnes - 1`, donc 4 en 5 x 5 (`puzzle_gen.gd`) | Mélanger plus ne suffit pas : il faut d'autres règles |
| Vocabulaire étroit | 667 mots de 5 lettres pour presque tout le jeu. Sur 1000 niveaux, 4928 places pour 808 mots différents **[mesuré]** | Chaque mot revient environ 6 fois |
| Répétition très tôt | Premier mot déjà vu au niveau 10. BASIL sort 22 fois, CEDAR 17 **[mesuré]** | Impression de déjà-vu |
| Thèmes en boucle | 6 thèmes, un niveau sur 10 : le même revient tous les 60 niveaux | Le thème ne surprend plus |
| Une seule variante | Colonnes liées, dès le niveau 81, un niveau sur trois | Pas de nouveauté à attendre ensuite |
| Aucune mesure joueur | Ni analytics ni rapport de crash dans le projet | On ne sait pas où les joueurs partent |
| Sauvegarde locale | Aucune sauvegarde cloud dans le jeu | Changer de téléphone peut tout faire perdre |
| Partage minimal | « Copy my result » copie un texte, sans lien | Le canal gratuit principal est coupé |
| Calcul sur le fil de jeu | Jusqu'à 152 ms pour générer et résoudre un niveau, sur PC **[mesuré, solveur appelé une fois de plus que dans le jeu]** | Risque de saccade sur un téléphone d'entrée de gamme |

**Urgent : le générateur est « append-only ».** Dès que des joueurs ont le jeu, changer les formules change leurs
niveaux. Tout ce qui touche au générateur (Épopée B) coûte donc beaucoup moins cher **avant** la sortie.

## 2. Ce que veut dire « 10 000 fois mieux »

On ne peut pas mesurer « 10 000 fois ». On peut mesurer ceci, et une tâche qui n'aide aucune ligne n'est pas prioritaire.

| Question | Mesure | Aujourd'hui | Cible de départ |
|---|---|---|---|
| Le puzzle évolue-t-il ? | Mécaniques différentes sur les niveaux 1-200 | 2 (simple, liée) | 7 |
| Évite-t-il la répétition ? | Écart minimal entre deux apparitions d'un mot | aucun garanti | 60 niveaux |
| La difficulté respire-t-elle ? | Courbe voulue, vérifiée par test | non | pics et repos tous les 10 niveaux |
| Le joueur comprend-il ? | Niveau 3 fini parmi les installations | inconnu | 85 % |
| Le joueur revient-il ? | Rétention J1 / J7 / J30 | inconnue | 40 / 15 / 6 % |
| Le jeu est-il stable ? | Sessions sans crash | inconnu | 99,8 % |
| Est-il fluide ? | Images à moins de 16,7 ms sur un téléphone à 2 Go | non mesuré | 95 % |
| Le partage marche-t-il ? | Résultats partagés par puzzle du jour gagné | inconnu | 8 % |

## 3. Comment lire

- **P0** : avant la sortie publique. **P1** : mois 1. **P2** : mois 2-3. **P3** : seulement si les chiffres le justifient.
- **Effort** : S = moins d'une journée, M = 1 à 3 jours, L = une semaine ou plus.
- **👤** : demande une décision, un compte ou un accès du propriétaire.
- « Fini » = critère rempli + `run_tests.gd` vert + `smoke_screens.gd` vert.

**Déjà fait le 2026-11-29** (dans le code, pas encore dans un AAB) : B-12 Mode Éclair (« Word Rush »), G-04 Collections de
mots, I-02 Mélodie de rangées. En partie : G-02 (bulles de Purl), I-03 (la dernière rangée brille), I-05 (3 célébrations
et « Perfect! »), D-04 (Purl encourage après 25 s), B-01 (niveaux 1-120 et 30 puzzles du jour gelés par un test ; les
versions restent à faire).

**Fait le 2026-11-30** (personne ne joue encore : règles de niveaux v2). A-01 mesureur, B-02 anti-répétition (repos
minimal 212 niveaux ordinaires, thèmes compris 21 **[mesuré]**), B-03 vagues de difficulté, B-13 solveur rapide (0,4 ms en
moyenne, 7,6 ms au pire, sur PC **[mesuré]** : plus besoin d'un autre fil), E-04 difficulté de la semaine. B-04 remplacée par
4 règles : clouée, liée, voilée, miroir. En partie : B-01 (empreinte gelée), C-01 (1219 + 1450 mots, écrits à la main et
filtrés ; relecture humaine à faire), C-05 (12 thèmes sur 24). Restent avant la sortie : B-05, C-02, C-03.
Le diagnostic de la section 1 décrit l'ancienne version. Le par maximal reste 4 : B-07 et B-08 le lèveront.

## 4. Les 10 premières tâches, dans l'ordre

| # | Tâche | Pourquoi maintenant |
|---|---|---|
| 1 | **A-01** Mesureur de niveaux | Sans lui, on équilibre à l'aveugle |
| 2 | **B-01** Générateur versionné | Protège les joueurs de tous les changements suivants |
| 3 | **C-01** Liste de mots élargie et classée | Tous les niveaux en dépendent |
| 4 | **B-02** Anti-répétition | Le défaut le plus visible |
| 5 | **B-03** Score de difficulté et courbe | Donne un rythme au jeu |
| 6 | **B-04** Colonne gelée | Première vraie nouveauté |
| 7 | **B-05** Mot caché en diagonale | Relève le plafond de réflexion |
| 8 | **D-01** Les 3 premières minutes | Décide de la rétention J1 |
| 9 | **A-02** Analytics et crashs 👤 | À avoir dès le premier joueur |
| 10 | **H-01** Accueil moins chargé | 5 offres rondes et 6 boutons sur un seul écran |

---

## Épopée A : mesurer

| ID | P | Effort | Tâche | Fini quand |
|---|---|---|---|---|
| A-01 | P0 | S | Outil `tools/level_report.gd` : par, solutions, lignes déjà allumées, mots répétés, temps de calcul, pour N niveaux | Le rapport des niveaux 1-1000 sort en une commande |
| A-02 👤 | P0 | M | Firebase Analytics + Crashlytics, derrière une interface, coupés par réglage, consentement respecté. Reprendre la technique de Knotlight | Événements visibles dans la console ; Data safety et page de confidentialité mises à jour |
| A-03 | P0 | S | Événements : début, fin et abandon de niveau, coups, indices, retours, pub vue, offre refusée, partage | Liste documentée, testée avec un faux fournisseur |
| A-04 | P1 | S | Tableau de bord : entonnoir des niveaux 1-30, rétention, revenu par joueur | On voit le niveau où les joueurs partent |
| A-05 👤 | P1 | M | Valeurs réglables à distance (prix, rythme des pubs), défauts locaux | Le jeu marche à l'identique sans réseau |
| A-06 | P0 | S | Test avec 5 personnes qui ne connaissent pas le jeu, sans les aider | Notes rangées dans `docs/`, 3 problèmes principaux traités |

## Épopée B : le cœur du puzzle (la plus importante)

| ID | P | Effort | Tâche | Fini quand |
|---|---|---|---|---|
| B-01 | P0 | S | **Générateur versionné** : chaque niveau et chaque puzzle du jour connaît sa version de règles | Un test gèle 200 niveaux de la v1 ; la v2 ne les change pas |
| B-02 | P0 | M | **Anti-répétition** : pas de mot revu avant 60 niveaux, sans perdre « même numéro, même niveau » | Le rapport A-01 le prouve sur 1000 niveaux |
| B-03 | P0 | M | **Score de difficulté** : par, nombre de solutions, rareté des mots, fausses pistes (lignes allumées qu'il faut casser) | Courbe en vagues : 7 niveaux qui montent, 1 pic, 2 de repos, testée |
| B-04 | P0 | M | **Colonne gelée** : ne bouge pas tant qu'une ligne voisine n'est pas un mot | Solveur, tutoriel d'un niveau, tests |
| B-05 | P0 | M | **Mot caché** : un bonus se lit en diagonale quand tout est résolu. Ne bloque jamais la victoire | Indice visuel, récompense, word book, tests |
| B-06 | P1 | M | **Tuile joker** : une case prend la lettre que le joueur choisit | Solveur et indice la comprennent |
| B-07 | P1 | L | **Glissement de rangée** sur petites grilles : lève le plafond `colonnes - 1` | Solveur par recherche en largeur, calcul sous 50 ms sur PC |
| B-08 | P1 | M | **Mots de 6 et 7 lettres** en 4 rangées : le par peut atteindre 6 | Solveur plus rapide (B-13) d'abord |
| B-09 | P1 | S | **Niveau boss** tous les 10 : grille unique, décor spécial, récompense double | Reconnaissable sur la carte |
| B-10 | P1 | M | **Grille à définition** : on donne le sens d'un mot, il faut le former | Utilise WordNet, définitions relues à la main |
| B-11 | P2 | M | **Mode Zen** : sans coups ni étoiles, grilles sans fin | Accessible depuis l'accueil |
| B-12 | P2 | M | **Mode Éclair** : 90 secondes, mots de 4 lettres. Option, jamais obligatoire | Meilleur score sauvegardé |
| B-13 | P0 | M | **Solveur hors du fil de jeu** et niveau suivant préparé pendant l'écran de victoire | Aucune image au-dessus de 33 ms à l'ouverture d'un niveau, sur appareil |
| B-14 | P1 | S | **Trois étoiles plus justes** : au par = 3, par + 1 = 2. Aujourd'hui par + 2 donne encore 2 étoiles pour un par de 3 | Portes d'étoiles recalculées pour ne bloquer personne |
| B-15 | P1 | S | **Indice à 3 niveaux** : montrer la colonne, montrer le sens, la placer | Prix et coût en coups distincts |
| B-16 | P2 | L | **60 niveaux faits main** pour lancer chaque mécanique | Chacun joué et validé par une personne |

## Épopée C : les mots

| ID | P | Effort | Tâche | Fini quand |
|---|---|---|---|---|
| C-01 👤 | P0 | L | **Liste élargie** : viser 1200 mots de 4 lettres et 2000 de 5, classés par fréquence. Choisir une source à licence claire | Licence dans NOTICE.txt, relecture humaine faite |
| C-02 👤 | P0 | S | **Confirmer la licence ENABLE** (le GDD la note « à reconfirmer ») | Source et date écrites dans NOTICE.txt |
| C-03 | P0 | M | **Filtre sensible** renforcé sur les mots de départ, acceptés et sur les rangées affichées au mélange | Aucun mot bloqué visible sur 10 000 grilles |
| C-04 | P0 | S | **US et UK** : pas de mot de départ propre à un seul pays, les deux orthographes acceptées | Test automatique sur une liste de paires |
| C-05 | P1 | M | **24 thèmes** au lieu de 6, dont saisons et fêtes | Un thème ne revient pas avant 240 niveaux |
| C-06 | P1 | M | **Définitions courtes** (90 signes) et une phrase d'exemple pour les mots de départ | 100 % des mots de départ couverts |
| C-07 | P1 | S | **« Ce mot devrait compter »** : bouton de signalement | Événement envoyé, liste relue chaque mois |
| C-08 | P2 | M | **Prononciation** avec la voix du téléphone | Bouton coupé si aucune voix anglaise |
| C-09 | P3 | L | **Autres langues** (espagnol, allemand, français) : textes et dictionnaires | Seulement si l'anglais atteint ses cibles |

## Épopée D : débuter

| ID | P | Effort | Tâche | Fini quand |
|---|---|---|---|---|
| D-01 | P0 | M | **Les 3 premières minutes** : le jeu ouvre sur le niveau 1, pas sur la carte. Un geste, une rangée dorée, une victoire | 5 testeurs sur 5 gagnent sans aide |
| D-02 | P0 | S | **Dévoiler peu à peu** : missions au niveau 5, coffres au 8, roue au 12, boutique au 15 | Accueil vide d'offres avant le niveau 5 |
| D-03 | P0 | S | **Expliquer le par** au premier niveau gagné sans 3 étoiles | Une phrase, une seule fois |
| D-04 | P1 | S | **Aide au blocage** : après 45 s sans coup, Purl propose, sans pub | Coupable dans les réglages |
| D-05 | P1 | S | **Retour après 7 jours** : rappel des règles en un écran et petit cadeau | Testé avec une fausse date |
| D-06 | P1 | S | **Écran « Comment jouer »** dans les réglages, une carte par mécanique débloquée | Chaque mécanique de B y figure |

## Épopée E : le puzzle du jour et le partage

| ID | P | Effort | Tâche | Fini quand |
|---|---|---|---|---|
| E-01 | P0 | M | **Vrai bouton Partager** (feuille de partage Android) avec le lien Play | Marche vers WhatsApp, X et SMS |
| E-02 | P1 | M | **Image de résultat** : grille sans lettres, étoiles, série, Purl | Carré 1080, sans aucune lettre du puzzle |
| E-03 | P1 | M | **Défi à un ami** : un lien ouvre la même grille, les deux scores se comparent (étape C du GDD) 👤 domaine | Sans compte ni serveur |
| E-04 | P1 | S | **Difficulté hebdomadaire** : lundi facile, dimanche expert | Score B-03 vérifié par jour |
| E-05 | P1 | S | **Statistiques** : parties, séries, répartition des coups | Écran lisible en 5 secondes |
| E-06 | P1 | S | **Calendrier du mois** et trophée si le mois est complet | Trophée gardé dans la tapisserie |
| E-07 | P2 | S | **Widget Android** : série et puzzle du jour | Ouvre directement le puzzle |
| E-08 | P1 | S | **Gel de série gagné** : 1 tous les 7 jours, 2 au plus | La vidéo de sauvetage reste un choix |

## Épopée F : en ligne

| ID | P | Effort | Tâche | Fini quand |
|---|---|---|---|---|
| F-01 👤 | P1 | M | **Sauvegarde cloud** (Play Games) avec règle de fusion : on garde le meilleur de chaque côté | Changement de téléphone testé, aucune perte |
| F-02 👤 | P1 | M | **Succès et classements** du jour et de la semaine, plugin Knotlight réutilisé | Le jeu reste complet sans connexion |
| F-03 | P1 | S | Interface `OnlineService` avec version hors ligne, prévue au GDD | Tests sans réseau |
| F-04 👤 | P2 | L | **Ligue hebdomadaire** de 30 joueurs, récompenses cosmétiques | Anti-triche minimal côté serveur |
| F-05 👤 | P3 | L | **Duel en direct** (Firebase) | Seulement si J7 dépasse 15 % |

## Épopée G : revenir et s'attacher

| ID | P | Effort | Tâche | Fini quand |
|---|---|---|---|---|
| G-01 | P1 | M | **Une histoire** : Purl répare la grande tapisserie d'un village, un habitant par chapitre | 6 chapitres, 3 phrases chacun |
| G-02 | P1 | M | **Purl vivant** : réactions aux mots (mot rare, mot d'animal), attente, sommeil la nuit | 12 réactions, coupées par « Calm animations » |
| G-03 | P1 | L | **Décorer la maison de Purl** avec les étoiles | Donne un but visible aux étoiles |
| G-04 | P1 | M | **Word book en collection** : familles à compléter (oiseaux, métiers...) | Progression et récompense par famille |
| G-05 | P2 | M | **Événements du week-end** (thème, 10 niveaux, cadre exclusif) | Planifiés par date, jouables hors ligne |
| G-06 | P2 | M | **Saisons de 30 jours** gratuites, récompenses cosmétiques | Aucune pression ni perte si on manque un jour |
| G-07 | P1 | S | **Équilibrer l'économie** : simuler 60 jours de gains (niveaux, roue, missions, coffres) face aux prix | Un objet rare en 7 à 12 jours pour un joueur régulier |
| G-08 👤 | P1 | S | **Rappels** : tester le rythme actuel (1 min puis toutes les 3 h) contre un rappel par jour, en mesurant les coupures | Décision prise sur chiffres ; rien ne change sans accord |

## Épopée H : interface

| ID | P | Effort | Tâche | Fini quand |
|---|---|---|---|---|
| H-01 👤 | P0 | M | **Accueil moins chargé** : regrouper les 5 ronds dans un bouton « Cadeaux » avec une seule pastille | La carte et Play dominent l'écran |
| H-02 | P0 | S | **Titre de niveau lisible** : le blanc cerné de violet (« Level 74 ») passe mal sur fond crème | Contraste de 4,5:1 au moins |
| H-03 | P0 | S | **Écran de niveau équilibré** : le bas est vide, les outils flottent. Grille plus grande, outils dans la zone du pouce | Vérifié de 5 à 7 pouces |
| H-04 | P1 | M | **Boutique visuelle** : montrer Purl et les tuiles en grand, pas des pastilles de couleur | Aperçu animé avant achat |
| H-05 | P1 | M | **Grands écrans** : tablette, pliable, paysage (Android 16 ignore le verrouillage sur grand écran) | Captures vérifiées sur 4 tailles |
| H-06 | P1 | S | **Écran de victoire court** : jamais plus de 2 boutons visibles | Niveau suivant en 1 toucher, en moins d'une seconde |
| H-07 | P1 | M | **Mode sombre** pour jouer le soir | Contraste vérifié, aucune tuile illisible |
| H-08 | P2 | S | **Mode gaucher** et curseur de sensibilité du glissement | Réglages sauvegardés |

## Épopée I : sensation, son, musique

| ID | P | Effort | Tâche | Fini quand |
|---|---|---|---|---|
| I-01 | P0 | M | **Glissement parfait** : inertie, aimant, cran haptique à chaque lettre, deux doigts acceptés | Réponse en moins de 50 ms sur appareil |
| I-02 | P1 | S | **Mélodie de rangées** : chaque mot trouvé ajoute une note à un accord. Sons très doux (règle du propriétaire) | Fondamentales à 1 kHz au plus |
| I-03 | P1 | M | **Presque gagné** : quand il reste une rangée, la lumière et la musique se tendent doucement | Coupé par « Calm animations » |
| I-04 | P1 | M | **4 boucles de plus** : une par moment de la journée sur la carte | Boucles sans coupure, taille contrôlée (K-03) |
| I-05 | P1 | S | **Victoire variée** : 5 célébrations, plus forte au par exact | Passable d'un toucher |
| I-06 | P2 | S | **Sons par style de tuile** (bois, papier, verre) | Même niveau sonore |

## Épopée J : accessibilité

| ID | P | Effort | Tâche | Fini quand |
|---|---|---|---|---|
| J-01 | P0 | S | **Pas que la couleur** : une rangée gagnée a aussi une forme (liseré, coche) | Lisible en niveaux de gris |
| J-02 | P0 | S | **Cibles de 48 dp** sur tous les boutons | Test automatique sur chaque écran |
| J-03 | P1 | S | **Taille du texte** : 3 tailles, reprise du réglage Android au premier lancement | Aucun texte coupé |
| J-04 | P1 | M | **Jouer sans glisser** : flèches au-dessus et au-dessous des colonnes | Jeu complet à un doigt, par touchers |
| J-05 | P2 | L | **Lecteur d'écran** : étudier ce que Godot 4.7 permet sur Android, puis décider | Note d'étude, pas de promesse avant |

## Épopée K : technique et performance

| ID | P | Effort | Tâche | Fini quand |
|---|---|---|---|---|
| K-01 | P0 | M | **Essai sur un vrai téléphone à 2 Go** : fluidité, chaleur, batterie, mémoire, démarrage | Rapport chiffré dans `reports/` |
| K-02 | P0 | S | **Démarrage** : mesurer, puis viser 3 s. La barre de chargement peut durer 8 s | Mesuré à froid sur appareil |
| K-03 | P1 | S | **Réduire l'AAB** (60 Mo) : trouver ce qui pèse, musique WAV (4 Mo) en OGG, police réduite | Poids expliqué ligne par ligne |
| K-04 | P1 | M | **Découper** `map_world.gd` (1142 lignes), `loom_screen.gd` (911) et `game.gd` (655) | Aucun fichier au-dessus de 500, tests inchangés |
| K-05 | P0 | S | **Sauvegarde solide** : copie de secours, lecture d'un fichier abîmé, horloge reculée | Tests sur 10 fichiers corrompus |
| K-06 | P1 | S | **Tests visuels** : comparer 20 captures de référence | Écart signalé avant chaque AAB |
| K-07 | P1 | S | **Nettoyer le README** : le début (v0.5.0, « ads not wired ») contredit l'état 1.0.0 | Une seule vérité |

## Épopée L : publicité

| ID | P | Effort | Tâche | Fini quand |
|---|---|---|---|---|
| L-01 👤 | P0 | S | **Retirer l'interstitiel à la fermeture d'une offre** (`_offer_closed`) : punir un refus surprend le joueur et présente un risque de politique AdMob | Décision du propriétaire écrite dans le GDD |
| L-02 👤 | P0 | S | **app-ads.txt et message de consentement UMP** | Vérifiés dans la console AdMob |
| L-03 | P0 | S | **Aligner GDD et code** : le GDD dit niveau 11 et 90 s, `ad_pacing.gd` dit niveau 5 et 60 s | Un seul chiffre partout |
| L-04 | P1 | S | **Test A/B du rythme** des interstitiels contre la rétention (A-05) | Choix sur revenu ET retour à J7 |
| L-05 | P1 | S | **Vidéos mieux placées** : proposer l'indice après un vrai blocage, pas en permanence | Taux d'acceptation mesuré |
| L-06 👤 | P2 | M | **Achat « sans pub »** : revoir la décision « aucun achat » | Seulement sur décision explicite |

## Épopée M : Play Store et lancement

| ID | P | Effort | Tâche | Fini quand |
|---|---|---|---|---|
| M-01 👤 | P0 | S | **Sauvegarder la clé d'upload** et son mot de passe hors du PC | Deux copies, restauration essayée |
| M-02 👤 | P0 | S | **Test fermé** si le compte l'exige (règle Play à vérifier dans la console) | Testeurs inscrits, retours notés |
| M-03 | P1 | M | **Captures refaites** après B et H, la première montre une rangée qui s'allume | Validation PASS |
| M-04 | P1 | M | **5 vidéos pub** avec la méthode Knotlight (mêmes formats) | 9:16, 1:1 et 16:9 |
| M-05 | P1 | S | **Deux icônes et deux textes courts** à comparer dans Play | Test lancé par le propriétaire |
| M-06 | P1 | S | **Demande d'avis** (In-App Review) après une belle victoire, jamais après un échec ou une pub | Au plus une fois par version |
| M-07 👤 | P2 | S | **Vérifier le nom Purlword** : marques US et UK | Résultat écrit, pas d'avis juridique inventé |

---

## 5. Plan de livraison

| Étape | Contenu | Porte de sortie |
|---|---|---|
| **1.1 « Le puzzle d'abord »** | A-01, B-01 à B-05, B-13, C-01 à C-04 | Le rapport montre la nouvelle courbe et aucun mot revu avant 60 niveaux |
| **1.2 « La première impression »** | D-01 à D-03, H-01 à H-03, I-01, J-01, J-02, K-01, K-02, K-05, A-06 | 5 testeurs gagnent le niveau 3 sans aide |
| **1.3 « Prêt à sortir »** | A-02, A-03, E-01, L-01 à L-03, M-01, M-02 | Test fermé : 99,8 % de sessions sans crash |
| **1.4 « Revenir »** | F-01 à F-03, E-02 à E-06, E-08, G-04, G-07 | J1 de 40 % |
| **1.5 « S'attacher »** | B-06 à B-10, G-01 à G-03, I-02 à I-05, H-04 à H-07 | J7 de 15 % |
| **2.0 « Grandir »** | B-16, F-04, G-05, G-06, C-09 selon les chiffres | Décidé avec les données |

## 6. À ne pas faire maintenant

- **Ajouter une autre roue, un autre coffre ou une autre monnaie** : le jeu en a déjà assez, le puzzle non.
- **Le duel en direct** avant d'avoir des joueurs qui reviennent.
- **Traduire** avant que l'anglais marche : chaque langue demande un dictionnaire, pas seulement des textes.
- **Ajouter des objets** à la boutique avant G-07.

## 7. Décisions du propriétaire

1. **Purlword a-t-il déjà de vrais joueurs sur Play ?** Non : on change le générateur librement. Oui : B-01 d'abord, et les nouvelles règles ne valent que pour les niveaux non atteints.
2. **D'accord pour L-01** (plus d'interstitiel quand on ferme une offre) ?
3. **D'accord pour H-01** (un seul bouton « Cadeaux ») ?
4. **Firebase et Play Games** : d'accord pour créer les projets (A-02, F-01) ?
5. **Source de mots** (C-01) : choix de la licence.

## 8. Règles à respecter dans chaque tâche

- Règles du jeu dans `src/logic/`, sans Node, avec tests.
- Identifiants sauvegardés jamais renommés ; fichiers de mots complétés à la fin seulement.
- Hors ligne : on joue toujours, les pièces attendent en ligne, jamais de blocage.
- Récompense donnée une fois, après confirmation du SDK. Sons très doux. Aucun envoi sur Play sans accord.
- L'univers et l'art restent propres à Purlword.
