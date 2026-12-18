# winget

Les outils sont publiés dans le dépôt officiel [microsoft/winget-pkgs](https://github.com/microsoft/winget-pkgs)
sous l'éditeur `PromptToShell` (ex. `winget install PromptToShell.ScreenDump`).

## Publier une version

1. Publier la release de l'outil (tag `vX.Y.Z` dans son dépôt : GitHub Actions compile l'archive `*-win-x64.zip` et son `.sha256`).
2. Générer et valider le manifeste :
   ```powershell
   .\winget\nouveau-manifeste.ps1 -Outil screendump -Version 0.1.0
   ```
3. Le tester localement (PowerShell administrateur) :
   ```powershell
   winget settings --enable LocalManifestFiles
   winget install --manifest .\winget\manifests\p\PromptToShell\ScreenDump\0.1.0
   ```
4. Le soumettre à Microsoft (ouvre une pull request sur winget-pkgs, relue sous quelques jours) :
   ```powershell
   winget install Microsoft.WingetCreate
   wingetcreate submit .\winget\manifests\p\PromptToShell\ScreenDump\0.1.0 --token (gh auth token)
   ```
5. Une fois la PR acceptée, passer `"publie": true` dans `outils/<id>/outil.json` : la commande winget apparaît sur le site.

Pour les versions suivantes, `wingetcreate update PromptToShell.ScreenDump --version X.Y.Z --urls <url-zip> --submit` suffit.

Microsoft refuse les paquets dont l'exécutable est signalé par Defender ou SmartScreen : les exécutables PyInstaller
non signés le sont parfois. En cas de refus, la piste est la signature de code (ex. Azure Trusted Signing, environ 10 $/mois).
