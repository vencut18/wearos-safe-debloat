# Wear OS Safe Debloat & Battery Audit

A safe, reversible, **zero-uninstall** ADB toolkit to audit and declutter Samsung Galaxy Watch / Wear OS smartwatches for better battery life and smoother performance.

> **Compatibility:** Built and tested on **Samsung Galaxy Watch 4 Classic LTE (Android 16 / One UI 8.0 Watch)**.
> - **Galaxy Watch 4 / 5 / 6 / 7 / Ultra:** Works out of the box — most Samsung package names are shared, and the scripts automatically skip any package not present on your watch.
> - **Other Wear OS watches (Pixel Watch, TicWatch, OnePlus Watch):** Safe to run — Samsung-specific packages are skipped automatically, and generic Wear OS items (like retail demo loop) still apply.
> - **Not supported:** Apple Watch, Garmin, or older Tizen watches (Galaxy Watch 3 and earlier).

## Core Safety Rules
1. **Read-only audit first** (`./audit.sh` modifies nothing).
2. **Never uses `pm uninstall` on system apps** — only `pm disable-user --user 0`, keeping **OTA firmware updates 100% safe** and making every change instantly reversible.
3. **Never touches protected systems** (see `packages/protected.txt`):
   - Samsung Health, Health Monitor (ECG/BP), Health Platform/Services, biometric sensors
   - Phone sync, Galaxy Wearable, Bluetooth, Wi-Fi, LTE/eSIM/IMS, calls, SMS, notifications
   - Official OTA/FOTA updates, Google Play Services, Play Store, Galaxy Store
   - Samsung Wallet / Google Wallet, Find My Watch (`SmartThingsFind`), Emergency SOS
   - Core System UI, watch face engines, and your **currently active watch face** (auto-detected & protected)

## Quick Start

### 1. Enable Wireless Debugging on the Watch
1. **Settings → About watch → Software information** → tap **Software version** 7 times.
2. **Settings → Developer options → ADB debugging** → ON.
3. **Settings → Developer options → Wireless debugging** → ON.
4. First time only: tap **Pair new device**, then on your PC run:
   ```bash
   adb pair <WATCH_IP>:<PAIRING_PORT> <6_DIGIT_CODE>
   adb connect <WATCH_IP>:<CONNECT_PORT>
   ```

### 2. Phase 1 — Read-Only Audit
```bash
./audit.sh
```
Captures enabled packages, already-disabled packages, active watch face, default assistant, battery state, and top wakeup alarms/wakelocks into `./audit_logs/` *(ignored by git)*.

### 3. Phase 2 — Safe Interactive Debloat
```bash
# Preview what would happen (no changes)
./debloat.sh --tier1 --dry-run

# Walk through Tier 1 one-by-one (recommended: press y=disable, s=skip, q=quit)
./debloat.sh --tier1

# Apply all Tier 1 packages at once
./debloat.sh --tier1 --yes

# Walk through Tier 2 optional standalone apps one-by-one
./debloat.sh --tier2
```
Every disabled package is logged in `./audit_logs/last_disabled.txt`.

### 4. Optional `0.5×` Animation Speed Boost
Makes swipes, bezel scrolls, and app launches feel noticeably snappier with zero battery cost:
```bash
./scripts/speed-tweak.sh fast     # 0.5x window / transition / animator scale
./scripts/speed-tweak.sh default  # restore stock 1.0x
```

### 5. Full Rollback Anytime
```bash
# Restore only what your last debloat run disabled
./rollback.sh --from-log

# Or re-enable every package listed in Tier 1 (or Tier 2)
./rollback.sh --tier1
./rollback.sh --tier2
```

## Package Lists
- [`packages/tier1-safe-bloat.txt`](packages/tier1-safe-bloat.txt) — Safe standalone bloat (Bixby, Customization Service telemetry, DiagMonAgent, DQAgent, retail demo loop, factory test helper, unused novelty watch faces)
- [`packages/tier2-optional.txt`](packages/tier2-optional.txt) — Optional utilities (only disable if you confirm you don't use them: Camera/Media Controller, Voice Recorder, Reminder, Gallery, Video Player, Music Transfer, Compass, Timer, etc.)
- [`packages/protected.txt`](packages/protected.txt) — Hard-protected categories never modified by these scripts

## After You're Done
Turn **Wireless debugging** (and **ADB debugging**) **OFF** on your watch to save battery.
