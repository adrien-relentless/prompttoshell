# PromptToShell - ToolBox (installation / lancement sous Windows)
# Script genere par IA (Claude Code). Code source : https://github.com/adrien-relentless/prompttoshell
#
#   irm https://prompttoshell.netlify.app/toolbox | iex
#   & ([scriptblock]::Create((irm https://prompttoshell.netlify.app/toolbox))) -Version 0.1.0 -NoLaunch
#
# Ce script : telecharge la version Windows depuis les releases GitHub de l'outil,
# verifie son empreinte SHA-256, l'installe dans %LOCALAPPDATA%\PromptToShell\ToolBox
# (sans droits administrateur), cree un raccourci dans le menu Demarrer et lance l'outil.
param(
    [string]$Version = '__P2S_VERSION__',
    [switch]$NoLaunch,
    [switch]$Uninstall
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

$App      = 'ToolBox'
$Repo     = 'adrien-relentless/toolbox'
$Dest     = Join-Path $env:LOCALAPPDATA "PromptToShell\$App"
$Shortcut = Join-Path ([Environment]::GetFolderPath('Programs')) "$App.lnk"
$Exe      = Join-Path $Dest "$App.exe"

function Write-Step([string]$Message) { Write-Host "[P2S] $Message" -ForegroundColor Cyan }

# Windows garde les fichiers verrouilles un instant apres la fermeture de l'outil : on reessaie 10 s.
function Remove-Installed {
    for ($i = 0; (Test-Path $Dest) -and $i -lt 20; $i++) {
        Remove-Item $Dest -Recurse -Force -ErrorAction SilentlyContinue
        if (Test-Path $Dest) { Start-Sleep -Milliseconds 500 }
    }
    if (Test-Path $Dest) { throw "Impossible de supprimer $Dest : des fichiers sont encore utilises. Fermez $App et relancez la commande." }
}
if (-not $Version -or $Version -like '__P2S_*') { $Version = 'latest' }

# Ferme uniquement la copie installee ici, pas un autre programme du meme nom.
Get-Process -Name $App -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $Exe } |
    Stop-Process -Force -ErrorAction SilentlyContinue

if ($Uninstall) {
    Remove-Installed
    Remove-Item $Shortcut -Force -ErrorAction SilentlyContinue
    # Demarrage automatique : retire seulement s'il pointe vers la copie installee ici.
    $run = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
    $entry = (Get-ItemProperty $run -ErrorAction SilentlyContinue).$App
    if ($entry -and $entry.IndexOf($Exe, [StringComparison]::OrdinalIgnoreCase) -ge 0) {
        Remove-ItemProperty $run -Name $App -ErrorAction SilentlyContinue
    }
    Write-Step "Liste d'outils et journal conserves dans $env:APPDATA\$App."
    Write-Step "$App desinstalle."
    return
}

$headers = @{ 'User-Agent' = 'PromptToShell'; 'Accept' = 'application/vnd.github+json' }
$api = if ($Version -eq 'latest') { "https://api.github.com/repos/$Repo/releases/latest" }
       else { "https://api.github.com/repos/$Repo/releases/tags/v$($Version.TrimStart('v'))" }

Write-Step "Recherche de $App ($Version)..."
$release = Invoke-RestMethod -Uri $api -Headers $headers
$asset = $release.assets | Where-Object { $_.name -like '*win-x64.zip' } | Select-Object -First 1
if (-not $asset) { throw "Aucune version Windows dans la release $($release.tag_name)." }
$sumAsset = $release.assets | Where-Object { $_.name -eq "$($asset.name).sha256" } | Select-Object -First 1

$tmp = Join-Path ([IO.Path]::GetTempPath()) ("p2s-" + [guid]::NewGuid())
New-Item -ItemType Directory -Path $tmp | Out-Null
try {
    $zip = Join-Path $tmp $asset.name
    Write-Step "Telechargement de $($asset.name) ($([math]::Round($asset.size / 1MB, 1)) Mo)..."
    Invoke-WebRequest -Uri $asset.browser_download_url -OutFile $zip -UseBasicParsing

    if ($sumAsset) {
        $expected = ((Invoke-RestMethod -Uri $sumAsset.browser_download_url -Headers $headers) -split '\s+')[0].Trim().ToLower()
        $actual = (Get-FileHash -Path $zip -Algorithm SHA256).Hash.ToLower()
        if ($expected -ne $actual) { throw "Empreinte SHA-256 incorrecte : fichier altere ou incomplet. Installation annulee." }
        Write-Step "Empreinte SHA-256 verifiee."
    } else {
        Write-Warning "Pas de fichier .sha256 dans la release : empreinte non verifiee."
    }

    Remove-Installed
    New-Item -ItemType Directory -Path $Dest -Force | Out-Null
    Expand-Archive -Path $zip -DestinationPath $Dest -Force
    # Si l'archive contient un seul dossier, on remonte son contenu.
    $inner = Get-ChildItem $Dest
    if ($inner.Count -eq 1 -and $inner[0].PSIsContainer) {
        Get-ChildItem $inner[0].FullName -Force | Move-Item -Destination $Dest
        Remove-Item $inner[0].FullName -Recurse -Force
    }
    if (-not (Test-Path $Exe)) { throw "$App.exe introuvable dans l'archive." }
} finally {
    Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
}

$shell = New-Object -ComObject WScript.Shell
$lnk = $shell.CreateShortcut($Shortcut)
$lnk.TargetPath = $Exe
$lnk.WorkingDirectory = $Dest
$lnk.Save()

Write-Step "$App $($release.tag_name) installe dans $Dest (raccourci ajoute au menu Demarrer)."
if (-not $NoLaunch) {
    Start-Process -FilePath $Exe -WorkingDirectory $Dest
    Write-Step "$App lance."
}
