#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_NAME="AGyRemoteMenu"
BUNDLE_ID="com.umud.agy-remote-menu"
ARCH="$(uname -m)"
BUILD_DIR="$SCRIPT_DIR/build"
APP_DIR="$BUILD_DIR/$APP_NAME.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"

if SWIFTC="$(xcrun --sdk macosx --find swiftc 2>/dev/null)" && SDK="$(xcrun --sdk macosx --show-sdk-path 2>/dev/null)"; then
    :
else
    SWIFTC="/Library/Developer/CommandLineTools/usr/bin/swiftc"
    SDK="/Library/Developer/CommandLineTools/SDKs/MacOSX.sdk"
fi

if [ ! -x "$SWIFTC" ]; then
    echo "Error: Swift compiler not found. Install Xcode Command Line Tools (xcode-select --install)." >&2
    exit 1
fi

rm -rf "$APP_DIR"
mkdir -p "$MACOS_DIR"

MODULE_CACHE="${SWIFT_MODULE_CACHE:-/tmp/swift-module-cache}"
mkdir -p "$MODULE_CACHE"

echo "Compiling $APP_NAME ($ARCH, macOS 12.0+)..."
"$SWIFTC" \
    -O \
    -sdk "$SDK" \
    -module-cache-path "$MODULE_CACHE" \
    -target "${ARCH}-apple-macosx12.0" \
    -framework Cocoa \
    "$SCRIPT_DIR/Sources/CowIcon.swift" \
    "$SCRIPT_DIR/Sources/DaemonController.swift" \
    "$SCRIPT_DIR/Sources/AppDelegate.swift" \
    "$SCRIPT_DIR/Sources/main.swift" \
    -o "$MACOS_DIR/$APP_NAME"

cat > "$CONTENTS_DIR/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleDisplayName</key>
    <string>AGy Remote Menu</string>
    <key>CFBundleExecutable</key>
    <string>$APP_NAME</string>
    <key>CFBundleIdentifier</key>
    <string>$BUNDLE_ID</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>AGy Remote Menu</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>12.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
EOF

codesign --force --deep --sign - "$APP_DIR" >/dev/null 2>&1 || true

echo "Built: $APP_DIR"
ls -lh "$MACOS_DIR/$APP_NAME"
