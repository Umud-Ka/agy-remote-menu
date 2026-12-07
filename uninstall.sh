#!/bin/bash
set -euo pipefail

APP_NAME="AGyRemoteMenu"
BUNDLE_ID="com.umud.agy-remote-menu"
DEST_APP="/Applications/$APP_NAME.app"
PLIST_PATH="$HOME/Library/LaunchAgents/$BUNDLE_ID.plist"

UID_NUM="$(id -u)"
launchctl bootout "gui/$UID_NUM/$BUNDLE_ID" >/dev/null 2>&1 || true
rm -f "$PLIST_PATH"
pkill -x "$APP_NAME" >/dev/null 2>&1 || true
rm -rf "$DEST_APP"

echo "Uninstalled $APP_NAME and removed LaunchAgent."
