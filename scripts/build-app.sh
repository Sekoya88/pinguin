#!/usr/bin/env bash
# Build Pinguin.app (release par défaut) → $OUT_DIR/Pinguin.app
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

CONFIG="${CONFIG:-release}"
OUT_DIR="${OUT_DIR:-$ROOT/dist}"
VERSION="$(tr -d '[:space:]' < "$ROOT/VERSION")"
APP="$OUT_DIR/Pinguin.app"
CONTENTS="$APP/Contents"
MACOS="$CONTENTS/MacOS"
RES="$CONTENTS/Resources"

echo "→ Sprites…"
"$ROOT/scripts/process-sprites.sh"

echo "→ Build ($CONFIG)…"
swift build -c "$CONFIG"

ARCH_DIR="$ROOT/.build/arm64-apple-macosx/$CONFIG"
BIN="$ARCH_DIR/Pinguin"
if [[ ! -f "$BIN" ]]; then
  BIN="$ROOT/.build/$CONFIG/Pinguin"
fi
if [[ ! -f "$BIN" ]]; then
  echo "❌ Binaire introuvable après build"
  exit 1
fi

rm -rf "$APP"
mkdir -p "$MACOS" "$RES"

cp "$BIN" "$MACOS/Pinguin"
chmod +x "$MACOS/Pinguin"

BUNDLE_SRC=$(find "$ROOT/.build" -path "*/$CONFIG/Pinguin_Pinguin.bundle" -type d 2>/dev/null | head -1)
if [[ -n "$BUNDLE_SRC" ]]; then
  cp -R "$BUNDLE_SRC" "$RES/Pinguin_Pinguin.bundle"
  rm -f "$RES/Pinguin_Pinguin.bundle"/spritesheet.png 2>/dev/null || true
else
  echo "⚠ Pinguin_Pinguin.bundle introuvable"
fi

SPRITES_SRC="$ROOT/Sources/Pinguin/Resources/PenguinSprites"
if [[ -d "$SPRITES_SRC" ]]; then
  mkdir -p "$RES/PenguinSprites"
  cp -f "$SPRITES_SRC"/*.png "$RES/PenguinSprites/" 2>/dev/null || true
fi

INSTALL_RES="$ROOT/Sources/Pinguin/Resources/Install"
if [[ -d "$INSTALL_RES" ]]; then
  mkdir -p "$RES/Install"
  cp -f "$INSTALL_RES"/* "$RES/Install/" 2>/dev/null || true
fi

install_name_tool -delete_rpath "@loader_path/../Frameworks" "$MACOS/Pinguin" 2>/dev/null || true

cat > "$CONTENTS/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>Pinguin</string>
    <key>CFBundleIdentifier</key>
    <string>com.pinguin.app</string>
    <key>CFBundleName</key>
    <string>Pinguin</string>
    <key>CFBundleDisplayName</key>
    <string>Pinguin</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>$VERSION</string>
    <key>CFBundleVersion</key>
    <string>$VERSION</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>LSApplicationCategoryType</key>
    <string>public.app-category.utilities</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
</dict>
</plist>
PLIST

if [[ -f "$ROOT/scripts/entitlements/Pinguin.entitlements" ]] && [[ -n "${CODESIGN_IDENTITY:-}" ]]; then
  codesign --force --options runtime --sign "$CODESIGN_IDENTITY" \
    --entitlements "$ROOT/scripts/entitlements/Pinguin.entitlements" "$APP"
else
  codesign --force --sign - "$APP" 2>/dev/null || true
fi

echo "✓ $APP (v$VERSION, $CONFIG)"
