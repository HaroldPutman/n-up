#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
SRC="$ROOT/n-up"
BUILD="$ROOT/build"
APP="$BUILD/n-up.app"
BINARY="$APP/Contents/MacOS/n-up"
RESOURCES="$APP/Contents/Resources"

mkdir -p "$BUILD"
"$ROOT/scripts/build-icons.sh"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$RESOURCES"

swiftc \
  "$SRC/NUpLayout.swift" \
  "$SRC/NUpProcessor.swift" \
  "$SRC/ContentView.swift" \
  "$SRC/NUpApp.swift" \
  -parse-as-library \
  -o "$BINARY" \
  -framework SwiftUI \
  -framework AppKit \
  -framework PDFKit \
  -framework UniformTypeIdentifiers

cp "$SRC/Info.plist" "$APP/Contents/Info.plist"
cp "$SRC/AppIcon.icns" "$RESOURCES/AppIcon.icns"

if command -v xcrun >/dev/null 2>&1 && xcrun --find actool >/dev/null 2>&1; then
  xcrun actool "$ROOT/AppIcon.icon" \
    --compile "$RESOURCES" \
    --app-icon AppIcon \
    --include-all-app-icons \
    --enable-on-demand-resources NO \
    --development-region en \
    --target-device mac \
    --platform macosx \
    --minimum-deployment-target 13.0 \
    --output-partial-info-plist /dev/null
  echo "Compiled Tahoe AppIcon.icon to Assets.car"
fi

echo "Built $APP"
