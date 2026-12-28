#!/bin/bash
# Build a local SwiftUI app that uses this checkout's Python environment.
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ ! -x .venv/bin/python ]]; then
    echo "Complete the Python setup in README.md first." >&2
    exit 1
fi

version=$(.venv/bin/python -c 'from syncplay import version; print(version)')
app=build/Syncplay.app
contents="$app/Contents"
mkdir -p "$contents/MacOS" "$contents/Resources"
swiftc -O -whole-module-optimization -swift-version 6 -module-name SyncplayMac \
    -parse-as-library -sdk "$(xcrun --show-sdk-path)" -target "$(uname -m)-apple-macosx26.0" \
    "$PWD"/macos/SyncplayMac/Sources/SyncplayMac/*.swift -o "$contents/MacOS/Syncplay"
cp syncplay/resources/icon.icns "$contents/Resources/icon.icns"
cat > "$contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0">
<dict>
    <key>CFBundleIdentifier</key><string>pl.syncplay.SyncplayMac</string>
    <key>CFBundleName</key><string>Syncplay</string>
    <key>CFBundleExecutable</key><string>Syncplay</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleIconFile</key><string>icon</string>
    <key>CFBundleShortVersionString</key><string>$version</string>
    <key>CFBundleVersion</key><string>$version</string>
    <key>LSMinimumSystemVersion</key><string>26.0</string>
    <key>NSPrincipalClass</key><string>NSApplication</string>
</dict>
</plist>
PLIST
plutil -lint "$contents/Info.plist"
codesign --force --sign - "$app"
codesign --verify --strict --verbose "$app"
echo "Built $app for this checkout."
