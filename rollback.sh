#!/usr/bin/env bash
set -euo pipefail

# Full Rollback helper — re-enables disabled packages cleanly using `adb shell pm enable`.

ROOT="$(cd "$(dirname "$0")" && pwd)"
MODE=""
ADB_ARGS=()

while [ $# -gt 0 ]; do
  case "$1" in
    --from-log) MODE="log" ;;
    --tier1) MODE="tier1" ;;
    --tier2) MODE="tier2" ;;
    -s)
      ADB_ARGS=(-s "${2:-}")
      shift
      ;;
    -h|--help)
      echo "Usage: $0 --from-log|--tier1|--tier2 [-s <adb-serial>]"
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
  shift
done

if [ -z "$MODE" ]; then
  echo "Pass --from-log, --tier1, or --tier2 (see --help)." >&2
  exit 1
fi

if ! adb "${ADB_ARGS[@]}" get-state >/dev/null 2>&1; then
  echo "Error: No ADB watch connected. Run 'adb connect <IP>:<PORT>' first." >&2
  exit 1
fi

case "$MODE" in
  log)
    FILE="$ROOT/audit_logs/last_disabled.txt"
    if [ ! -f "$FILE" ]; then
      echo "No rollback log found at $FILE" >&2
      exit 1
    fi
    PKGS="$(sort -u "$FILE")"
    ;;
  tier1)
    PKGS="$(grep -vE '^\s*(#|$)' "$ROOT/packages/tier1-safe-bloat.txt" | cut -d'|' -f1)"
    ;;
  tier2)
    PKGS="$(grep -vE '^\s*(#|$)' "$ROOT/packages/tier2-optional.txt" | cut -d'|' -f1)"
    ;;
esac

while IFS= read -r pkg; do
  [ -z "$pkg" ] && continue
  adb "${ADB_ARGS[@]}" shell pm enable "$pkg" || echo "[WARN] Could not enable $pkg (may not exist on this watch)"
done <<< "$PKGS"

echo "Rollback finished."
