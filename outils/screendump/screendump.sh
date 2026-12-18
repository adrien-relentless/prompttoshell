#!/usr/bin/env bash
# PromptToShell - ScreenDump (installation / lancement sous Linux)
# Script genere par IA (Claude Code). Code source : https://github.com/adrien-relentless/prompttoshell
#
#   curl -fsSL p2s.run/screendump | bash
#   curl -fsSL p2s.run/screendump | bash -s -- --version 0.1.0 --no-launch
#
# Ce script : installe ScreenDump depuis son code source dans un environnement Python isole
# (~/.local/share/prompttoshell/screendump), ajoute la commande ~/.local/bin/screendump,
# une entree dans le menu des applications, puis lance l'outil. Aucun droit root requis.
set -euo pipefail

APP="screendump"
REPO="adrien-relentless/screendump"
VERSION="__P2S_VERSION__"
NO_LAUNCH=0
UNINSTALL=0
DEST="${XDG_DATA_HOME:-$HOME/.local/share}/prompttoshell/$APP"
BIN="$HOME/.local/bin/$APP"
DESKTOP="${XDG_DATA_HOME:-$HOME/.local/share}/applications/$APP.desktop"

step() { printf '\033[36m[P2S]\033[0m %s\n' "$*"; }
die()  { printf '\033[31m[P2S] %s\033[0m\n' "$*" >&2; exit 1; }

while [ $# -gt 0 ]; do
  case "$1" in
    --version)   [ $# -ge 2 ] || die "--version attend un numero"; VERSION="$2"; shift 2 ;;
    --no-launch) NO_LAUNCH=1; shift ;;
    --uninstall) UNINSTALL=1; shift ;;
    -h|--help)   echo "Options : --version X.Y.Z  --no-launch  --uninstall"; exit 0 ;;
    *)           die "Option inconnue : $1" ;;
  esac
done
case "$VERSION" in __P2S_*|"") VERSION="latest" ;; esac

pkill -f "$DEST/venv/bin/$APP" 2>/dev/null || true

if [ "$UNINSTALL" = 1 ]; then
  rm -rf "$DEST" "$BIN" "$DESKTOP"
  step "ScreenDump desinstalle."
  exit 0
fi

case "$(uname -s)" in
  Linux) ;;
  Darwin) die "ScreenDump ne gere pas encore macOS." ;;
  *) die "Systeme non gere : $(uname -s). Sous Windows : irm p2s.run/$APP | iex" ;;
esac

PY="$(command -v python3 || true)"
[ -n "$PY" ] || die "python3 est requis (paquet python3 de votre distribution)."
"$PY" -c 'import sys; sys.exit(0 if sys.version_info >= (3, 10) else 1)' \
  || die "Python 3.10 ou plus recent est requis ($("$PY" --version))."
"$PY" -c 'import venv, ensurepip' 2>/dev/null \
  || die "Le module venv manque (Debian/Ubuntu : sudo apt install python3-venv)."

if [ "$VERSION" = "latest" ]; then
  REF="$(curl -fsSL -H 'User-Agent: PromptToShell' "https://api.github.com/repos/$REPO/releases/latest" 2>/dev/null \
        | sed -n 's/.*"tag_name": *"\([^"]*\)".*/\1/p' | head -n1 || true)"
  [ -n "$REF" ] || REF="main"
else
  REF="v${VERSION#v}"
fi

step "Installation de ScreenDump ($REF) dans $DEST..."
mkdir -p "$DEST" "$(dirname "$BIN")" "$(dirname "$DESKTOP")"
"$PY" -m venv "$DEST/venv"
"$DEST/venv/bin/python" -m pip install --quiet --upgrade pip
"$DEST/venv/bin/python" -m pip install --quiet --upgrade "$APP @ https://github.com/$REPO/archive/$REF.tar.gz"
ln -sf "$DEST/venv/bin/$APP" "$BIN"

cat > "$DESKTOP" <<EOF
[Desktop Entry]
Type=Application
Name=ScreenDump
Comment=Capture d'ecran qui nomme les fichiers d'apres l'application capturee
Exec=$BIN
Terminal=false
Categories=Utility;Graphics;
EOF

step "ScreenDump installe. Commande : $BIN"
if [ -n "${DISPLAY:-}" ] && [ -z "${WAYLAND_DISPLAY:-}" ] && ! command -v xprop >/dev/null 2>&1; then
  step "Pour nommer les captures d'apres l'application : sudo apt install x11-utils (xprop, xwininfo)."
fi
if [ -n "${WAYLAND_DISPLAY:-}" ]; then
  step "Wayland : raccourcis globaux indisponibles, associez 'screendump capture' a une touche dans les parametres du bureau."
fi
case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) step "Ajoutez ~/.local/bin a votre PATH pour taper simplement 'screendump'." ;; esac

if [ "$NO_LAUNCH" = 0 ]; then
  nohup "$BIN" >/dev/null 2>&1 < /dev/null &
  step "ScreenDump lance."
fi
