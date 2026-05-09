#!/bin/bash
set -e

APP="MyIPWidget.app"
BINARY="$APP/Contents/MacOS/MyIPWidget"

echo "Building MyIPWidget..."
swiftc Sources/main.swift -o MyIPWidget -framework Cocoa -framework SwiftUI
mkdir -p "$APP/Contents/MacOS"
mv MyIPWidget "$BINARY"
cp Info.plist "$APP/Contents/"
echo "Done → $APP"
