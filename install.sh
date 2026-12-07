#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_NAME="AGyRemoteMenu"
BUNDLE_ID="com.umud.agy-remote-menu"
SRC_APP="$SCRIPT_DIR/build/$APP_NAME.app"
DEST_APP="/Applications/$APP_NAME.app"
LAUNCH_AGENTS_DIR="$HOME/Library/LaunchAgents"
PLIST_PATH="$LAUNCH_AGENTS_DIR/$BUNDLE_ID.plist"
UID_NUM="$(id -u)"

if [ "${1:-}" != "--skip-build" ]; then
    "$SCRIPT_DIR/build.sh"
fi

# Unregister existing LaunchAgent and stop any running instance before replacing .app
launchctl bootout "gui/$UID_NUM/$BUNDLE_ID" >/dev/null 2>&1 || true
osascript -e "tell application id \"$BUNDLE_ID\" to quit" >/dev/null 2>&1 || true
pkill -x "$APP_NAME" >/dev/null 2>&1 || true
sleep 0.3

# Install .app bundle into /Applications
rm -rf "$DEST_APP"
cp -R "$SRC_APP" "$DEST_APP"

# Configure LaunchAgent for login autostart (KeepAlive=false so Quit actually quits)
mkdir -p "$LAUNCH_AGENTS_DIR"
cat > "$PLIST_PATH" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>$BUNDLE_ID</string>
    <key>ProgramArguments</key>
    <array>
        <string>$DEST_APP/Contents/MacOS/$APP_NAME</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <false/>
    <key>ProcessType</key>
    <string>Interactive</string>
</dict>
</plist>
EOF

launchctl bootstrap "gui/$UID_NUM" "$PLIST_PATH"

echo "Installed to: $DEST_APP"
echo "LaunchAgent enabled: $PLIST_PATH"
