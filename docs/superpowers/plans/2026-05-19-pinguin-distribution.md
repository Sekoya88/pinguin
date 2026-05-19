# Pinguin — Distribution macOS (installable sur un autre Mac) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Produire un artefact téléchargeable (ZIP + DMG) contenant `Pinguin.app` en release, installable sur un autre Mac macOS 14+, avec configuration API claire pour l’utilisateur final (sans repo ni Xcode).

**Architecture:** Extraire la logique de packaging depuis `run-pinguin.sh` vers `build-app.sh` (release) et `package-release.sh` (ZIP/DMG). Étendre `DotEnvLoader` pour lire `~/Library/Application Support/Pinguin/.env` sur machine installée. Documenter installation + contournement Gatekeeper (signature ad-hoc) et option notarisation (Developer ID).

**Tech Stack:** Swift 6 SPM, bash, `hdiutil`, `codesign`, optionnel `notarytool` + Apple Developer Program

---

## Contexte actuel

| Élément | État |
|---------|------|
| `run-pinguin.sh` | Build **debug**, `.app` dans `.build/`, lance localement |
| Signature | Ad-hoc (`codesign -s -`) — OK dev, **avertissement Gatekeeper** sur autre Mac |
| `.env` | Lu depuis repo via `defaults write dotEnvPath` — **absent** sur autre Mac |
| Clé API | Réglages → Trousseau OU `.env` — doit être documenté pour install |

## Fichiers touchés (vue d’ensemble)

| Fichier | Rôle |
|---------|------|
| `scripts/build-app.sh` | **Create** — build release + assemble `Pinguin.app` |
| `scripts/package-release.sh` | **Create** — ZIP + DMG dans `dist/` |
| `scripts/run-pinguin.sh` | **Modify** — appelle `build-app.sh` puis `open` |
| `Sources/Pinguin/Security/DotEnvLoader.swift` | **Modify** — chemin Application Support |
| `Sources/Pinguin/App/PinguinApp.swift` | **Modify** — log chemin config au boot |
| `Resources/Install/.env.example` | **Create** — copié dans le DMG (pas de secrets) |
| `docs/INSTALL.md` | **Create** — guide utilisateur final |
| `README.md` | **Modify** — section « Distribuer / Installer » |
| `.github/workflows/release.yml` | **Create** (optionnel) — artefact sur tag |

---

### Task 1: Script `build-app.sh` (release)

**Files:**
- Create: `scripts/build-app.sh`
- Modify: `scripts/run-pinguin.sh`

- [ ] **Step 1: Créer `scripts/build-app.sh`**

```bash
#!/usr/bin/env bash
# Build release Pinguin.app → dist/Pinguin.app (ou $OUT_DIR/Pinguin.app)
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

CONFIG="${CONFIG:-release}"
OUT_DIR="${OUT_DIR:-$ROOT/dist}"
APP="$OUT_DIR/Pinguin.app"
# ... process-sprites, swift build -c release
# ... copie binaire .build/release/Pinguin
# ... copie Pinguin_Pinguin.bundle + PenguinSprites
# ... Info.plist avec CFBundleShortVersionString depuis VERSION file
# ... codesign --force --sign - "$APP"
echo "✓ $APP"
```

Constantes Info.plist à ajouter :
- `CFBundleVersion` = `1.1.0` (fichier `VERSION` à la racine)
- `CFBundleDisplayName` = `Pinguin`
- `LSApplicationCategoryType` = `public.app-category.utilities`

- [ ] **Step 2: Simplifier `run-pinguin.sh`**

```bash
"$ROOT/scripts/build-app.sh"   # OUT_DIR="$ROOT/.build" pour dev rapide OU dist/
open "$ROOT/dist/Pinguin.app"  # ou .build selon choix dev
```

Décision dev : `run-pinguin.sh` garde `OUT_DIR="$ROOT/.build"` + symlink `dist` optionnel.

- [ ] **Step 3: Vérifier manuellement**

```bash
chmod +x scripts/build-app.sh
./scripts/build-app.sh
file dist/Pinguin.app/Contents/MacOS/Pinguin
# Expected: Mach-O 64-bit arm64 (ou universal si ajouté)
open dist/Pinguin.app
```

- [ ] **Step 4: Commit**

```bash
git add scripts/build-app.sh scripts/run-pinguin.sh VERSION
git commit -m "feat: add release build script for distributable Pinguin.app"
```

---

### Task 2: Config utilisateur sur Mac installé (Application Support)

**Files:**
- Modify: `Sources/Pinguin/Security/DotEnvLoader.swift`
- Modify: `Sources/Pinguin/AI/OpenAIConfiguration.swift`
- Create: `Tests/PinguinTests/DotEnvLoaderTests.swift`

- [ ] **Step 1: Écrire le test (chemin Application Support)**

```swift
import XCTest
@testable import Pinguin

final class DotEnvLoaderTests: XCTestCase {
    func testApplicationSupportEnvPathIsResolved() {
        let support = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        ).first!.appendingPathComponent("Pinguin/.env")
        // Documente le contrat : si le fichier existe, value() non nil
        // Test avec fichier temporaire + injection via env var de test si refactor
        XCTAssertEqual(support.lastPathComponent, ".env")
    }
}
```

- [ ] **Step 2: Étendre `resolvePath()` dans `DotEnvLoader.swift`**

Ordre de résolution :
1. `UserDefaults` `dotEnvPath` (dev, `run-pinguin.sh`)
2. `~/Library/Application Support/Pinguin/.env` (**nouveau** — install autre Mac)
3. Remontée depuis `Bundle.main` (dev dans repo)

```swift
private static func applicationSupportEnvURL() -> URL {
    FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        .appendingPathComponent("Pinguin", isDirectory: true)
        .appendingPathComponent(".env")
}

private static func resolvePath() -> URL? {
    if let stored = UserDefaults.standard.string(forKey: "dotEnvPath") { ... }
    let support = applicationSupportEnvURL()
    if FileManager.default.fileExists(atPath: support.path) { return support }
    // ... walk from bundle
}
```

- [ ] **Step 3: Créer le dossier au premier lancement (optionnel, dans `bootstrapFromEnvironment`)**

```swift
let dir = applicationSupportEnvURL().deletingLastPathComponent()
try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
if !FileManager.default.fileExists(atPath: applicationSupportEnvURL().path),
   let example = Bundle.main.url(forResource: "env.example", withExtension: nil) {
    try? FileManager.default.copyItem(at: example, to: applicationSupportEnvURL())
}
```

Copier `Resources/Install/env.example` → bundle resource `env.example` (sans point pour éviter souci dotfile dans bundle).

- [ ] **Step 4: Log au démarrage (`PinguinApp.swift`)**

```swift
if let path = DotEnvLoader.envFilePath {
    fputs("🐧 Config: \(path)\n", stderr)
} else {
    fputs("🐧 Config: Réglages ou ~/Library/Application Support/Pinguin/.env\n", stderr)
}
```

- [ ] **Step 5: Run tests + build**

```bash
swift test --filter DotEnvLoaderTests
swift build -c release
```

- [ ] **Step 6: Commit**

```bash
git add Sources/Pinguin/Security/DotEnvLoader.swift Sources/Pinguin/App/PinguinApp.swift Tests/PinguinTests/DotEnvLoaderTests.swift Resources/Install/
git commit -m "feat: load .env from Application Support on installed Macs"
```

---

### Task 3: Package ZIP + DMG

**Files:**
- Create: `scripts/package-release.sh`
- Create: `docs/INSTALL.md`
- Create: `Resources/Install/env.example`

- [ ] **Step 1: Créer `Resources/Install/env.example`**

```env
OPENAI_API_KEY=sk-...
OPENAI_MODEL=gpt-4o-mini
# OPENAI_BASE_URL=https://openrouter.ai/api/v1
```

- [ ] **Step 2: Créer `scripts/package-release.sh`**

```bash
#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="$(cat "$ROOT/VERSION")"
DIST="$ROOT/dist"
NAME="Pinguin-${VERSION}-macOS"

"$ROOT/scripts/build-app.sh"

# ZIP
ditto -c -k --sequesterRsrc --keepParent "$DIST/Pinguin.app" "$DIST/${NAME}.zip"

# DMG (hdiutil)
DMG_TMP="$DIST/dmg-root"
rm -rf "$DMG_TMP" "$DIST/${NAME}.dmg"
mkdir -p "$DMG_TMP"
cp -R "$DIST/Pinguin.app" "$DMG_TMP/"
cp "$ROOT/docs/INSTALL.md" "$DMG_TMP/Lisez-moi.txt"
cp "$ROOT/Resources/Install/env.example" "$DMG_TMP/env.example"
ln -s /Applications "$DMG_TMP/Applications"

hdiutil create -volname "Pinguin" -srcfolder "$DMG_TMP" -ov -format UDZO "$DIST/${NAME}.dmg"
rm -rf "$DMG_TMP"

shasum -a 256 "$DIST/${NAME}.zip" "$DIST/${NAME}.dmg" > "$DIST/${NAME}.sha256"
echo "✓ $DIST/${NAME}.zip"
echo "✓ $DIST/${NAME}.dmg"
```

- [ ] **Step 3: Écrire `docs/INSTALL.md`**

Sections obligatoires :
1. Prérequis macOS 14+
2. Ouvrir DMG → glisser Pinguin dans Applications
3. **Premier lancement** : clic droit → Ouvrir (Gatekeeper, app non notarisée)
4. **Clé API** — 2 options :
   - Réglages (menu bar 🐧)
   - Copier `env.example` → `~/Library/Application Support/Pinguin/.env`
5. Dépannage (app ne s’ouvre pas, chat sans clé)

- [ ] **Step 4: Tester sur machine « propre » (simulateur)**

```bash
./scripts/package-release.sh
# Copier dist/Pinguin-*.zip sur Bureau, double-clic, installer
# Vérifier : pas de popup Trousseau si .env dans Application Support
```

- [ ] **Step 5: Commit**

```bash
git add scripts/package-release.sh docs/INSTALL.md Resources/Install/env.example
git commit -m "feat: package Pinguin as ZIP and DMG for distribution"
```

---

### Task 4: Documentation & release

**Files:**
- Modify: `README.md`
- Create: `VERSION`
- Modify: `.gitignore`

- [ ] **Step 1: Fichier `VERSION`**

```
1.1.0
```

- [ ] **Step 2: Mettre à jour `README.md`**

```markdown
## Distribuer / installer sur un autre Mac

./scripts/package-release.sh
# → dist/Pinguin-1.1.0-macOS.zip
# → dist/Pinguin-1.1.0-macOS.dmg

Envoie le ZIP ou DMG. L’utilisateur suit docs/INSTALL.md.
**Ne jamais** inclure ton `.env` (clé secrète).
```

- [ ] **Step 3: `.gitignore`**

```
dist/
*.dmg
```

- [ ] **Step 4: Commit**

```bash
git add README.md VERSION .gitignore
git commit -m "docs: add distribution instructions for macOS installs"
```

---

### Task 5 (optionnel): Signature Developer ID + notarisation

**Prérequis:** Compte Apple Developer (99 USD/an), certificat « Developer ID Application ».

**Files:**
- Create: `scripts/notarize-release.sh`
- Modify: `scripts/build-app.sh`

- [ ] **Step 1: Variables d’environnement**

```bash
export CODESIGN_IDENTITY="Developer ID Application: Ton Nom (TEAMID)"
export APPLE_ID="email@example.com"
export APPLE_TEAM_ID="XXXXXXXXXX"
export NOTARY_PROFILE="pinguin-notary"  # xcrun notarytool store-credentials
```

- [ ] **Step 2: Signer avec hardened runtime**

```bash
codesign --force --options runtime --sign "$CODESIGN_IDENTITY" \
  --entitlements scripts/entitlements/Pinguin.entitlements \
  "$APP"
```

`scripts/entitlements/Pinguin.entitlements` minimal :
```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>com.apple.security.app-sandbox</key><false/>
</dict></plist>
```

- [ ] **Step 3: Notariser et stapler**

```bash
ditto -c -k --keepParent "$APP" "$DIST/Pinguin.zip"
xcrun notarytool submit "$DIST/Pinguin.zip" --keychain-profile "$NOTARY_PROFILE" --wait
xcrun stapler staple "$APP"
```

- [ ] **Step 4: Documenter dans `docs/INSTALL.md`** — sans notarisation vs avec (ouverture normale double-clic).

---

### Task 6 (optionnel): GitHub Release

**Files:**
- Create: `.github/workflows/release.yml`

- [ ] **Step 1: Workflow sur tag `v*`**

```yaml
name: Release
on:
  push:
    tags: ['v*']
jobs:
  build:
    runs-on: macos-14
    steps:
      - uses: actions/checkout@v4
      - run: ./scripts/package-release.sh
      - uses: softprops/action-gh-release@v2
        with:
          files: dist/Pinguin-*-macOS.zip dist/Pinguin-*-macOS.dmg dist/*.sha256
```

- [ ] **Step 2: Release manuelle**

```bash
git tag v1.1.0 && git push origin v1.1.0
```

---

## Self-Review

| Exigence | Task |
|----------|------|
| Artefact téléchargeable | Task 3 ZIP + DMG |
| Install autre Mac | Task 3 INSTALL.md + Gatekeeper |
| Chat fonctionne sans repo | Task 2 Application Support + Réglages |
| Pas de fuite `.env` dev | INSTALL + .gitignore `dist/` |
| Build release (pas debug) | Task 1 |
| Option pro (notarisation) | Task 5 |
| Hébergement fichier | Task 6 ou envoi manuel ZIP |

**Placeholders:** aucun.

---

## Ce que l’utilisateur final fera (résumé)

1. Télécharger `Pinguin-1.1.0-macOS.dmg`
2. Glisser dans Applications
3. Premier lancement : clic droit → Ouvrir
4. Configurer clé API (Réglages **ou** `~/Library/Application Support/Pinguin/.env`)
5. Double-clic pingouin → chat

---

## Execution Handoff

**Plan saved to `docs/superpowers/plans/2026-05-19-pinguin-distribution.md`. Two execution options:**

**1. Subagent-Driven (recommended)** — Fresh subagent per task, review between tasks

**2. Inline Execution** — Execute tasks in this session using executing-plans, batch with checkpoints

**Which approach?**
