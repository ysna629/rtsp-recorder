#!/usr/bin/env bash
set -e

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 <INPUT_DIR> [INTERVAL_SEC]"
  echo "Example: $0 recordings/cam1 3"
  exit 1
fi

INPUT_DIR="$1"
INTERVAL="${2:-3}"

if ! [[ "$INTERVAL" =~ ^[0-9]+$ ]] || [[ "$INTERVAL" -le 0 ]]; then
  echo "Invalid interval"
  exit 1
fi

if [[ ! -d "$INPUT_DIR" ]]; then
  echo "Not a directory: $INPUT_DIR"
  exit 1
fi

FPS="1/${INTERVAL}"

find "$INPUT_DIR" -type f -name '*.mp4' -print0 | while IFS= read -r -d '' VIDEO; do
  DIR="$(dirname "$VIDEO")"
  BASE="$(basename "$VIDEO" .mp4)"
  OUT_DIR="${DIR}/frames/${BASE}"

  if [[ -d "$OUT_DIR" ]] && [[ -n "$(ls -A "$OUT_DIR" 2>/dev/null)" ]]; then
    echo "[SKIP] $VIDEO (already extracted -> $OUT_DIR)"
    continue
  fi

  mkdir -p "$OUT_DIR"
  echo "[EXTRACT] $VIDEO -> $OUT_DIR (1 frame / ${INTERVAL}s)"

  if ! ffmpeg -hide_banner -loglevel error -nostdin -y \
    -fflags +discardcorrupt \
    -i "$VIDEO" \
    -vf "fps=${FPS}" \
    -q:v 2 \
    "${OUT_DIR}/%05d.jpg"; then
    echo "[WARN] ffmpeg exited non-zero for $VIDEO (kept partial frames in $OUT_DIR)"
  fi
done
