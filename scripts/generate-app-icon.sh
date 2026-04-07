#!/bin/zsh
# Buduje AppIcon.icns z PNG (np. 200×200) przez sips + iconutil — standardowe rozmiary macOS.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="${1:-$ROOT/Sources/MacCleaner/Resources/AppIconSource.png}"
OUT_DIR="${2:-$ROOT/dist}"
ICONSET="$OUT_DIR/AppIcon.iconset"
ICNS="$OUT_DIR/AppIcon.icns"

if [[ ! -f "$SRC" ]]; then
  echo "Brak pliku źródłowego: $SRC" >&2
  exit 1
fi

mkdir -p "$ICONSET"

make_icon() {
  local px="$1"
  local name="$2"
  sips -z "$px" "$px" "$SRC" --out "$ICONSET/$name" >/dev/null
}

make_icon 16 icon_16x16.png
make_icon 32 icon_16x16@2x.png
make_icon 32 icon_32x32.png
make_icon 64 icon_32x32@2x.png
make_icon 128 icon_128x128.png
make_icon 256 icon_128x128@2x.png
make_icon 256 icon_256x256.png
make_icon 512 icon_256x256@2x.png
make_icon 512 icon_512x512.png
make_icon 1024 icon_512x512@2x.png

mkdir -p "$OUT_DIR"
rm -f "$ICNS"
iconutil -c icns "$ICONSET" -o "$ICNS"
rm -rf "$ICONSET"
echo "Zapisano: $ICNS"
