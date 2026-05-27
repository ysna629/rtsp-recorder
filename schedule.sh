#!/usr/bin/env bash
set -e

BASE_DIR="$(cd "$(dirname "$0")" && pwd)"

if [[ $# -lt 5 ]]; then
  echo "Usage: $0 <ENV_FILE> <CAMERA_NO> <START_DATE> <END_DATE> <SPLIT_MIN>"
  echo "Example: $0 env/config.env 1 20260105 20260106 30"
  exit 1
fi

ENV_FILE="$1"
CAM_NO="$2"
START_DATE="$3"   # YYYYMMDD
END_DATE="$4"     # YYYYMMDD
SPLIT_MIN="$5"

if ! [[ "$CAM_NO" =~ ^[0-9]+$ ]]; then
  echo "Invalid camera number: $CAM_NO"
  exit 1
fi

if ! [[ "$SPLIT_MIN" =~ ^[0-9]+$ ]] || [[ "$SPLIT_MIN" -le 0 ]]; then
  echo "Invalid split minutes: $SPLIT_MIN"
  exit 1
fi

CURRENT="${START_DATE}000000"
END="${END_DATE}235959"

STEP=$((SPLIT_MIN * 60))

# END is constant across the loop, resolve it once.
END_EPOCH=$(date -j -f "%Y%m%d%H%M%S" "$END" "+%s" 2>/dev/null || date -d "$END" "+%s")

while true; do
  START_EPOCH=$(date -j -f "%Y%m%d%H%M%S" "$CURRENT" "+%s" 2>/dev/null || date -d "$CURRENT" "+%s")

  [[ $START_EPOCH -ge $END_EPOCH ]] && break

  NEXT_EPOCH=$((START_EPOCH + STEP))
  # Clamp the final chunk so total recording never overshoots END.
  [[ $NEXT_EPOCH -gt $END_EPOCH ]] && NEXT_EPOCH=$END_EPOCH

  DURATION=$((NEXT_EPOCH - START_EPOCH))

  CUR_TIME=$(date -d "@$START_EPOCH" "+%Y%m%d%H%M%S" 2>/dev/null || date -r "$START_EPOCH" "+%Y%m%d%H%M%S")
  NEXT_TIME=$(date -d "@$NEXT_EPOCH" "+%Y%m%d%H%M%S" 2>/dev/null || date -r "$NEXT_EPOCH" "+%Y%m%d%H%M%S")

  echo "[SCHEDULE] $CUR_TIME → $NEXT_TIME (${DURATION}s)"
  bash "${BASE_DIR}/record.sh" "$ENV_FILE" "$CAM_NO" "$DURATION"

  CURRENT="$NEXT_TIME"
done
