#!/bin/zsh
set -eu
cd "$(dirname "$0")"
target="$PWD/build/内屏流光 3.app"
mkdir -p "$target/Contents/MacOS" "$target/Contents/Resources"
xcrun swiftc -O -swift-version 5 -target arm64-apple-macos14.4 -module-name InnerGlowApp Sources/*.swift -o "$target/Contents/MacOS/InnerGlow3"
cp Info.plist "$target/Contents/"
cp -R Resources/{AppIcon.icns,zh-Hans.lproj,en.lproj} "$target/Contents/Resources/"
/usr/bin/codesign --force --sign - --timestamp=none "$target"
/usr/bin/codesign --verify --strict --deep "$target"
echo "$target"
