#!/usr/bin/env bash
set -euo pipefail

# Phase 1: STRICTLY READ-ONLY Wear OS audit (modifies nothing on the watch).
# Usage: ./audit.sh [-s <adb-serial>]

ADB_ARGS=()
if [ "${1:-}" = "-s" ] && [ -n "${2:-}" ]; then
  ADB_ARGS=(-s "$2")
fi

if ! command -v adb >/dev/null 2>&1; then
  echo "Error: adb not found. Install Android platform-tools first." >&2
  exit 1
fi

if ! adb "${ADB_ARGS[@]}" get-state >/dev/null 2>&1; then
  echo "Error: No ADB watch connected. Run 'adb connect <IP>:<PORT>' first." >&2
  exit 1
fi

OUT_DIR="$(cd "$(dirname "$0")" && pwd)/audit_logs"
mkdir -p "$OUT_DIR"

echo "==> Device info"
adb "${ADB_ARGS[@]}" shell "getprop ro.product.model; getprop ro.build.version.release; getprop ro.build.version.sdk; getprop ro.build.PDA"

echo "==> Capturing read-only snapshots to $OUT_DIR"
adb "${ADB_ARGS[@]}" shell pm list packages -e | sort > "$OUT_DIR/enabled_packages.txt"
adb "${ADB_ARGS[@]}" shell pm list packages -d | sort > "$OUT_DIR/disabled_packages.txt"
adb "${ADB_ARGS[@]}" shell pm list packages -e -3 | sort > "$OUT_DIR/third_party_enabled.txt"
adb "${ADB_ARGS[@]}" shell dumpsys battery > "$OUT_DIR/battery.txt"
adb "${ADB_ARGS[@]}" shell dumpsys alarm > "$OUT_DIR/alarm.txt"
adb "${ADB_ARGS[@]}" shell dumpsys batterystats > "$OUT_DIR/batterystats.txt"
adb "${ADB_ARGS[@]}" shell dumpsys wallpaper | grep -m 3 'mWallpaperComponent=' > "$OUT_DIR/active_watchface.txt" || true

ENABLED_COUNT="$(wc -l < "$OUT_DIR/enabled_packages.txt")"
DISABLED_COUNT="$(wc -l < "$OUT_DIR/disabled_packages.txt")"

echo "==> Summary"
echo "Enabled packages : $ENABLED_COUNT"
echo "Disabled packages: $DISABLED_COUNT"
echo "Active watch face: $(head -n 1 "$OUT_DIR/active_watchface.txt" 2>/dev/null || echo unknown)"
echo "Default assistant: $(adb "${ADB_ARGS[@]}" shell settings get secure assistant 2>/dev/null || echo unknown)"
echo "Battery level    : $(grep -m1 'level:' "$OUT_DIR/battery.txt" | awk '{print $2}')% (temp: $(grep -m1 'temperature:' "$OUT_DIR/battery.txt" | awk '{print $2}'))"
echo "Raise to wake    : $(adb "${ADB_ARGS[@]}" shell settings get global ambient_tilt_to_wake 2>/dev/null || echo unknown)"
echo ""
echo "Zero changes were made to your watch."
echo "Next step: ./debloat.sh --tier1 --dry-run"
