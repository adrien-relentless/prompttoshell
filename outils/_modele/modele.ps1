# PromptToShell - MODELE (copier ce dossier vers outils/<id>/ et renommer les fichiers <id>.ps1 / <id>.sh)
# Script genere par IA (Claude Code). Code source : https://github.com/adrien-relentless/prompttoshell
#
#   irm p2s.run/modele | iex
#   & ([scriptblock]::Create((irm p2s.run/modele))) -Mode Rapide
#
# Regles : pas d'accents dans les scripts (PowerShell 5.1 les deforme), jamais "exit"
# (ferme la console de l'utilisateur quand le script tourne via iex) : utiliser "return".
param(
    [string]$Version = '__P2S_VERSION__',
    [ValidateSet('Rapide', 'Complet')][string]$Mode = 'Rapide'
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$Id = 'modele'
if (-not $Version -or $Version -like '__P2S_*') { $Version = 'latest' }

function Write-Step([string]$Message) { Write-Host "[P2S] $Message" -ForegroundColor Cyan }

# --- Droits administrateur : relance elevee si besoin (supprimer ce bloc si inutile) ---
$principal = [Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Step "Droits administrateur requis : une fenetre de confirmation Windows (UAC) va s'ouvrir."
    $url = "https://p2s.run/$Id" + $(if ($Version -ne 'latest') { "@$Version" } else { '' })
    $cmd = "& ([scriptblock]::Create((irm '$url'))) -Mode $Mode"
    $shellExe = if ($PSVersionTable.PSEdition -eq 'Core') { 'pwsh' } else { 'powershell' }
    Start-Process $shellExe -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -NoExit -Command `"$cmd`""
    return
}

# --- Travail de l'outil ---
Write-Step "Mode $Mode, version $Version."
