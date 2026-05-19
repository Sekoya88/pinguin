#!/usr/bin/env bash
# Dev local : build + ouvre Pinguin.app
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

if [[ -f "$ROOT/.env" ]]; then
  defaults write com.pinguin.app dotEnvPath "$ROOT/.env" 2>/dev/null || true
  echo "→ .env détecté (clé lue par l'app, sans Trousseau)"
fi

killall Pinguin 2>/dev/null || true

export CONFIG="${CONFIG:-debug}"
export OUT_DIR="$ROOT/.build"
"$ROOT/scripts/build-app.sh"

echo "→ Lancement…"
open "$ROOT/.build/Pinguin.app"

echo "✓ Pinguin ouvert — ⌘Q pour quitter."
