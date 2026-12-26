#!/usr/bin/env bash
# Stop a serve unit when any GPU core or HBM sensor reaches ABORT_TEMP, or when
# nvidia-smi gives no reading 3 times in a row. Usage: serve-temp-guard.sh <unit>
# Uses `systemctl stop`, so the unit's Restart=on-failure does not bring it back.
set -uo pipefail
UNIT="${1:?usage: serve-temp-guard.sh <unit>}"
ABORT_TEMP="${ABORT_TEMP:-80}"
INTERVAL="${INTERVAL:-2}"
MISSES=0
while true; do
    t=$(timeout 10 nvidia-smi --query-gpu=temperature.gpu,temperature.memory --format=csv,noheader,nounits 2>/dev/null \
        | tr ',' '\n' | tr -d ' ' | grep -E '^[0-9]+$' | sort -n | tail -1)
    if [[ -z "$t" ]]; then MISSES=$((MISSES + 1)); else MISSES=0; fi
    if (( ${t:-0} >= ABORT_TEMP || MISSES >= 3 )); then
        echo "ABORT: max temp '${t:-unreadable}' (limit ${ABORT_TEMP}C), stopping $UNIT"
        systemctl stop "$UNIT"
        exit 0
    fi
    sleep "$INTERVAL"
done
