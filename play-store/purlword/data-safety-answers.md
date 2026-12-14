# Sécurité des données (Play Console) - réponses pour Purlword 1.0.0 (versionCode 14 et suivants)

Formulaire : Play Console → Règles et programmes → Contenu de l'application → **Sécurité des données**.
Base technique (vérifiée dans le code le 2026-11-25) : AdMob **GMA Next-Gen SDK 1.6.0 + UMP 4.0.0** via le
plugin Android `PurlwordAds` (vidéos récompensées, interstitiels, bannière, pub à l'ouverture).
**Firebase Analytics + Crashlytics** (ajoutés le 2026-12-02, versionCode 14, plugin `PurlwordFirebase`, projet `purlword` ;
désactivables par le joueur via Settings > Usage statistics). **Aucun achat intégré**, **pas de Play Games**, aucun serveur à nous, aucun compte.
La sauvegarde (`user://save.json`) ne quitte jamais l'appareil. Les rappels sont des notifications **locales**
programmées sur le téléphone (plugin `LoomReminders`) : aucune donnée envoyée.
Vérification de connexion (2026-11-25, option « récompenses en ligne ») : requête toutes les 30 s vers
https://connectivitycheck.gstatic.com/generate_204, sans aucune donnée du jeu : rien de plus à déclarer.
Permissions du manifeste : INTERNET, ACCESS_NETWORK_STATE, VIBRATE, POST_NOTIFICATIONS, RECEIVE_BOOT_COMPLETED,
plus celles ajoutées par le SDK AdMob (AD_ID notamment). À revérifier sur le manifeste fusionné de l'AAB.

À refaire à chaque ajout de SDK. Vérifier les réponses AdMob contre la page officielle
https://developers.google.com/admob/android/privacy/play-data-disclosure avant d'envoyer
(relue le 2026-12-02 : « advertising, analytics, and fraud prevention purposes »). Firebase :
https://firebase.google.com/docs/android/play-data-disclosure (relue le 2026-12-02 : Crashlytics collecte traces
de plantage, état de l'appli, métadonnées de l'appareil, UUID d'installation ; chiffré en transit ; Analytics renvoie
à https://support.google.com/analytics/answer/11582702, non relue : réponses Analytics reprises de Knotlight).

## Vue d'ensemble

| Question | Réponse |
|---|---|
| Votre appli collecte-t-elle ou partage-t-elle des données utilisateur ? | **Oui** (SDK AdMob, Firebase Analytics et Crashlytics) |
| Toutes les données sont-elles chiffrées en transit ? | **Oui** (HTTPS, SDK Google) |
| Méthodes de création de compte | **Aucune** |
| Moyen de demander la suppression des données ? | **Oui** : les données locales disparaissent à la désinstallation ; les données traitées par Google via le compte Google et le lien de la politique de confidentialité. URL : https://innocraftcode.github.io/purlword/privacy-policy/ |
| Conformité aux Règles relatives aux familles | **Non** (public cible 13+) |
| Examen indépendant de la sécurité (MASA) | **Non** |

## Types de données (SDK AdMob + Firebase)

| Catégorie | Donnée | Collectée | Partagée | Éphémère | Obligatoire | Finalités |
|---|---|---|---|---|---|---|
| Localisation | Position approximative (déduite de l'IP) | Oui | Oui | Non | Obligatoire | Publicité ou marketing, Analyse, Prévention des fraudes, sécurité et conformité |
| Infos et performances | Diagnostics (AdMob, Firebase) | Oui | Oui | Non | Obligatoire | Analyse, Publicité ou marketing, Prévention des fraudes, sécurité et conformité |
| Infos et performances | Journaux de plantage (Crashlytics) | Oui | Oui | Non | Facultatif (réglage « Usage statistics ») | Analyse |
| Activité dans l'appli | Interactions dans l'appli (annonces via AdMob ; niveaux joués, indices, écrans, vidéos regardées via Firebase Analytics) | Oui | Oui | Non | Obligatoire | Publicité ou marketing, Analyse, Prévention des fraudes, sécurité et conformité |
| Identifiants | Identifiant publicitaire, app set ID, identifiant d'installation Firebase / Crashlytics | Oui | Oui | Non | Obligatoire | Publicité ou marketing, Analyse, Prévention des fraudes, sécurité et conformité |

Aucune autre catégorie : pas de nom, e-mail, contacts, photos, fichiers, audio, santé, historique web,
pas d'ID utilisateur, pas de contenu généré, pas d'achat. Aucune clé ni journal Crashlytics personnalisé ne contient
de donnée du joueur (seuls des numéros de niveau et des compteurs).

## Pourquoi « partagée = Oui » et « obligatoire »
Le SDK AdMob et Firebase transmettent ces données à Google (choix conservateur « partagée », comme Tidy
Tubes et Knotlight). Les journaux de plantage sont « facultatifs » car le joueur peut les couper dans les
réglages ; les interactions restent « obligatoires » car AdMob en collecte de toute façon. La diffusion d'annonces fait vivre l'appli gratuite ; la **personnalisation** dépend du
consentement UMP, modifiable via « Privacy options » dans les réglages du jeu (affiché quand UMP l'exige).

## Points de cohérence ailleurs dans la console
- **Annonces** : « Oui, mon application contient des annonces ».
- **Identifiant publicitaire** : « Oui », finalités Publicité ou marketing, Analyse, Prévention des fraudes, sécurité et conformité (page officielle AdMob relue le 2026-12-02 : « advertising, analytics, and fraud prevention purposes » ; AD_ID présent dans le manifeste fusionné du versionCode 13).
- **Public cible** : 13 ans et plus (voir app-content-answers.md).
- **Politique de confidentialité** : section Firebase ajoutée le 2026-12-02 (page en ligne sur GitHub Pages,
  dépôt InnoCraftCode/purlword) ; l'URL ne change pas.
- **AdMob** : créer l'appli et les 4 blocs (récompensé, interstitiel, bannière, ouverture d'appli) puis écrire
  `games/letter-loom/admob_ids.cfg` ; sans ce fichier l'AAB n'affiche aucune pub.
