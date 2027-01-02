# screens

Les pages de l'application, dessinées avec `ui`. Un composant est une fonction de valeurs qui envoie un `screens.Act` (`draw.blood`) ; il ne lit ni l'état, ni le disque, ni Android.

## Qui écrit où

- `list_page.blood`, `record_page.blood`, `settings_page.blood` : chaque responsable remplit son `ListMsg`/`ListModel` (ou `Record…`, `Settings…`) et ses fonctions `*_draw`, `*_update`, `*_overlays`, `*_back`, `*_takes_back`, `*_left`. Des fichiers `list_*.blood`, `record_*.blood`, `settings_*.blood` s'ajoutent sans toucher aux fichiers communs.
- Une demande au moteur : ajouter un cas à `screens.Msg` (`draw.blood`) puis `s.sent.push(...)`. `host/view.blood` transmet le message au moteur, qui le traite dans `flows_jobs.blood` (`ask_screen`).
- Navigation : `.Open { from: at.visit, page, name }` et `.Back`. Seul le sommet empile ou dépile.
- Le clavier : Tab, les flèches et le focus sont ceux de `ui`. Un contrôle qui réagit prend son style par `k.ringed`, qui dessine l’anneau de focus. `reveal_focus` (`screen.blood`) amène à l’écran le contrôle qui prend le focus, ou quand la fenêtre change au-dessus du clavier : `ui` ne le fait pas sur Android.
- Une rangée glissante : `swipe_row(mut v, k, key, nom, id, s.gesture.offset(id), toucher, appui_long, glissement) { mut v => recording_row(...) }`.

- Aucun état n’est rendu à Android : un brouillon ou une position peut être perdu s’il recrée l’activité ou ferme l’application. La rotation, le thème, la taille de police, la langue, l’écran partagé, le pliage et le clavier physique ne recréent pas l’activité (`configChanges`) et ne perdent rien ; `density` n’y est pas : `BloodView` ne relit la densité qu’à un changement de surface.
- La synthèse : `markdown_text` lit le Markdown avec `md` en CommonMark et réduit son HTML à un texte et des marques (`model.MarkedText`) ; `droid/document_view.blood` les pose en spans standard d’Android sur un `TextView` sélectionnable. Un cadre vide, `document_cover`, recouvre la fenêtre pendant ce temps : sans lui, Android ne compose pas le texte hors de la place qu’il avait au dernier layout. La page se dessine sous le `TextView`, masqué tant qu’un menu, un dialogue ou une feuille est ouvert (`DocumentFrame.covered`).

## Écrire un écran

Dessiner avec les composants (`header`, `top_bar`, `button`, `card`, `list_row`, `field`, `dialog`, `sheet`, `menu`…) ; les valeurs viennent de `s.model` et du modèle de la page, les couleurs de `k.stack.palette`, les styles de texte de `TITLE_MODAL`, `BODY`, etc. (`theme.blood`), les rayons et les hauteurs de `stack_ui`.

Le bouton, l’interrupteur, les segments, l’avis, la ligne de liste et ses textes, le trait, le titre de groupe et le paragraphe sont ceux du paquet `stack_ui`, en densité `.Touch`. `components.blood`, `controls.blood` et `rows.blood` y ajoutent ce qu’il n’a pas : l’appui long, l’anneau de focus de l’application et un seul nœud pour TalkBack. Les autres composants (champ, feuille, dialogue, menu, onglets, pastilles, lecteur, icônes) sont propres à l’application et prennent les mêmes jetons.

## Comportement

L’aspect est celui de Stack UI ; le comportement est celui de `ui` et `ui.android`.

- Une ligne de texte a la hauteur de sa police (`k.line_box`). Un texte trop long passe à la ligne ou finit par « … » ; un bouton, une pastille de filtre et un segment passent à la ligne.
- Les filtres de la liste et du journal se rangent sur une ou plusieurs lignes, sans glissement.
- Tout ce qui se touche fait 48 dp au moins ; l’aspect peut être plus petit que la zone.
- Le champ du prompt ne dépasse pas la place que laissent les barres, le titre et le clavier ; son texte défile à l’intérieur (`follow_caret`). Il prend le focus à l’ouverture de sa page : un toucher y place le curseur, un glissement le fait défiler. La barre d’une sélection prend au plus le quart de la hauteur, 35 % à partir de 600 dp de large où ses cinq boutons tiennent sur une ligne, puis défile : une ligne de la liste reste en vue en police doublée.
- Un champ prérempli ou rempli par l’app a le curseur à la fin de son texte, le prompt à son début. Les champs « Langue » et « Modèle » n’ont pas de correction automatique.
- Sur les côtés, la page entière (en-tête, filtres, listes, barres), les feuilles, les dialogues et les menus se tiennent hors des barres du système et de l’encoche ; seuls les fonds et les voiles vont jusqu’au bord.
- Un dialogue tient entre les barres du système et au-dessus du clavier ; plus haut, il défile d’un bloc, titre et boutons compris. Deux boutons qui ne tiennent pas côte à côte passent l’un sous l’autre, la confirmation en haut.
- La page se réduit au-dessus du clavier, sauf l’accueil et la fiche (`draw.blood`).
- Tirer la liste au-delà de 160 dp de doigt relit le boîtier (`pull.blood`). Glisser une tuile de 56 dp puis la lâcher déclenche l’action de ce côté ; la tuile revient en 300 ms (`gesture.blood`).
- Ce qui est désactivé s’efface d’un bloc, à l’opacité de `stack_ui`.
- Un message court est un snackbar sur la couleur principale. Seules la liste et la fiche en montrent un.
- La clé secrète : `ui.android` n’a qu’un éditeur natif et lui retire le masque avant de changer son texte. Avant que la clé qu’il tient change (autre champ, autre valeur, lettres plus grandes), une image ne lui donne donc aucun champ : `BloodView` le vide alors sous son masque, puis l’image suivante le rouvre (`secret.blood`). `droid.field_typed` retire la dernière lettre qu’Android laisse voir après chaque frappe.
- Un texte glissé depuis une autre application est refusé par toute la fenêtre (`Around`).
- Retour : `BloodView` ne l’entend que si elle a le focus, que le `TextView` de la synthèse prend dès qu’on le touche. `MainActivity.onBackPressed` rend donc à la page tout Retour que personne n’a pris ; la vue le refuse quand rien ne peut se fermer, et l’application quitte.
- Lecteur d’écran : un texte passe par `label`, `para` ou `as_text`, qui lui donnent sa langue : Android l’expose alors en `text`. Un contrôle nommé par son texte prend `named`, et ce texte est `decorative` : un seul nœud. Une icône garde une description. Un appui long est proposé comme action (`Act.Held`). Les volets ont un titre. `robo/talkback.blood` lit les nœuds obtenus.
- TalkBack lit les nœuds que `ui.android` projette lui-même : libellé, rôle (bouton, champ, interrupteur, bouton radio), coché, sélectionné, désactivé, actions et focus. Un onglet se dit comme un bouton sélectionné. Le `TextView` de la synthèse est lu après la page. `robo/talkback.blood` lit les principaux éléments.

## Tester hors appareil

`screen_tests.blood` montre comment :

```blood
let s = opened(screens.Model { dark: false })      // rendu
assert says(s, "Associe ton enregistreur")          // chercher un texte
click(mut s, "Rechercher le boîtier", 2_000_000_000u64)  // clic
assert s.asked[0u64] is .Search
```

Glissement : `input_tests.blood` envoie `EV_DOWN`, `EV_MOVE`, `EV_UP` (positions en seizièmes de point). Appui long : `EV_TICK` avec une heure 500 ms plus tard. Retour système : `EV_KEY` avec `a = 27`.

## Saisie, appui long, icônes

- `field` (fields.blood) passe par l'éditeur natif de `ui.android` ; une page déclare ses champs par `Fields.put` et lit `Fields.value`. Le champ est reconnu par son libellé, unique sur la page.
- L'appui long est aussi une action du lecteur d'écran (`ReaderAction` `.LongClick`).
- `icons.blood` porte les `pathData` des vecteurs de `res/drawable` ; `path.blood` les trace (contours) ou les remplit (triangles).
