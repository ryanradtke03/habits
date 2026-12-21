#!/bin/zsh
# L9: keeps the free Personal Team install from expiring.
#
# Free provisioning profiles last 7 days. Run daily (see install-reinstall-job.sh); when the cached
# Habits profiles expire within RENEW_DAYS, this moves them aside, rebuilds origin/main with fresh
# ones and installs over the app on the phone, so its data stays. Otherwise it does nothing.
#
# Needs the Mac awake and logged in, and the phone unlocked or recently used on the same Wi-Fi.
# Usage: scripts/reinstall-phone.sh [--force]
set -euo pipefail

DEVICE_ID="${HABITS_DEVICE_ID:-00008130-001C2D243C33803A}"
RENEW_DAYS="${HABITS_RENEW_DAYS:-2}"
REPO="${HABITS_REPO:-$(cd "$(dirname "$0")/.." && pwd)}"
WORK="$HOME/Library/Caches/habits-reinstall"
PROFILES="$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles"
APP_ID_PREFIX="com.ryanradtke.habits"
LOG="$HOME/Library/Logs/habits-reinstall.log"

mkdir -p "$WORK" "$(dirname "$LOG")"
exec >>"$LOG" 2>&1
echo "=== $(date '+%Y-%m-%d %H:%M:%S') ==="

notify() {
    osascript -e "display notification \"$1\" with title \"Habits reinstall\"" >/dev/null 2>&1 || true
}
fail() {
    echo "FAILED: $1"
    notify "Failed: $1. See ~/Library/Logs/habits-reinstall.log"
    exit 1
}

# The cached profiles for the app and its widget, one path per line.
habits_profiles() {
    local file app_id
    for file in "$PROFILES"/*.mobileprovision(N); do
        app_id=$(security cms -D -i "$file" 2>/dev/null \
            | plutil -extract Entitlements.application-identifier raw - -o - 2>/dev/null) || continue
        case "$app_id" in
            *".$APP_ID_PREFIX" | *".$APP_ID_PREFIX.HabitsWidgets") echo "$file" ;;
        esac
    done
}

# Seconds until the first of them expires; 0 when there are none.
seconds_left() {
    local soonest="" file expiry epoch
    while IFS= read -r file; do
        [[ -z "$file" ]] && continue
        expiry=$(security cms -D -i "$file" | plutil -extract ExpirationDate raw - -o -)
        epoch=$(date -j -u -f '%Y-%m-%dT%H:%M:%SZ' "$expiry" +%s)
        if [[ -z "$soonest" || "$epoch" -lt "$soonest" ]]; then soonest=$epoch; fi
    done < <(habits_profiles)
    [[ -z "$soonest" ]] && { echo 0; return; }
    echo $((soonest - $(date +%s)))
}

left=$(seconds_left)
if [[ "${1:-}" != "--force" && "$left" -gt $((RENEW_DAYS * 86400)) ]]; then
    echo "Profiles good for $((left / 3600)) more hours. Nothing to do."
    exit 0
fi

xcrun devicectl list devices 2>/dev/null | grep "$DEVICE_ID" | grep -qE " (available|connected)" \
    || fail "iPhone not reachable (unlock it and keep it on the Mac's Wi-Fi)"

# A clean copy of origin/main, so work in progress in the repo is never built or touched.
git -C "$REPO" fetch --quiet origin main || fail "git fetch"
if [[ ! -d "$WORK/src/.git" ]]; then git clone --quiet "$REPO" "$WORK/src" || fail "git clone"; fi
git -C "$WORK/src" fetch --quiet "$REPO" refs/remotes/origin/main || fail "git fetch into the build copy"
git -C "$WORK/src" checkout --quiet --force --detach FETCH_HEAD
echo "Building $(git -C "$WORK/src" log --oneline -1)"

# Move the old profiles aside so Xcode makes fresh 7-day ones; put them back if the build fails.
aside="$WORK/old-profiles-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$aside"
while IFS= read -r file; do [[ -n "$file" ]] && mv "$file" "$aside/"; done < <(habits_profiles)

if ! xcodebuild build -project "$WORK/src/Habits.xcodeproj" -scheme Habits -configuration Debug \
    -destination 'generic/platform=iOS' -derivedDataPath "$WORK/DerivedData" \
    -allowProvisioningUpdates -quiet; then
    mv "$aside"/*.mobileprovision(N) "$PROFILES/" 2>/dev/null || true
    fail "build"
fi

xcrun devicectl device install app --device "$DEVICE_ID" \
    "$WORK/DerivedData/Build/Products/Debug-iphoneos/Habits.app" || fail "install"

echo "Installed. Profiles now good for $(($(seconds_left) / 3600)) hours."
notify "Reinstalled on the iPhone. Good for another 7 days."
