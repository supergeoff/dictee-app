# app : le moteur

Un seul fil, le moteur (`engine.blood`), reçoit les `Event` et possède l'application. Il ne bloque jamais : ce qui attend part sur une tâche (`Job`), ce qui exige le fil de l'interface revient en `Chore`. Après chaque événement il recalcule `build_model` (au plus une fois par image) et ne publie que si le modèle change. `host` fournit les couches `.Live`.

Un tour du moteur passe par `World.turn` (`world.blood`) : il fournit les couches `.Live` qui dépendent de l'état (boîtier, Drive, Google, file de traitement), exécute ce que demande l'événement et rend les `Job` à lancer. Les écritures de l'état qui doivent suivre l'ordre des demandes passent par une seule tâche.

## Fichiers d'`app`

| Fichier | Contenu |
| --- | --- |
| `engine.blood` | boucle du moteur, tâches, traitement des `Event`, publication du modèle |
| `engine_events.blood` | réponses des autres activités, suite d'un changement, lecture audio |
| `engine_record.blood` | lecteur et documents de la fiche ouverte |
| `shared.blood` | ce que les fils partagent : `Event`, `Chore`, fenêtres, service |
| `activity.blood` | ce qu'Android dit à l'activité, au service et à la tâche périodique ; exécution des `Chore` |
| `world.blood` | tout ce qui existe une fois l'état lu, et un tour de l'application |
| `jobs.blood` | `Job` et `run_job` |
| `core.blood` | `Core`, les poignées partagées (`share`, `release`) |
| `core_jobs.blood` | `CoreJob` : démarrage, rafraîchissement, boîtier, récupération, suppression |
| `core_services.blood` | services attendus du boîtier, de Drive, d'Android et de la file |
| `core_live.blood` | couches `.Live` du boîtier et de Drive |
| `core_refresh.blood` | démarrage, premier plan, arrière-plan et rafraîchissement |
| `core_box.blood` | liste, recherche, association et réglages du boîtier |
| `core_recovery.blood` | récupération des enregistrements |
| `core_deletion.blood`, `core_deletion_levels.blood` | « Supprimer partout » et « Libérer l'espace », niveaux téléphone et boîtier |
| `core_drive.blood` | liste du dossier Drive et compte Google |
| `core_folder.blood` | dossier du téléphone et réponses du système |
| `core_presentation.blood` | badge d'une ligne et configuration de la synthèse |
| `flows.blood` | `Flows`, `FlowJob`, services de Google et de la recherche |
| `flows_jobs.blood` | demandes des écrans et aiguillage des `FlowJob` ; un réglage voyage tel quel, `.Settings { ask: screens.SettingsAsk }` |
| `flows_live.blood` | couches `.Live` d'Android, de Google et de la recherche |
| `flows_processing.blood` | transcription et synthèse demandées, relancées, annulées, renommées, et leur suivi |
| `flows_record.blood` | documents de l'enregistrement ouvert |
| `flows_send.blood` | envoi vers Drive et accord de Google |
| `flows_folders.blood` | dossiers Drive |
| `flows_settings.blood` | réglages des services, carnet des noms et journal |
| `life_engine.blood` | tâche périodique, notifications de résultat et service, côté moteur |
| `life_jobs.blood` | exécutions de la tâche périodique qu'Android attend |
| `life_rules.blood` | texte du service, numéro d'une tâche, essais (sans Android) |
| `life_schedule.blood` | couche `work.Schedule.Live` |
| `life_activity.blood` | ce que change la fin de la dernière activité |
| `live.blood` | `Live`, `Volatile`, `PhoneSnapshot`, `LiveCell` partagé |
| `build_model.blood` | `build_model` pure : état et volatil vers `screens.Model` |
| `layers.blood` | couches qui préviennent le moteur (`model.Bell`, `state.Alerts`) et proxys d'Android (`net.Paths`) |
| `startup.blood` | ouverture de l'état, premières lignes du journal |
| `now.blood` | horloge du téléphone |

Les fichiers `*_tests.blood` sont les tests. Les fichiers `verify*_tests.blood` ajoutent des propriétés tirées au hasard à graine fixe (`pkg/verify`, dépendance de test) : trames et réception d'un MP3 du boîtier, relecture de `state.json`, VTT et noms des locuteurs, lecture d'une réponse HTTP, file de transcription avec arrêts, annulations et échecs.

## Android

`host/exports.blood` déclare les fonctions natives des classes que `tools/classes.blood` génère : `App`, `Task`, `MainActivity`, `WorkService`, `ResumeJob`, `FileShare` et les objets qui reçoivent les rappels d'Android. `host/callbacks.blood` et `host/droid_exports.blood` ne font que déposer un événement ; `host/share.blood` répond aux appels de `FileShare` ; `host/view.blood` est la vue.

| Fichiers de `droid` | Contenu |
| --- | --- |
| `java.blood`, `values.blood`, `android.blood`, `system.blood` | appels Java, notification du service, informations du téléphone |
| `ble_rules.blood`, `ble_radio.blood`, `ble_link.blood`, `ble_connection.blood`, `ble_search.blood`, `ble_live.blood`, `ble_callbacks.blood` | liaison Bluetooth, sans Android sauf `ble_live` et `ble_callbacks` |
| `folder.blood`, `folder_access.blood`, `folder_write.blood` | dossier du téléphone |
| `keys.blood` | clés chiffrées par Android Keystore |
| `network.blood` | proxys, adresses des serveurs, réseau actif et numéro de l'utilisateur |
| `google.blood` | autorisation Google |
| `player.blood`, `playback.blood` | lecture audio |
| `document_view.blood` | `TextView` de la synthèse et ses spans |
| `frame.blood` | cadre de la vue : glissers refusés, place du `TextView` |
| `clipboard.blood`, `journal_share.blood`, `share.blood` | copie et partage du journal |
| `job.blood`, `service.blood`, `notif.blood` | `JobScheduler`, service de premier plan, notifications |
| `heard.blood` | ce que rapportent les rappels d'Android |

| Fichiers de `work` | Contenu |
| --- | --- |
| `coordinator*.blood` | file durable : demandes, transcription, synthèse, écriture des fichiers, annulation, renommage |
| `runner.blood` | exécutions bornées de la file : tâche périodique et suivi |
| `stt.blood`, `llm.blood`, `clients.blood`, `multipart.blood`, `http_common.blood` | clients des services |
| `settings*.blood` | réglages des services |
| `preparation.blood`, `selection.blood`, `prompt.blood`, `prompt_audio.blood`, `glossary.blood` | préparation d'une demande |
| `vtt.blood`, `speakers*.blood`, `speaker_rename.blood` | VTT et noms des locuteurs |
| `synthesis_state.blood`, `synthesis_storage.blood` | provenance et fichier privé d'une synthèse |
| `effects.blood`, `notice.blood` | services que la file demande à Android, texte des résultats |

## Service, notifications et tâche périodique

- Le service `WorkService` est au premier plan pendant une récupération, une suppression, un envoi ou un traitement. Son type est `dataSync`, avec `connectedDevice` quand la permission Bluetooth est accordée. Sa notification, sur le canal « Travaux en cours », porte le titre « DICTÉE » et une ligne par progression. Il tient un verrou d'éveil et rend `START_NOT_STICKY`. À l'expiration du délai d'Android, il s'arrête et le suivi prend fin.
- Les résultats des traitements sont notifiés sur le canal « Résultats des traitements », une notification par tâche.
- `ResumeJob` est une tâche de `JobScheduler` par enregistrement à traiter : période de 15 minutes, réseau requis, conservée au redémarrage du téléphone. Une exécution dure 9 minutes au plus. Son numéro est une empreinte de l'identifiant de la tâche et le nombre d'essais est gardé dans les préférences. Au démarrage, les tâches de WorkManager laissées par la version 0.13.1 sont annulées.

## Ajouter un Job

Un `Job` est un travail de fond ou une écriture mise en file.

1. Une variante de `Job` dans `jobs.blood`, avec ses arguments.
2. Répondre dans `Job.in_order` : `true` si l'écriture doit suivre l'ordre des demandes (une seule tâche les fait), `false` sinon (une tâche par travail, sans plafond).
3. Son bras dans `turned` (`world.blood`) ; les travaux existants sont des `CoreJob` (`core_jobs.blood`) ou des `FlowJob` (`flows.blood`), aiguillés par `run_core_job` et `run_flow_job`, avec les services nécessaires dans `needs`. Un service nouveau s'ajoute à `CoreMachine` ou `FlowMachine`, et sa couche `.Live` est fournie par `World.turn` ou par `run` (`engine.blood`).
4. Le lancer : `launch(mut e, .MonTravail { .. })`. Avant la fin du chargement, rien n'est lancé.

Un travail annulable garde un `std.tasks.CancelSource` dans `Volatile` et s'exécute dans un `scope` dont le jeton le suit.

## Ajouter un Event

1. Une variante dans `Event` (`shared.blood`), et son bras dans `handled` (`engine.blood`).
2. Depuis Android ou une tâche : `app.post(engine, .MonEvent { .. })`.
3. Depuis un écran : une variante de `screens.Msg` (`draw.blood`), traitée dans `asked`.

Une valeur `linear` ne voyage pas dans un `Event` : elle passe par son propre canal (voir `loaded`).

Un travail demandé depuis une tâche passe par `.Then { job }`, sans `Event` propre.

## Ajouter un Chore

1. Une variante de `Chore` (`shared.blood`).
2. Son bras dans `do_chores` (`activity.blood`) ; les signatures Java vont dans `droid`.
3. Le demander : `chore(e.handle, .MonChore)` depuis le moteur, `app.post(handle, .Chore { work: .MonChore })` depuis une tâche.

## Ajouter un champ à Live

1. Le champ dans `Live` (`live.blood`), avec sa valeur par défaut.
2. Le porter dans `screens.Model` (`build_model.blood`), et dans `Model` lui-même s'il manque.
3. L'écrire avec `core.live.update({ mut v => v.live.champ = .. })`, qui sonne. Pas d'appel Java, réseau ou disque dans la fermeture.

## Tester une action sans Android

Les essais des flux ouvrent d'un coup les doublures de toute la machine avec `FlBase` ou `FlApp` (`flows_kit_tests.blood`).

La règle est dans `run_job` (ou une fonction pure) : on fournit les couches `.Memory` et on lit ce qu'elles ont reçu.

```blood
provide { state.Disk.Memory, model.Bell.Memory } {
    let core = app.Core.new(open_repo(), app.LiveCell.new())
    run_job(core, .SetTheme { theme: .Dark })
    assert state.DiskFake.stored().theme == .Dark
    core.release()
}
```

Pour ce qui est affiché : `build_model(app.Sources { local, live }).model`. Le parcours complet se teste avec Robolectric (`robo/slice.blood`) : `blood run tools.main -- robolectric slice`.
