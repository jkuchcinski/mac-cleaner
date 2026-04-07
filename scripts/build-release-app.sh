#!/bin/zsh
# Buduje MacCleaner w trybie Release i pakuje w .app (można otworzyć z Findera / Dock).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

echo "==> swift build -c release"
swift build -c release

BIN_DIR="$(swift build -c release --show-bin-path)"
BIN="$BIN_DIR/MacCleaner"
if [[ ! -x "$BIN" ]]; then
  echo "Brak binarki: $BIN" >&2
  exit 1
fi

DIST="$ROOT/dist"
APP="$DIST/MacCleaner.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
mkdir -p "$APP/Contents/Resources"

cp "$BIN" "$APP/Contents/MacOS/MacCleaner"
chmod +x "$APP/Contents/MacOS/MacCleaner"

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>CFBundleExecutable</key>
	<string>MacCleaner</string>
	<key>CFBundleIdentifier</key>
	<string>local.jarek.MacCleaner</string>
	<key>CFBundleName</key>
	<string>Mac Cleaner</string>
	<key>CFBundleDisplayName</key>
	<string>Mac Cleaner</string>
	<key>CFBundlePackageType</key>
	<string>APPL</string>
	<key>CFBundleShortVersionString</key>
	<string>1.0</string>
	<key>CFBundleVersion</key>
	<string>1</string>
	<key>LSMinimumSystemVersion</key>
	<string>13.0</string>
	<key>NSHighResolutionCapable</key>
	<true/>
</dict>
</plist>
PLIST

echo ""
echo "Gotowe:"
echo "  Aplikacja: $APP"
echo "  Surowa binarka (Release): $BIN"
echo ""
echo "Uruchomienie: open \"$APP\""
echo ""
echo "Opcjonalnie (podpis lokalny, mniej ostrzeżeń przy pierwszym uruchomieniu):"
echo "  codesign --force --deep --sign - \"$APP\""
