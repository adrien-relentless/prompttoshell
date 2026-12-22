# PromptToShell

Petits outils pour Windows et Linux **générés par IA** (Claude, d'Anthropic, via Claude Code), lancés en une ligne.

- Site : <https://prompttoshell.netlify.app> (catalogue, documentation, scripts)
- Lancement : `https://prompttoshell.netlify.app/<outil>`

```powershell
irm https://prompttoshell.netlify.app/screendump | iex                  # Windows (PowerShell)
```
```bash
curl -fsSL https://prompttoshell.netlify.app/screendump | bash          # Linux / macOS
```

## Généré par IA

Le code de ce dépôt, celui des outils et le site sont écrits par une IA à partir des demandes de l'auteur.
Ils sont publiés tels quels, sous licence MIT, sans garantie. Lisez un script avant de l'exécuter :
ouvrir `https://prompttoshell.netlify.app/<outil>` dans un navigateur mène à la page de l'outil, script compris.

## Outils

| Outil | Ce qu'il fait | Code source |
|---|---|---|
| ScreenDump | Capture d'écran qui nomme chaque fichier d'après l'application capturée | [adrien-relentless/screendump](https://github.com/adrien-relentless/screendump) |
| Scanless | Photos de documents en PDF propre (détection, recadrage, redressement, nettoyage) | [adrien-relentless/scanless](https://github.com/adrien-relentless/scanless) |
| ToolBox | Icône près de l'horloge : un menu qui installe et lance ces outils | [adrien-relentless/toolbox](https://github.com/adrien-relentless/toolbox) |
| ClearSweep | Nettoyage de Windows : fichiers temporaires, caches, traces de navigation, démarrage | [adrien-relentless/clearsweep](https://github.com/adrien-relentless/clearsweep) |
| iCable | L'iPhone par câble USB : envoyer des fichiers, rapatrier photos et vidéos, faire le ménage | [adrien-relentless/icable](https://github.com/adrien-relentless/icable) |

## Organisation

| Dossier | Contenu |
|---|---|
| `outils/<id>/` | `outil.json` (fiche), `<id>.ps1` (Windows), `<id>.sh` (Linux/macOS) |
| `outils/_modele/` | Point de départ d'un nouvel outil (relance en administrateur incluse) |
| `site/` | Générateur du site statique (Netlify : `node site/build.mjs`, publie `site/dist`) |
| `netlify/edge-functions/p2s.js` | Aiguillage : renvoie le `.ps1`, le `.sh` ou redirige vers le site selon le User-Agent (tous les domaines du site, dont `p2s.run` quand il sera acheté) |
| `winget/` | Génération et soumission des manifestes winget |
| `modeles-app/` | Workflow GitHub Actions à copier dans le dépôt d'une appli (compilation Windows + release) |

Chaque appli vit dans son propre dépôt (code source + releases compilées). Ce dépôt-ci ne contient que
les scripts de lancement, le site et l'aiguillage.

### Comment l'aiguillage choisit le script

| Client | User-Agent | Réponse |
|---|---|---|
| PowerShell (`irm`) | contient `PowerShell` | `outils/<id>/<id>.ps1` |
| curl, wget | `curl/…`, `Wget/…` | `outils/<id>/<id>.sh` |
| Navigateur | autre | redirection vers `/outils/<id>/` |

`https://prompttoshell.netlify.app/<id>@1.2.0` sert le script au tag `<id>-v1.2.0` de ce dépôt (ou celui du site à défaut) et impose
la version 1.2.0 de l'outil (le jeton `__P2S_VERSION__` du script est remplacé).

### Règles d'écriture des scripts

- PowerShell : pas d'accents (PowerShell 5.1 les déforme), jamais `exit` (ferme la console sous `iex`), `return` à la place.
- Options : `iex` n'en accepte pas. Utiliser `& ([scriptblock]::Create((irm https://prompttoshell.netlify.app/<id>))) -Option` ou `curl … | bash -s -- --option`.
- Droits admin : le script vérifie et se relance lui-même en administrateur (voir `outils/_modele`).
- Le workflow `Verifier` contrôle la syntaxe, l'ASCII, l'absence d'`exit`, ShellCheck et la génération du site.

## Ajouter un outil

1. Copier `outils/_modele` vers `outils/<id>`, renommer les scripts, remplir `outil.json`.
2. Dans le dépôt de l'appli : copier `modeles-app/…/release.yml`, pousser un tag `v0.1.0`.
3. Pousser ici : Netlify régénère le site, `https://prompttoshell.netlify.app/<id>` fonctionne aussitôt.
4. winget : voir [winget/README.md](winget/README.md).

## Licence

MIT
