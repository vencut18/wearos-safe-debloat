#!/usr/bin/env bash
set -euo pipefail

# Safe Wear OS Debloat script.
# Uses ONLY `pm disable-user --user 0` (NEVER `pm uninstall`) so OTA updates stay safe.
# Automatically skips packages not installed/enabled, hard-protected packages, and the active watch face.

ROOT="$(cd "$(dirname "$0")" && pwd)"
TIER_FILE=""
DRY_RUN=0
ASSUME_YES=0
ADB_ARGS=()

while [ $# -gt 0 ]; do
  case "$1" in
    --tier1) TIER_FILE="$ROOT/packages/tier1-safe-bloat.txt" ;;
    --tier2) TIER_FILE="$ROOT/packages/tier2-optional.txt" ;;
    --dry-run) DRY_RUN=1 ;;
    --yes|-y) ASSUME_YES=1 ;;
    -s)
      ADB_ARGS=(-s "${2:-}")
      shift
      ;;
    -h|--help)
      echo "Usage: $0 --tier1|--tier2 [--dry-run] [--yes] [-s <adb-serial>]"
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
  shift
done

if [ -z "$TIER_FILE" ]; then
  echo "Please pass --tier1 or --tier2 (see --help)." >&2
  exit 1
fi

if ! adb "${ADB_ARGS[@]}" get-state >/dev/null 2>&1; then
  echo "Error: No ADB watch connected. Run 'adb connect <IP>:<PORT>' first." >&2
  exit 1
fi

mkdir -p "$ROOT/audit_logs"
LOG_FILE="$ROOT/audit_logs/last_disabled.txt"
ENABLED_CACHE="$(adb "${ADB_ARGS[@]}" shell pm list packages -e | sed 's/^package://; s/\r$//')"
ACTIVE_WF_PKG="$(adb "${ADB_ARGS[@]}" shell dumpsys wallpaper 2>/dev/null \
  | grep -m 1 'mWallpaperComponent=' \
  | sed -E 's/.*ComponentInfo\{([^\/]+)\/.*/\1/' \
  | tr -d '\r' || true)"

is_protected() {
  local pkg="$1"
  if [ -n "$ACTIVE_WF_PKG" ] && [ "$pkg" = "$ACTIVE_WF_PKG" ]; then
    return 0
  fi
  grep -vE '^\s*(#|$)' "$ROOT/packages/protected.txt" | grep -qx "$pkg"
}

is_enabled() {
  local pkg="$1"
  printf '%s\n' "$ENABLED_CACHE" | grep -qx "$pkg"
}

echo "Active watch face (auto-protected): ${ACTIVE_WF_PKG:-unknown}"
echo "Mode: $([ "$DRY_RUN" -eq 1 ] && echo DRY-RUN || ([ "$ASSUME_YES" -eq 1 ] && echo APPLY-ALL || echo INTERACTIVE))"
echo ""

DISABLED_NOW=0
SKIPPED=0

# Read package list cleanly (use fd 3 so interactive `read` works from stdin!)
while IFS='|' read -r pkg desc <&3; do
  pkg="$(echo "$pkg" | xargs)"
  [ -z "$pkg" ] && continue
  [[ "$pkg" == \#* ]] && continue

  if is_protected "$pkg"; then
    echo "[PROTECTED] $pkg — refused by safety guardrails"
    SKIPPED=$((SKIPPED + 1))
    continue
  fi

  if ! is_enabled "$pkg"; then
    echo "[SKIP]      $pkg — not installed or already disabled"
    SKIPPED=$((SKIPPED + 1))
    continue
  fi

  echo "----------------------------------------------------------------"
  echo "Package: $pkg"
  echo "Info   : ${desc:-Standalone package}"

  if [ "$DRY_RUN" -eq 1 ]; then
    echo "[DRY-RUN] Would run: adb shell pm disable-user --user 0 $pkg"
    continue
  fi

  if [ "$ASSUME_YES" -eq 0 ]; then
    read -r -p "Disable? [y=disable / s=skip / q=quit]: " ans
    case "${ans,,}" in
      y|yes) ;;
      q|quit) echo "Stopped by user."; break ;;
      *) echo "Skipped."; SKIPPED=$((SKIPPED + 1)); continue ;;
    esac
  fi

  adb "${ADB_ARGS[@]}" shell pm disable-user --user 0 "$pkg"
  echo "$pkg" >> "$LOG_FILE"
  DISABLED_NOW=$((DISABLED_NOW + 1))
done 3< "$TIER_FILE"

echo ""
echo "Done. Disabled: $DISABLED_NOW · Skipped/Protected: $SKIPPED"
if [ "$DISABLED_NOW" -gt 0 ]; then
  echo "Logged to: $LOG_FILE"
  echo "Rollback anytime: ./rollback.sh --from-log"
fi
