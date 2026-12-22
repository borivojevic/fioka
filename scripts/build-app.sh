#!/bin/bash
# Builds build/Fioka.app. Signed ad hoc: fine on this Mac, not for giving to others (see ROADMAP.md, Milestone 5).
set -euo pipefail
cd "$(dirname "$0")/.."

swift build -c release --product Fioka
binary="$(swift build -c release --show-bin-path)/Fioka"

app=build/Fioka.app
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$binary" "$app/Contents/MacOS/Fioka"
cp Resources/Info.plist "$app/Contents/Info.plist"

icons="$(mktemp -d)/AppIcon.iconset"
mkdir -p "$icons"
for size in 16 32 128 256 512; do
  sips -z $size $size Resources/AppIcon.png --out "$icons/icon_${size}x${size}.png" >/dev/null
  sips -z $((size * 2)) $((size * 2)) Resources/AppIcon.png --out "$icons/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$icons" -o "$app/Contents/Resources/AppIcon.icns"

codesign --force --sign - "$app"
echo "Built $app"
