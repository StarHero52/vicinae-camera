#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
APP="${1:-build/Vicinae Camera.app}"
rm -rf "$APP"; mkdir -p "$APP/Contents/MacOS"
cp Info.plist "$APP/Contents/Info.plist"
swiftc -O -o "$APP/Contents/MacOS/VicinaeCamera" main.swift -framework AVFoundation -framework AppKit
codesign --force --sign - "$APP"
echo "built $APP"
