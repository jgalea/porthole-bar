#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

xcodegen generate
xcodebuild -project Porthole.xcodeproj -scheme Porthole -configuration Release -derivedDataPath build build

APP=build/Build/Products/Release/Porthole.app
mkdir -p ~/Applications
pkill -x Porthole 2>/dev/null || true
rm -rf ~/Applications/Porthole.app
cp -R "$APP" ~/Applications/Porthole.app
echo "installed ~/Applications/Porthole.app"
