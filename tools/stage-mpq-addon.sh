#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$ROOT/TitanUI"
OUT="${OUT:-$ROOT/output/titanui-mpq-addon}"
DEST="$OUT/Interface/AddOns/TitanUI"

if [ ! -d "$SRC" ]; then
  echo "缺少源码目录: $SRC" >&2
  exit 1
fi

mkdir -p "$DEST"
rsync -a --delete \
  --exclude '.DS_Store' \
  "$SRC/" "$DEST/"

echo "已生成 TitanUI MPQ staging 目录: $OUT"
