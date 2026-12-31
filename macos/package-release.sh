#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
bash macos/build-app.sh
app="$PWD/build/InSync.app"
mv build/Syncplay.app "$app"
.venv/bin/pyinstaller --noconfirm --onedir --console --name insync-core \
  --add-data "syncplay/resources:resources" --collect-submodules twisted.plugins \
  syncplayClient.py
# Keep PyInstaller's relative links and _internal tree beside its executable.
ditto dist/insync-core "$app/Contents/Resources/core"
plutil -replace CFBundleName -string InSync "$app/Contents/Info.plist"
codesign --force --deep --sign - "$app"
codesign --verify --deep --strict "$app"
ditto -c -k --sequesterRsrc --keepParent "$app" InSync-arm64.zip
tmp=$(mktemp -d)
ditto -x -k InSync-arm64.zip "$tmp"
cd "$tmp"
codesign --verify --deep --strict InSync.app
InSync.app/Contents/Resources/core/insync-core --help > help.txt
grep -q -- '--no-gui' help.txt
