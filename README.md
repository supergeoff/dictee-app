# Dictée

Dictée is an Android app that downloads the recordings of a MECHEN V05 voice recorder over Bluetooth Low Energy, stores them in a folder on the phone and can upload them to a Google Drive folder. It can also transcribe and summarize them with the services that the user chooses. It is an independent project with no affiliation to MECHEN or to the publisher of the DOWAY app.

## Ce que fait l'application

Dictée récupère par Bluetooth les enregistrements d'un enregistreur MECHEN V05 et les range dans un dossier du téléphone. Elle peut aussi les envoyer dans un dossier Google Drive. Chaque enregistrement est un fichier MP3 que le boîtier envoie tel quel.

L'application réunit les enregistrements du boîtier, du téléphone et de Drive dans une même liste groupée par jour. Elle permet d'écouter un enregistrement et garde un journal des échanges avec le boîtier.

## État

La version actuelle est la 0.15.0. La récupération par Bluetooth, le stockage dans un dossier du téléphone, l'envoi vers Google Drive, l'écoute, le journal, la transcription en VTT et la synthèse en MD sont disponibles. [docs/specification.md](docs/specification.md) décrit le produit.

## Matériel

L'application est testée avec un MECHEN V05. Elle demande Android 12 (API 31) ou plus récent, sur un téléphone arm64.

## Vie privée

L'application n'a pas de serveur à elle. Les fichiers restent sur le téléphone et dans le Google Drive de l'utilisateur. La transcription envoie l'audio au seul endpoint que l'utilisateur choisit dans Réglages, et la synthèse envoie la transcription à celui qu'il choisit pour elle. L'envoi vers Drive utilise le droit `drive.file`, qui limite l'application aux fichiers et aux dossiers qu'elle a créés ou que l'utilisateur a ouverts avec elle.

## Installer

Chaque version est publiée sur la [page des releases](../../releases) du dépôt, avec un APK signé nommé `dictee-<version>.apk`. L'installation demande Android 12 ou plus récent et se fait directement sur le téléphone :

1. Télécharger `dictee-<version>.apk` depuis la dernière release.
2. Ouvrir le fichier téléchargé. Android demande d'autoriser l'installation depuis l'application qui l'a ouvert, navigateur ou gestionnaire de fichiers.
3. Confirmer l'installation.

L'envoi vers Google Drive fonctionne sans configuration avec cet APK. Comme l'APK ne vient pas du Play Store, Android ou Play Protect peut afficher un avertissement ou proposer d'analyser l'application.

Les versions publiées sont signées avec la même clé, donc une nouvelle version s'installe par-dessus la précédente et conserve les réglages. Un APK compilé soi-même est signé par une autre clé : Android refuse alors de l'installer par-dessus l'APK publié, et l'application déjà installée doit d'abord être désinstallée. Les notes de chaque release donnent l'empreinte SHA-1 du certificat de signature, et la commande `apksigner verify --print-certs dictee-<version>.apk` affiche celle de l'APK téléchargé.

Désinstaller l'application efface ses données internes : le nom et l'adresse de l'enregistreur mémorisé, le choix du dossier du téléphone, le compte et le dossier Drive, le thème, le journal des huit dernières heures et les fichiers temporaires. Les enregistrements déjà copiés dans le dossier du téléphone ou envoyés dans Drive ne sont pas touchés, et l'application ne supprime rien sur l'enregistreur. Pour retirer l'accès accordé à Drive, il faut lancer l'action « Déconnecter » de la ligne Compte, dans les réglages, avant de désinstaller. Cet accès se retire aussi à tout moment depuis la liste des applications tierces du compte Google.

## Compiler

L'application est écrite en [Blood](https://github.com/anomalyco/blood). La construction demande :

- Blood 0.0.30, qui doit être la version par défaut : `blood toolchain default 0.0.30` ;
- un JDK 17, que [mise](https://mise.jdx.dev) installe d'après `mise.toml` ;
- le SDK Android 35 avec ses build-tools 35.0.0, désigné par `ANDROID_HOME` ;
- le NDK 27.2.12479018, désigné par `ANDROID_NDK_HOME` ;
- Clang 16 ou plus récent (18 sur une machine arm64), dont Blood se sert pour lier les programmes ;
- les commandes `git`, `curl`, `openssl`, `zip` et `unzip`.

```sh
mise install
blood check                                 # contrôle du code
blood lint                                  # style du code
blood test --skip-tag verify                # tests unitaires
blood run tools.main -- assemble            # APK non signé
blood run tools.main -- sign --dev          # signature avec la clé de développement
blood run tools.main -- robolectric         # tests au-dessus d'Android simulé
```

Les commandes s'exécutent dans un shell où mise est activé, ou préfixées par `mise exec --`. `mise.toml` fixe `ANDROID_HOME` à `~/Android/Sdk`. Les bibliothèques Google sont téléchargées à la première construction et contrôlées par leur empreinte ; `DICTEE_JARS` désigne leur dossier, `~/.cache/dictee-blood/jars` par défaut. L'APK est produit dans `build/`, pour les téléphones arm64. Sans les variables `DICTEE_*` (voir « Publier une version »), `sign` laisse l'APK non signé, et `sign --dev` utilise la clé de développement `~/.android/debug.keystore`, créée au besoin.

Le parcours d'émulateur, `blood run tools.main -- emulator <apk>`, attend un émulateur arm64, API 35, d'image `userdebug` (il prend les droits root), et efface l'application qui s'y trouve. `DICTEE_SERIAL` désigne l'appareil (`emulator-5842` par défaut), `DICTEE_CAPTURES` un dossier existant pour une image par étape, et `DICTEE_NUIT=yes` joue le thème sombre. `emulator servers` démarre seulement les faux serveurs. La mise à jour depuis la 0.13.1 s'essaie à la main : installer l'APK publié 0.13.1, le régler, installer par-dessus (`adb install -r`) un APK signé avec la même clé, puis vérifier que les réglages et les enregistrements sont restés.

## Tests

- Pendant le développement : `blood test <paquet>` sur ce qui change, puis `blood test --skip-tag verify` et `blood run tools.main -- robolectric`.
- Avant la production : le tag `v*` rejoue une seule fois les tests rapides et les tests Robolectric.
- Sur une pull request, seul le contrôle de sécurité `securite` tourne. Aucun test n'y est rejoué, ni ailleurs.

Les tests Robolectric couvrent, au-dessus d'un Android simulé, ce que seul Android peut casser : l'activité et sa recréation, le service, le Bluetooth, les notifications, les permissions, le Keystore, le retour, TalkBack, les réglages d'une version précédente et le son. `blood run tools.main -- robolectric` les lance, et `blood run tools.main -- robolectric <module>` ne joue que les fichiers de `robo/` dont le nom commence ainsi. Ils sont rejoués au tag `v*`, et un échec empêche la publication.

`--skip-tag verify` laisse de côté les tests qui explorent ou rejouent les modèles `pkg/verify`, que `blood test --tag verify` lance.

## Google Drive pour qui compile

L'envoi vers Drive demande un identifiant OAuth que la personne qui compile l'application crée elle-même. Cet identifiant n'est pas nécessaire pour compiler ni pour exécuter les tests. Les étapes sont les suivantes :

1. Créer un projet Google Cloud.
2. Activer l'API Google Drive dans ce projet. Le bouton « Autre dossier… » demande aussi l'API Google Picker.
3. Configurer l'écran de consentement OAuth.
4. Créer un identifiant OAuth de type Android avec le nom de paquet `top.supergeoff.dictee` et l'empreinte SHA-1 de la clé qui signe l'APK.

Tant que l'écran de consentement est en état « Testing », le compte Google utilisé doit être ajouté comme utilisateur test, et les autorisations expirent au bout de sept jours. Publier l'écran de consentement « In production » supprime ces deux limites. Le droit `drive.file` n'est pas un droit sensible, donc Google n'exige aucune vérification pour cette publication. L'affichage d'un nom et d'un logo demande en revanche une vérification de la marque.

Pour un APK signé avec la clé de développement, l'empreinte se lit avec `keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android`. Si la clé de signature change, l'empreinte doit être mise à jour dans Google Cloud.

## Publier une version

Une version se publie par un tag. Le workflow `release` de GitHub Actions contrôle alors le code (`blood check`, `blood lint`), joue les tests Robolectric, puis lance `blood run tools.main -- release`, qui joue les tests unitaires rapides, construit l'APK et contrôle sa signature, puis il publie la release. Un échec arrête la publication.

1. Augmenter `versionCode` et `versionName` dans `app/AndroidManifest.xml`, puis fusionner sur `main`. Android refuse une mise à jour dont le `versionCode` n'est pas supérieur à celui de la version installée.
2. Pousser le tag : `git tag v<version>`, puis `git push origin v<version>`. Un tag qui ne porte pas la version du code est refusé.

La signature vient des réglages du dépôt GitHub (Settings, Secrets and variables, Actions) :

| Réglage | Contenu |
| --- | --- |
| Secret `DICTEE_KEYSTORE_BASE64` | Le trousseau de signature (PKCS12 ou JKS), encodé en base64 |
| Secret `DICTEE_KEYSTORE_PASSWORD` | Mot de passe du trousseau |
| Secret `DICTEE_KEY_ALIAS` | Alias de la clé dans le trousseau |
| Secret `DICTEE_KEY_PASSWORD` | Mot de passe de la clé, seulement s'il diffère de celui du trousseau |
| Variable `DICTEE_EXPECTED_SHA1` | Empreinte SHA-1 attendue du certificat. Facultative, mais la commande avertit quand elle manque |

La même commande se lance sur une machine, avec les variables que décrit `blood run tools.main -- release --help`, pour obtenir un APK signé dans `build/release/` sans rien publier. Sans ces variables, `blood run tools.main -- assemble` produit un APK non signé.

La clé de signature doit rester la même d'une version à l'autre : Android refuse une mise à jour signée par une autre clé, et l'identifiant OAuth de Google Cloud est lié à l'empreinte SHA-1 de cette clé. Le trousseau doit aussi être sauvegardé hors de la machine de publication. Ni le trousseau ni ses mots de passe n'entrent dans le dépôt.

## Maquettes

Les écrans de l'application se trouvent dans [design/dictee-app.bleed](design/dictee-app.bleed), qui s'ouvre avec [Bleed](https://github.com/anomalyco/bleed). Le code fait foi, et un changement d'écran se reporte dans ce fichier.

## Protocole

Le protocole Bluetooth du boîtier est décrit dans [docs/protocole-v05.md](docs/protocole-v05.md). La spécification du produit se trouve dans [docs/specification.md](docs/specification.md).

## Avertissement

Dictée est un projet indépendant. Il n'a aucun lien avec MECHEN ni avec l'éditeur de l'application DOWAY. Ces marques sont citées pour décrire la compatibilité.

## Licence

Le code est publié sous licence Apache-2.0 (fichier [LICENSE](LICENSE)). Les polices Figtree et JetBrains Mono sont sous licence SIL Open Font License, et les icônes viennent de Material Symbols sous licence Apache-2.0. L'APK embarque des paquets de Blood sous [licence MIT](licenses/MIT-Blood.txt), avec leurs [emprunts à des tiers](licenses/Blood-tiers.md), et des [bibliothèques de Google, d'androidx et de Kotlin](licenses/Bibliotheques.md). Les textes de ces licences se trouvent dans le dossier [licenses/](licenses/).
