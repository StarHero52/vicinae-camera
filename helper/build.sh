#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
APP="${1:-build/Vicinae Camera.app}"
rm -rf "$APP"; mkdir -p "$APP/Contents/MacOS"
cp Info.plist "$APP/Contents/Info.plist"
swiftc -O -o "$APP/Contents/MacOS/VicinaeCamera" main.swift -framework AVFoundation -framework AppKit
# hardened runtime: blocks DYLD_INSERT_LIBRARIES & co, camera only via entitlement
codesign --force --sign - --options runtime --entitlements camera.entitlements "$APP"
echo "built $APP"
