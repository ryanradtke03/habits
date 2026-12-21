#!/bin/zsh
# Sets up (or with --remove, takes down) the launchd job that runs reinstall-phone.sh every day at
# 10:00, and on the next wake if the Mac was asleep then. The script itself only rebuilds when the
# free profiles are within 2 days of expiring, so in practice it reinstalls about every 5 days.
set -euo pipefail

LABEL="com.ryanradtke.habits.reinstall"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
HERE="$(cd "$(dirname "$0")" && pwd)"
# The job runs its own copy, so it keeps working if this checkout or worktree goes away.
INSTALL_DIR="$HOME/Library/Application Support/habits-reinstall"
SCRIPT="$INSTALL_DIR/reinstall-phone.sh"
# The main checkout (not a worktree), where the script fetches origin/main from.
REPO="$(dirname "$(git -C "$HERE" rev-parse --path-format=absolute --git-common-dir)")"

launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
if [[ "${1:-}" == "--remove" ]]; then
    rm -f "$PLIST" "$SCRIPT"
    echo "Removed $LABEL."
    exit 0
fi

mkdir -p "$(dirname "$PLIST")" "$INSTALL_DIR"
cp "$HERE/reinstall-phone.sh" "$SCRIPT"
chmod +x "$SCRIPT"
cat >"$PLIST" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>Label</key>
	<string>$LABEL</string>
	<key>ProgramArguments</key>
	<array>
		<string>/bin/zsh</string>
		<string>$SCRIPT</string>
	</array>
	<key>EnvironmentVariables</key>
	<dict>
		<key>HABITS_REPO</key>
		<string>$REPO</string>
	</dict>
	<key>StartCalendarInterval</key>
	<dict>
		<key>Hour</key>
		<integer>10</integer>
		<key>Minute</key>
		<integer>0</integer>
	</dict>
</dict>
</plist>
PLIST
launchctl bootstrap "gui/$(id -u)" "$PLIST"
echo "Installed $LABEL: runs a copy of reinstall-phone.sh daily at 10:00, building from $REPO."
echo "Log: ~/Library/Logs/habits-reinstall.log. Run this again after changing the script."
