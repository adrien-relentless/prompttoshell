#!/usr/bin/env bash
# PromptToShell - MODELE (copier ce dossier vers outils/<id>/ et renommer les fichiers)
# Script genere par IA (Claude Code). Code source : https://github.com/adrien-relentless/prompttoshell
#
#   curl -fsSL p2s.run/modele | bash
#   curl -fsSL p2s.run/modele | bash -s -- --rapide
set -euo pipefail

VERSION="__P2S_VERSION__"
MODE="rapide"
step() { printf '\033[36m[P2S]\033[0m %s\n' "$*"; }
die()  { printf '\033[31m[P2S] %s\033[0m\n' "$*" >&2; exit 1; }

while [ $# -gt 0 ]; do
  case "$1" in
    --rapide)  MODE="rapide"; shift ;;
    --complet) MODE="complet"; shift ;;
    --version) VERSION="$2"; shift 2 ;;
    *) die "Option inconnue : $1" ;;
  esac
done
case "$VERSION" in __P2S_*|"") VERSION="latest" ;; esac

# Droits root (supprimer si inutile). Avec "curl | bash", sudo lit le mot de passe sur le terminal.
if [ "$(id -u)" -ne 0 ] && [ "${P2S_NEEDS_ROOT:-0}" = 1 ]; then
  die "Relancez avec : curl -fsSL p2s.run/modele | sudo bash"
fi

step "Mode $MODE, version $VERSION."
