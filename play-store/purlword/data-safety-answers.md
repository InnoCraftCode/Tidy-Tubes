# Sécurité des données (Play Console) - réponses pour Purlword 1.0.0

Formulaire : Play Console → Règles et programmes → Contenu de l'application → **Sécurité des données**.
Base technique (vérifiée dans le code le 2026-11-25) : AdMob **GMA Next-Gen SDK 1.6.0 + UMP 4.0.0** via le
plugin Android `PurlwordAds` (vidéos récompensées, interstitiels, bannière, pub à l'ouverture).
**Aucun achat intégré**, **pas de Firebase**, **pas de Play Games**, aucun serveur à nous, aucun compte.
La sauvegarde (`user://save.json`) ne quitte jamais l'appareil. Les rappels sont des notifications **locales**
programmées sur le téléphone (plugin `LoomReminders`) : aucune donnée envoyée.
Vérification de connexion (2026-11-25, option « récompenses en ligne ») : requête toutes les 30 s vers
https://connectivitycheck.gstatic.com/generate_204, sans aucune donnée du jeu : rien de plus à déclarer.
Permissions du manifeste : INTERNET, ACCESS_NETWORK_STATE, VIBRATE, POST_NOTIFICATIONS, RECEIVE_BOOT_COMPLETED,
plus celles ajoutées par le SDK AdMob (AD_ID notamment). À revérifier sur le manifeste fusionné de l'AAB.

À refaire à chaque ajout de SDK. Vérifier les réponses AdMob contre la page officielle
https://developers.google.com/admob/android/privacy/play-data-disclosure avant d'envoyer
(non revérifiée le 2026-11-25 : réponses reprises de Knotlight, qui utilise le même SDK).

## Vue d'ensemble

| Question | Réponse |
|---|---|
| Votre appli collecte-t-elle ou partage-t-elle des données utilisateur ? | **Oui** (SDK AdMob) |
| Toutes les données sont-elles chiffrées en transit ? | **Oui** (HTTPS, SDK Google) |
| Méthodes de création de compte | **Aucune** |
| Moyen de demander la suppression des données ? | **Oui** : les données locales disparaissent à la désinstallation ; les données traitées par Google via le compte Google et le lien de la politique de confidentialité. URL : https://innocraftcode.github.io/purlword/privacy-policy/ |
| Conformité aux Règles relatives aux familles | **Non** (public cible 13+) |
| Examen indépendant de la sécurité (MASA) | **Non** |

## Types de données (toutes via le SDK AdMob)

| Catégorie | Donnée | Collectée | Partagée | Éphémère | Obligatoire | Finalités |
|---|---|---|---|---|---|---|
| Localisation | Position approximative (déduite de l'IP) | Oui | Oui | Non | Obligatoire | Publicité ou marketing, Analyse |
| Infos et performances | Diagnostics | Oui | Oui | Non | Obligatoire | Analyse, Publicité ou marketing |
| Activité dans l'appli | Interactions avec les annonces | Oui | Oui | Non | Obligatoire | Publicité ou marketing, Analyse |
| Identifiants | Identifiant publicitaire, app set ID | Oui | Oui | Non | Obligatoire | Publicité ou marketing, Analyse |

Aucune autre catégorie : pas de nom, e-mail, contacts, photos, fichiers, audio, santé, historique web,
pas d'ID utilisateur, pas de contenu généré, pas de journaux de plantage (pas de Crashlytics), pas d'achat.

## Pourquoi « partagée = Oui » et « obligatoire »
Le SDK AdMob transmet ces données à Google, un tiers au sens du formulaire (choix conservateur, comme Tidy
Tubes et Knotlight). La diffusion d'annonces fait vivre l'appli gratuite ; la **personnalisation** dépend du
consentement UMP, modifiable via « Privacy options » dans les réglages du jeu (affiché quand UMP l'exige).

## Points de cohérence ailleurs dans la console
- **Annonces** : « Oui, mon application contient des annonces ».
- **Identifiant publicitaire** : « Oui », finalités Publicité et Analyse.
- **Public cible** : 13 ans et plus (voir app-content-answers.md).
- **Politique de confidentialité** : publier `privacy-policy/index.html` sur GitHub Pages **avant** de saisir l'URL.
- **AdMob** : créer l'appli et les 4 blocs (récompensé, interstitiel, bannière, ouverture d'appli) puis écrire
  `games/letter-loom/admob_ids.cfg` ; sans ce fichier l'AAB n'affiche aucune pub.
