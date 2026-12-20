#!/usr/bin/env bash
set -euo pipefail

# Optional reversible system animation speed tweak for smoother/snappier Wear OS feel.
# Usage: ./scripts/speed-tweak.sh fast|default [-s <adb-serial>]

SCALE=""
ADB_ARGS=()

while [ $# -gt 0 ]; do
  case "$1" in
    fast) SCALE="0.5" ;;
    default) SCALE="1.0" ;;
    -s)
      ADB_ARGS=(-s "${2:-}")
      shift
      ;;
    *)
      echo "Usage: $0 fast|default [-s <adb-serial>]" >&2
      exit 1
      ;;
  esac
  shift
done

if [ -z "$SCALE" ]; then
  echo "Usage: $0 fast|default [-s <adb-serial>]" >&2
  exit 1
fi

adb "${ADB_ARGS[@]}" shell settings put global window_animation_scale "$SCALE"
adb "${ADB_ARGS[@]}" shell settings put global transition_animation_scale "$SCALE"
adb "${ADB_ARGS[@]}" shell settings put global animator_duration_scale "$SCALE"

echo "Applied animation scale: $SCALE"
adb "${ADB_ARGS[@]}" shell "settings get global window_animation_scale; settings get global transition_animation_scale; settings get global animator_duration_scale"
