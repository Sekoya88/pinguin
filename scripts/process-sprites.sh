#!/usr/bin/env bash
# 3 frames : idle.png, blink.png, walk.png — 240×240 (2× pour affichage 120pt).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

ASSETS="${ASSETS:-$ROOT/../.cursor/projects/Users-nicolas-Documents-workspace-Pinguin/assets}"
# Fallback chemin Cursor standard
if [[ ! -f "$ASSETS/penguin_idle.png" ]]; then
  ASSETS="/Users/nicolas/.cursor/projects/Users-nicolas-Documents-workspace-Pinguin/assets"
fi

OUT_DIR="$ROOT/Sources/Pinguin/Resources/PenguinSprites"
mkdir -p "$OUT_DIR"

for f in penguin_idle.png penguin_blink.png penguin_walk.png; do
  if [[ ! -f "$ASSETS/$f" ]]; then
    echo "❌ $ASSETS/$f manquant — regénère les 3 images d'abord"
    exit 1
  fi
done

VENV="$ROOT/.venv-sprite"
[[ -d "$VENV" ]] || python3 -m venv "$VENV"
"$VENV/bin/pip" install -q pillow

export ASSETS_DIR="$ASSETS" OUT_DIR="$OUT_DIR"

"$VENV/bin/python" <<'PY'
import os
from PIL import Image
from collections import deque
from pathlib import Path

ASSETS = Path(os.environ["ASSETS_DIR"])
OUT = Path(os.environ["OUT_DIR"])
SIZE = 240
FOOT = SIZE - 10

pairs = [
    ("idle", "penguin_idle.png"),
    ("blink", "penguin_blink.png"),
    ("walk", "penguin_walk.png"),
]

def is_bg(r, g, b, a):
    if a < 25: return True
    if r > 228 and g > 228 and b > 228: return True
    if abs(r - g) < 18 and abs(g - b) < 18 and 170 < r < 252: return True
    return False

def remove_bg(img):
    w, h = img.size
    data = img.load()
    seen, q = set(), deque()
    for x in range(w):
        q.append((x, 0)); q.append((x, h - 1))
    for y in range(h):
        q.append((0, y)); q.append((w - 1, y))
    while q:
        x, y = q.popleft()
        if (x, y) in seen or x < 0 or y < 0 or x >= w or y >= h: continue
        seen.add((x, y))
        if not is_bg(*data[x, y]): continue
        data[x, y] = (0, 0, 0, 0)
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            q.append((x + dx, y + dy))

def export(name, src_name):
    img = Image.open(ASSETS / src_name).convert("RGBA")
    remove_bg(img)
    bbox = img.split()[3].getbbox()
    if not bbox:
        raise SystemExit(f"vide: {name}")
    pad = 8
    x0, y0, x1, y1 = bbox
    x0 = max(0, x0 - pad)
    y0 = max(0, y0 - pad)
    x1 = min(img.width, x1 + pad)
    y1 = min(img.height, y1 + pad)
    img = img.crop((x0, y0, x1, y1))
    # Canvas carré : le corps remplit la hauteur (pieds en bas), centré en X.
    cw, ch = img.size
    scale = (SIZE - 16) / ch
    nw, nh = max(1, int(cw * scale)), max(1, int(ch * scale))
    img = img.resize((nw, nh), Image.Resampling.LANCZOS)
    canvas = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    px = (SIZE - nw) // 2
    py = SIZE - nh - 4
    canvas.paste(img, (px, py), img)
    canvas.save(OUT / f"{name}.png")
    b = canvas.split()[3].getbbox()
    fill = ((b[2]-b[0])*(b[3]-b[1]))/(SIZE*SIZE)*100 if b else 0
    print(f"  ✓ {name}.png  corps {cw}×{ch} → {nw}×{nh}  fill~{fill:.0f}%")

for name, src in pairs:
    export(name, src)

keep = {"idle.png", "blink.png", "walk.png"}
for old in OUT.glob("*.png"):
    if old.name not in keep:
        old.unlink()
        print(f"  − {old.name}")
(Path(OUT / "sprites.json")).unlink(missing_ok=True)
print(f"✓ 3 frames → {OUT}")
PY
