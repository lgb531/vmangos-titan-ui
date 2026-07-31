#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$ROOT/TitanUI"
WOW_DIR="${WOW_DIR:-/Volumes/Mac SSD/Games/World of Warcraft}"
TEST_ADDON_NAME="${TEST_ADDON_NAME:-TitanUI-test}"
DEST="$WOW_DIR/Interface/AddOns/$TEST_ADDON_NAME"

if [ ! -d "$SRC" ]; then
  echo "缺少源码目录: $SRC" >&2
  exit 1
fi

mkdir -p "$DEST"
rsync -a --delete \
  --exclude '.DS_Store' \
  "$SRC/" "$DEST/"

if [ -f "$DEST/TitanUI.toc" ]; then
  mv "$DEST/TitanUI.toc" "$DEST/$TEST_ADDON_NAME.toc"
fi

python3 - "$DEST" "$TEST_ADDON_NAME" <<'PY'
from pathlib import Path
import sys

dest = Path(sys.argv[1])
addon_name = sys.argv[2]
placeholder = "__TITANUI_TEST_ADDON_NAME__"

for path in dest.rglob("*"):
    if not path.is_file() or path.suffix.lower() not in {".lua", ".toc"}:
        continue
    text = path.read_text(encoding="utf-8")
    text = text.replace("Interface\\\\AddOns\\\\TitanUI", f"Interface\\\\AddOns\\\\{placeholder}")
    text = text.replace("TitanUI", addon_name)
    text = text.replace(placeholder, addon_name)
    path.write_text(text, encoding="utf-8", newline="")
PY

echo "已部署测试插件: $DEST"
