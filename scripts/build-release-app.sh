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

echo "==> Zasoby SPM (*.bundle)"
while IFS= read -r b; do
  echo "    $(basename "$b")"
  cp -R "$b" "$APP/Contents/Resources/"
done < <(find "$BIN_DIR" -maxdepth 1 -name "*.bundle" 2>/dev/null)

echo "==> InfoPlist.strings (lokalizacja nazwy aplikacji w menu)"
for lproj in "$ROOT/Sources/MacCleaner/Resources"/*.lproj; do
  [[ -d "$lproj" ]] || continue
  name="$(basename "$lproj")"
  if [[ -f "$lproj/InfoPlist.strings" ]]; then
    mkdir -p "$APP/Contents/Resources/$name"
    cp "$lproj/InfoPlist.strings" "$APP/Contents/Resources/$name/"
  fi
done

echo "==> Ikona aplikacji"
chmod +x "$ROOT/scripts/generate-app-icon.sh"
"$ROOT/scripts/generate-app-icon.sh" "$ROOT/Sources/MacCleaner/Resources/AppIconSource.png" "$DIST"
if [[ -f "$DIST/AppIcon.icns" ]]; then
  cp "$DIST/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
fi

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
	<key>CFBundleIconFile</key>
	<string>AppIcon</string>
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
