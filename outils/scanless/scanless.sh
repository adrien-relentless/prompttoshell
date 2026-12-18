#!/usr/bin/env bash
# PromptToShell - Scanless (installation / lancement sous Linux et macOS)
# Script genere par IA (Claude Code). Code source : https://github.com/adrien-relentless/prompttoshell
#
#   curl -fsSL p2s.run/scanless | bash
#   curl -fsSL p2s.run/scanless | bash -s -- --version 1.0.0 --no-launch
#
# Ce script : telecharge le binaire Scanless adapte a la machine depuis les releases GitHub,
# verifie son empreinte SHA-256, l'installe dans ~/.local/bin/scanless et le lance
# (l'interface s'ouvre dans le navigateur). Aucun droit root requis.
set -euo pipefail

APP="scanless"
REPO="adrien-relentless/scanless"
VERSION="__P2S_VERSION__"
NO_LAUNCH=0
UNINSTALL=0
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

pkill -x "$APP" 2>/dev/null || true

if [ "$UNINSTALL" = 1 ]; then
  rm -f "$BIN" "$DESKTOP"
  step "Scanless desinstalle."
  exit 0
fi

case "$(uname -s)" in
  Linux)  OS="linux" ;;
  Darwin) OS="macos" ;;
  *) die "Systeme non gere : $(uname -s). Sous Windows : irm p2s.run/$APP | iex" ;;
esac
case "$(uname -m)" in
  x86_64|amd64)  ARCH="x64" ;;
  arm64|aarch64) ARCH="arm64" ;;
  *) die "Processeur non gere : $(uname -m)." ;;
esac

if [ "$VERSION" = "latest" ]; then
  TAG="$(curl -fsSL -H 'User-Agent: PromptToShell' "https://api.github.com/repos/$REPO/releases/latest" \
        | sed -n 's/.*"tag_name": *"\([^"]*\)".*/\1/p' | head -n1)"
  [ -n "$TAG" ] || die "Aucune release publiee pour $REPO."
else
  TAG="v${VERSION#v}"
fi
FILE="scanless-${TAG#v}-$OS-$ARCH.tar.gz"
URL="https://github.com/$REPO/releases/download/$TAG/$FILE"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
step "Telechargement de $FILE..."
curl -fsSL "$URL" -o "$TMP/$FILE" || die "Telechargement impossible : $URL"
curl -fsSL "$URL.sha256" -o "$TMP/$FILE.sha256" || die "Empreinte SHA-256 introuvable."
EXPECTED="$(cut -d' ' -f1 < "$TMP/$FILE.sha256")"
if command -v sha256sum >/dev/null 2>&1; then
  ACTUAL="$(sha256sum "$TMP/$FILE" | cut -d' ' -f1)"
else
  ACTUAL="$(shasum -a 256 "$TMP/$FILE" | cut -d' ' -f1)"
fi
[ "$EXPECTED" = "$ACTUAL" ] || die "Empreinte SHA-256 incorrecte : fichier altere ou incomplet. Installation annulee."
step "Empreinte SHA-256 verifiee."

mkdir -p "$(dirname "$BIN")"
tar -xzf "$TMP/$FILE" -C "$TMP"
install -m 755 "$TMP/scanless" "$BIN"
# macOS : retirer l'attribut de quarantaine pose sur les fichiers telecharges
[ "$OS" = macos ] && xattr -d com.apple.quarantine "$BIN" 2>/dev/null || true

if [ "$OS" = linux ]; then
  mkdir -p "$(dirname "$DESKTOP")"
  cat > "$DESKTOP" <<EOF
[Desktop Entry]
Type=Application
Name=Scanless
Comment=Photos de documents en PDF propre
Exec=$BIN
Terminal=false
Categories=Office;Graphics;
EOF
fi

step "Scanless $TAG installe : $BIN"
case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) step "Ajoutez ~/.local/bin a votre PATH pour taper simplement 'scanless'." ;; esac

if [ "$NO_LAUNCH" = 0 ]; then
  nohup "$BIN" >/dev/null 2>&1 < /dev/null &
  step "Scanless lance : l'interface s'ouvre dans le navigateur."
fi
