# Pinguin

Mascotte pingouin native **macOS** : fenêtre flottante, animations, chat OpenAI en bulle ou panneau, menu bar.

![macOS 14+](https://img.shields.io/badge/macOS-14%2B-blue)
![Swift 6](https://img.shields.io/badge/Swift-6-orange)
![License MIT](https://img.shields.io/badge/license-MIT-green)

## Télécharger (autre Mac, sans Xcode)

**[Releases](https://github.com/Sekoya88/pinguin/releases)** → `Pinguin-x.x.x-macOS.dmg` ou `.zip`

Guide d’installation : [docs/INSTALL.md](docs/INSTALL.md)

> Premier lancement : **clic droit → Ouvrir** (app non notarisée, distribution gratuite).

## Développement local

### Prérequis

- macOS 14+
- Swift 6 / Xcode 16+
- Clé API [OpenAI](https://platform.openai.com/api-keys)

### Lancer

```bash
git clone https://github.com/Sekoya88/pinguin.git
cd pinguin
cp .env.example .env   # édite avec ta clé
./scripts/run-pinguin.sh
```

### Config (`.env` à la racine, dev)

```env
OPENAI_API_KEY=sk-...
OPENAI_MODEL=gpt-4o-mini
# OPENAI_BASE_URL=https://openrouter.ai/api/v1
```

## Créer un installateur (DMG + ZIP)

```bash
./scripts/package-release.sh
# → dist/Pinguin-1.1.0-macOS.zip
# → dist/Pinguin-1.1.0-macOS.dmg
```

**Ne jamais** inclure ton `.env` dans le DMG (secret).

## Utilisation

| Action | Effet |
|--------|--------|
| Glisser le pingouin | Déplace la mascotte |
| Double-clic | Ouvre le chat |
| Menu bar 🐧 | Réglages, afficher/masquer, quitter |
| ⌘Q | Quitter |

## Tests

```bash
swift test
```

## Structure

- `Sources/Pinguin/` — app Swift (AppKit + SwiftUI)
- `scripts/` — build, package, sprites
- `docs/` — installation & plans

## Licence

MIT — voir [LICENSE](LICENSE).
