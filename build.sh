#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")"
app="build/Copy Text Content.app"
extension="$app/Contents/PlugIns/CopyTextFinderExtension.appex"
iconset="build/AppIcon.iconset"
target="$(uname -m)-apple-macos13.0"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources/Meows" "$extension/Contents/MacOS" "$iconset" build/module-cache
plutil -lint Info.plist FinderExtension/Info.plist FinderExtension/Entitlements.plist
cp Info.plist "$app/Contents/Info.plist"
cp FinderExtension/Info.plist "$extension/Contents/Info.plist"
rm -f "$app/Contents/Resources/Meow.wav"
cp Resources/Meows/*.wav "$app/Contents/Resources/Meows/"
for points in 16 32 128 256 512; do
    sips -z "$points" "$points" Resources/AppIcon-macOS.png \
        --out "$iconset/icon_${points}x${points}.png" >/dev/null
    pixels=$((points * 2))
    sips -z "$pixels" "$pixels" Resources/AppIcon-macOS.png \
        --out "$iconset/icon_${points}x${points}@2x.png" >/dev/null
done
iconutil --convert icns --output "$app/Contents/Resources/AppIcon.icns" "$iconset"
xcrun swiftc -target "$target" \
    -module-cache-path build/module-cache \
    -o "$app/Contents/MacOS/CopyTextContent" Sources/*.swift
xcrun swiftc -target "$target" \
    -module-cache-path build/module-cache \
    -application-extension -parse-as-library \
    -Xlinker -e -Xlinker _NSExtensionMain \
    -o "$extension/Contents/MacOS/CopyTextFinderExtension" FinderExtension/FinderExtension.swift
codesign --force --sign - --entitlements FinderExtension/Entitlements.plist "$extension"
codesign --force --sign - "$app"
printf 'Built %s\n' "$app"
