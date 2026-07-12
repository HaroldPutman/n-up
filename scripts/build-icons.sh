#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ASSETSET="$ROOT/n-up/Assets.xcassets/AppIcon.appiconset"
ICONSET="$ROOT/build/icon.iconset"
TAHOE_ICON="$ROOT/AppIcon.icon"
ICNS="$ROOT/n-up/AppIcon.icns"
SRC_1024="$ASSETSET/icon_1024x1024.png"

mkdir -p "$ASSETSET" "$ICONSET" "$TAHOE_ICON/Assets"

swift "$ROOT/scripts/generate-icon.swift" "$SRC_1024"
cp "$SRC_1024" "$TAHOE_ICON/Assets/grid.png"

for spec in \
  "16:icon_16x16.png" \
  "32:icon_16x16@2x.png" \
  "32:icon_32x32.png" \
  "64:icon_32x32@2x.png" \
  "128:icon_128x128.png" \
  "256:icon_128x128@2x.png" \
  "256:icon_256x256.png" \
  "512:icon_256x256@2x.png" \
  "512:icon_512x512.png" \
  "1024:icon_512x512@2x.png"; do
  size="${spec%%:*}"
  name="${spec##*:}"
  sips -z "$size" "$size" "$SRC_1024" --out "$ICONSET/$name" >/dev/null
  cp "$ICONSET/$name" "$ASSETSET/$name"
done

cp "$ASSETSET/Contents.json" "$ICONSET/Contents.json"
iconutil -c icns "$ICONSET" -o "$ICNS"

echo "Built $ICNS"
echo "Updated $TAHOE_ICON"
