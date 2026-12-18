#!/usr/bin/env bash
# PromptToShell - iCable (installation / lancement sous Linux et macOS)
# Script genere par IA (Claude Code). Code source : https://github.com/adrien-relentless/prompttoshell
#
#   curl -fsSL p2s.run/icable | bash
#   curl -fsSL p2s.run/icable | bash -s -- --version 1.0.0 --no-launch
#
# Ce script : telecharge le code source d'iCable, l'installe dans un environnement Python isole
# (~/.local/share/prompttoshell/icable), ajoute la commande ~/.local/bin/icable et lance l'outil.
# Aucun droit root requis. Sous Linux, le service usbmuxd doit etre installe (paquet "usbmuxd").
set -euo pipefail

APP="icable"
REPO="adrien-relentless/icable"
VERSION="__P2S_VERSION__"
NO_LAUNCH=0
UNINSTALL=0
DEST="${XDG_DATA_HOME:-$HOME/.local/share}/prompttoshell/$APP"
BIN="$HOME/.local/bin/$APP"
DESKTOP="${XDG_DATA_HOME:-$HOME/.local/share}/applications/$APP.desktop"

step() { printf '\033[36m[P2S]\033[0m %s\n' "$*"; }
warn() { printf '\033[33m[P2S] %s\033[0m\n' "$*" >&2; }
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

pkill -f "$DEST/app/icable.py" 2>/dev/null || true

if [ "$UNINSTALL" = 1 ]; then
  rm -rf "$DEST" "$BIN" "$DESKTOP"
  step "iCable desinstalle."
  exit 0
fi

OS="$(uname -s)"
case "$OS" in
  Linux|Darwin) ;;
  *) die "Systeme non gere : $OS. Sous Windows : irm p2s.run/$APP | iex" ;;
esac

PY="$(command -v python3 || true)"
[ -n "$PY" ] || die "python3 est requis."
"$PY" -c 'import sys; sys.exit(0 if sys.version_info >= (3, 10) else 1)' \
  || die "Python 3.10 ou plus recent est requis ($("$PY" --version))."
"$PY" -c 'import venv, ensurepip' 2>/dev/null \
  || die "Le module venv manque (Debian/Ubuntu : sudo apt install python3-venv)."
"$PY" -c 'import tkinter' 2>/dev/null \
  || die "Tkinter manque (Debian/Ubuntu : sudo apt install python3-tk ; macOS Homebrew : brew install python-tk)."
if [ "$OS" = Linux ] && ! command -v usbmuxd >/dev/null 2>&1; then
  warn "usbmuxd n'est pas installe : iCable ne verra pas l'iPhone (Debian/Ubuntu : sudo apt install usbmuxd)."
fi

if [ "$VERSION" = "latest" ]; then
  REF="$(curl -fsSL -H 'User-Agent: PromptToShell' "https://api.github.com/repos/$REPO/releases/latest" 2>/dev/null \
        | sed -n 's/.*"tag_name": *"\([^"]*\)".*/\1/p' | head -n1 || true)"
  [ -n "$REF" ] || REF="main"
else
  REF="v${VERSION#v}"
fi

step "Installation d'iCable ($REF) dans $DEST..."
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
curl -fsSL "https://github.com/$REPO/archive/$REF.tar.gz" | tar -xz -C "$TMP"
SRC="$(find "$TMP" -mindepth 1 -maxdepth 1 -type d | head -n1)"
[ -f "$SRC/icable.py" ] || die "icable.py introuvable dans l'archive."

rm -rf "$DEST/app"
mkdir -p "$DEST/app" "$(dirname "$BIN")"
cp -R "$SRC"/. "$DEST/app/"
[ -x "$DEST/venv/bin/python" ] || "$PY" -m venv "$DEST/venv"
"$DEST/venv/bin/python" -m pip install --quiet --upgrade pip
"$DEST/venv/bin/python" -m pip install --quiet -r "$DEST/app/requirements.txt"

cat > "$BIN" <<EOF
#!/usr/bin/env bash
exec "$DEST/venv/bin/python" "$DEST/app/icable.py" "\$@"
EOF
chmod +x "$BIN"

if [ "$OS" = Linux ]; then
  mkdir -p "$(dirname "$DESKTOP")"
  cat > "$DESKTOP" <<EOF
[Desktop Entry]
Type=Application
Name=iCable
Comment=L'iPhone par cable USB
Exec=$BIN
Terminal=false
Categories=Utility;
EOF
fi

step "iCable installe. Commande : $BIN"
case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) step "Ajoutez ~/.local/bin a votre PATH pour taper simplement 'icable'." ;; esac

if [ "$NO_LAUNCH" = 0 ]; then
  nohup "$BIN" >/dev/null 2>&1 < /dev/null &
  step "iCable lance. Branchez l'iPhone, deverrouillez-le et repondez \"Se fier\"."
fi
