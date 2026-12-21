#!/bin/zsh
# Sets up (or with --remove, takes down) the launchd job that runs reinstall-phone.sh every day at
# 10:00, and on the next wake if the Mac was asleep then. The script itself only rebuilds when the
# free profiles are within 2 days of expiring, so in practice it reinstalls about every 5 days.
set -euo pipefail

LABEL="com.ryanradtke.habits.reinstall"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
SCRIPT="$(cd "$(dirname "$0")" && pwd)/reinstall-phone.sh"

launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
if [[ "${1:-}" == "--remove" ]]; then
    rm -f "$PLIST"
    echo "Removed $LABEL."
    exit 0
fi

mkdir -p "$(dirname "$PLIST")"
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
echo "Installed $LABEL: runs $SCRIPT daily at 10:00. Log: ~/Library/Logs/habits-reinstall.log"
