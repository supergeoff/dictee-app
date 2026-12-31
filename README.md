# Dictée

Dictée is an Android app that downloads the recordings of a MECHEN V05 voice recorder over Bluetooth Low Energy, stores them in a folder on the phone and can upload them to a Google Drive folder. Transcription and summarization are planned for later versions. It is an independent project with no affiliation to MECHEN or to the publisher of the DOWAY app.

## Ce que fait l'application

Dictée récupère par Bluetooth les enregistrements d'un enregistreur MECHEN V05 et les range dans un dossier du téléphone. Elle peut aussi les envoyer dans un dossier Google Drive. Chaque enregistrement est un fichier MP3 que le boîtier envoie tel quel.

L'application réunit les enregistrements du boîtier, du téléphone et de Drive dans une même liste groupée par jour. Elle permet d'écouter un enregistrement et garde un journal des échanges avec le boîtier.

## État

La version actuelle est la 0.3.x. La récupération par Bluetooth, le stockage dans un dossier du téléphone, l'envoi vers Google Drive, l'écoute, le journal et la transcription en VTT en arrière-plan sont disponibles. La synthèse est prévue dans une prochaine version. [docs/specification.md](docs/specification.md) décrit la version livrée.

## Matériel

L'application est testée avec un MECHEN V05. Elle demande Android 12 (API 31) ou plus récent.

## Vie privée

L'application n'a pas de serveur à elle. Les fichiers restent sur le téléphone et dans le Google Drive de l'utilisateur. La transcription envoie l'audio au seul endpoint que l'utilisateur choisit dans Réglages. L'envoi vers Drive utilise le droit `drive.file`, qui limite l'application aux fichiers et aux dossiers qu'elle a créés ou que l'utilisateur a ouverts avec elle.

## Installer

Chaque version est publiée sur la [page des releases](../../releases) du dépôt, avec un APK signé nommé `dictee-<version>.apk`. L'installation demande Android 12 ou plus récent et se fait directement sur le téléphone :

1. Télécharger `dictee-<version>.apk` depuis la dernière release.
2. Ouvrir le fichier téléchargé. Android demande d'autoriser l'installation depuis l'application qui l'a ouvert, navigateur ou gestionnaire de fichiers.
3. Confirmer l'installation.

L'envoi vers Google Drive fonctionne sans configuration avec cet APK. Comme l'APK ne vient pas du Play Store, Android ou Play Protect peut afficher un avertissement ou proposer d'analyser l'application.

Les versions publiées sont signées avec la même clé, donc une nouvelle version s'installe par-dessus la précédente et conserve les réglages. Un APK compilé soi-même est signé par une autre clé : Android refuse alors de l'installer par-dessus l'APK publié, et l'application déjà installée doit d'abord être désinstallée. Les notes de chaque release donnent l'empreinte SHA-1 du certificat de signature, et la commande `apksigner verify --print-certs dictee-<version>.apk` affiche celle de l'APK téléchargé.

Désinstaller l'application efface ses données internes : le nom et l'adresse de l'enregistreur mémorisé, le choix du dossier du téléphone, le compte et le dossier Drive, le thème, le journal des sept derniers jours et les fichiers temporaires. Les enregistrements déjà copiés dans le dossier du téléphone ou envoyés dans Drive ne sont pas touchés, et l'application ne supprime rien sur l'enregistreur. Pour retirer l'accès accordé à Drive, il faut lancer l'action « Déconnecter » de la ligne Compte, dans les réglages, avant de désinstaller. Cet accès se retire aussi à tout moment depuis la liste des applications tierces du compte Google.

## Compiler

Le projet demande un JDK 17 et le SDK Android 35. Le fichier `mise.toml` déclare le JDK, que [mise](https://mise.jdx.dev) installe :

```sh
mise install
./gradlew assembleDebug
./gradlew testDebugUnitTest
```

Les commandes Gradle s'exécutent dans un shell où mise est activé, ou préfixées par `mise exec --`. Le SDK Android se trouve par la variable `ANDROID_HOME`, que `mise.toml` fixe à `~/Android/Sdk`, ou par un fichier `local.properties` qui contient `sdk.dir`. L'APK de la variante debug est produit dans `app/build/outputs/apk/debug/`.

## Google Drive pour qui compile

L'envoi vers Drive demande un identifiant OAuth que la personne qui compile l'application crée elle-même. Cet identifiant n'est pas nécessaire pour compiler ni pour exécuter les tests. Les étapes sont les suivantes :

1. Créer un projet Google Cloud.
2. Activer l'API Google Drive dans ce projet. Le bouton « Autre dossier… » demande aussi l'API Google Picker.
3. Configurer l'écran de consentement OAuth.
4. Créer un identifiant OAuth de type Android avec le nom de paquet `top.supergeoff.dictee` et l'empreinte SHA-1 de la clé qui signe l'APK.

Tant que l'écran de consentement est en état « Testing », le compte Google utilisé doit être ajouté comme utilisateur test, et les autorisations expirent au bout de sept jours. Publier l'écran de consentement « In production » supprime ces deux limites. Le droit `drive.file` n'est pas un droit sensible, donc Google n'exige aucune vérification pour cette publication. L'affichage d'un nom et d'un logo demande en revanche une vérification de la marque.

Pour l'APK debug, l'empreinte se lit avec `keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android`. Si la clé de signature change, l'empreinte doit être mise à jour dans Google Cloud.

## Publier une version

Une version se publie par un tag. Le workflow `release` de GitHub Actions lance alors `scripts/release.sh`, qui joue les tests, construit l'APK et contrôle sa signature, puis il publie la release. Un échec arrête la publication.

1. Augmenter `versionCode` et `versionName` dans `app/build.gradle.kts`, puis fusionner sur `main`. Android refuse une mise à jour dont le `versionCode` n'est pas supérieur à celui de la version installée.
2. Pousser le tag : `git tag v<version>`, puis `git push origin v<version>`. Un tag qui ne porte pas la version du code est refusé.

La signature vient des réglages du dépôt GitHub (Settings, Secrets and variables, Actions) :

| Réglage | Contenu |
| --- | --- |
| Secret `DICTEE_KEYSTORE_BASE64` | Le trousseau de signature (PKCS12 ou JKS), encodé en base64 |
| Secret `DICTEE_KEYSTORE_PASSWORD` | Mot de passe du trousseau |
| Secret `DICTEE_KEY_ALIAS` | Alias de la clé dans le trousseau |
| Secret `DICTEE_KEY_PASSWORD` | Mot de passe de la clé, seulement s'il diffère de celui du trousseau |
| Variable `DICTEE_EXPECTED_SHA1` | Empreinte SHA-1 attendue du certificat. Facultative, mais le script avertit quand elle manque |

Le même script se lance sur une machine, avec les variables que décrit `scripts/release.sh --help`, pour obtenir un APK signé dans `build/release/` sans rien publier. Sans ces variables, `./gradlew assembleRelease` produit un APK non signé.

La clé de signature doit rester la même d'une version à l'autre : Android refuse une mise à jour signée par une autre clé, et l'identifiant OAuth de Google Cloud est lié à l'empreinte SHA-1 de cette clé. Le trousseau doit aussi être sauvegardé hors de la machine de publication. Ni le trousseau ni ses mots de passe n'entrent dans le dépôt.

## Maquettes

Les écrans de l'application se trouvent dans [design/dictee-app.bleed](design/dictee-app.bleed), qui s'ouvre avec [Bleed](https://github.com/anomalyco/bleed). Le code fait foi, et un changement d'écran se reporte dans ce fichier.

## Protocole

Le protocole Bluetooth du boîtier est décrit dans [docs/protocole-v05.md](docs/protocole-v05.md). La spécification du produit se trouve dans [docs/specification.md](docs/specification.md).

## Avertissement

Dictée est un projet indépendant. Il n'a aucun lien avec MECHEN ni avec l'éditeur de l'application DOWAY. Ces marques sont citées pour décrire la compatibilité.

## Licence

Le code est publié sous licence Apache-2.0 (fichier [LICENSE](LICENSE)). Les polices Figtree et JetBrains Mono sont sous licence SIL Open Font License, et les icônes viennent de Material Symbols sous licence Apache-2.0. Les textes de ces licences se trouvent dans le dossier [licenses/](licenses/).
