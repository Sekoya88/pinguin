#!/usr/bin/env bash
# Produit dist/Pinguin-VERSION-macOS.zip et .dmg
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

VERSION="$(tr -d '[:space:]' < "$ROOT/VERSION")"
DIST="$ROOT/dist"
NAME="Pinguin-${VERSION}-macOS"

export OUT_DIR="$DIST"
"$ROOT/scripts/build-app.sh"

ZIP="$DIST/${NAME}.zip"
DMG="$DIST/${NAME}.dmg"
DMG_TMP="$DIST/dmg-staging"

rm -f "$ZIP" "$DMG"
rm -rf "$DMG_TMP"
mkdir -p "$DMG_TMP"

cp -R "$DIST/Pinguin.app" "$DMG_TMP/"
cp "$ROOT/docs/INSTALL.md" "$DMG_TMP/Lisez-moi — Installation.txt"
cp "$ROOT/Sources/Pinguin/Resources/Install/env.example" "$DMG_TMP/env.example"
ln -sf /Applications "$DMG_TMP/Applications"

echo "→ ZIP…"
ditto -c -k --sequesterRsrc --keepParent "$DIST/Pinguin.app" "$ZIP"

echo "→ DMG…"
hdiutil create -volname "Pinguin $VERSION" -srcfolder "$DMG_TMP" -ov -format UDZO "$DMG" >/dev/null
rm -rf "$DMG_TMP"

(
  cd "$DIST"
  shasum -a 256 "${NAME}.zip" "${NAME}.dmg" > "${NAME}.sha256"
)

echo ""
echo "✓ $ZIP"
echo "✓ $DMG"
echo "✓ $DIST/${NAME}.sha256"
echo ""
echo "Envoie le ZIP ou le DMG — l’utilisateur suit docs/INSTALL.md"
echo "Ne partage jamais ton fichier .env (clé secrète)."
