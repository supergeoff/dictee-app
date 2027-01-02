# dictee-app : interdits propres au dépôt

Ce fichier ne garde que ce que la lecture du dépôt ne montre pas.

- Ne mets dans les données de test ni capture d'un vrai boîtier, ni identifiant réel.
- Ne change pas un comportement sans mettre à jour `docs/protocole-v05.md` ou `docs/specification.md`.
- N'appelle pas Android depuis `model`, `box`, `records`, `state`, `net`, `drive` ou `work` : c'est ce qui les rend testables sans téléphone. Ces appels passent par `droid`, `jni` et `host`.
- N'ajoute aucune source Java, Kotlin, C ou shell.
