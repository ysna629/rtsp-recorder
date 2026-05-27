#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 2 ]]; then
  echo "Usage: $0 <FRAMES_DIR> <OUT_DIR> [GROUP_SIZE]"
  echo "Example: $0 recordings/cam1/frames \\"
  echo "             recordings/cam1/grouped 100"
  exit 1
fi

FRAMES_DIR="$1"
OUT_DIR="$2"
GROUP_SIZE="${3:-100}"

if ! [[ "$GROUP_SIZE" =~ ^[0-9]+$ ]] || [[ "$GROUP_SIZE" -le 0 ]]; then
  echo "Invalid group size: $GROUP_SIZE"
  exit 1
fi

if [[ ! -d "$FRAMES_DIR" ]]; then
  echo "Not a directory: $FRAMES_DIR"
  exit 1
fi

if [[ -e "$OUT_DIR" ]] && [[ -n "$(ls -A "$OUT_DIR" 2>/dev/null || true)" ]]; then
  echo "Refusing to mix with existing non-empty output: $OUT_DIR"
  exit 1
fi

mkdir -p "$OUT_DIR"

PREFIXES=$(
  find "$FRAMES_DIR" -mindepth 1 -maxdepth 1 -type d \
    -exec basename {} \; \
    | sed -E 's/_.*$//' \
    | sort -u
)

if [[ -z "$PREFIXES" ]]; then
  echo "No camera subdirectories found under $FRAMES_DIR"
  exit 1
fi

while IFS= read -r PREFIX; do
  [[ -z "$PREFIX" ]] && continue

  echo "[GROUP] prefix=$PREFIX"

  FILES=$(
    find "$FRAMES_DIR" -mindepth 2 -maxdepth 2 -type f -name '*.jpg' \
      -path "*/${PREFIX}_*/*" \
      | LC_ALL=C sort
  )

  TOTAL=$(printf '%s\n' "$FILES" | grep -c . || true)
  if [[ "$TOTAL" -eq 0 ]]; then
    echo "  (no frames found for $PREFIX, skipping)"
    continue
  fi

  echo "  total frames: $TOTAL"

  IDX=0
  GROUP_NUM=1
  GROUP_DIR=""
  while IFS= read -r SRC; do
    [[ -z "$SRC" ]] && continue
    POS=$(( IDX % GROUP_SIZE ))
    if [[ "$POS" -eq 0 ]]; then
      GROUP_DIR=$(printf "%s/%s/group_%03d" "$OUT_DIR" "$PREFIX" "$GROUP_NUM")
      mkdir -p "$GROUP_DIR"
      GROUP_NUM=$(( GROUP_NUM + 1 ))
    fi
    DST=$(printf "%s/%05d.jpg" "$GROUP_DIR" $(( POS + 1 )))
    mv "$SRC" "$DST"
    IDX=$(( IDX + 1 ))
  done <<<"$FILES"

  echo "  moved $IDX -> $OUT_DIR/$PREFIX/ ($((GROUP_NUM - 1)) groups)"
done <<<"$PREFIXES"

# Clean up now-empty per-video subdirs under FRAMES_DIR.
find "$FRAMES_DIR" -mindepth 1 -maxdepth 1 -type d -empty -delete
