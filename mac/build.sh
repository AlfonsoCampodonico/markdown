#!/bin/sh
# Build dist/Limark.app: sh mac/build.sh [LIMEN]
# Needs Xcode's command line tools, and a Limen with `ui.Editor`.
set -e
cd "$(dirname "$0")/.."
limen=${1:-limen}
version=$(sed -n 's/^version *= *"\(.*\)"/\1/p' limen.toml)
app=dist/Limark.app
# the oldest macOS it is tried on
export MACOSX_DEPLOYMENT_TARGET=15.0
mkdir -p _build
rm -rf "$app" _build/Markdown.iconset
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
"$limen" build markdown.lmn -o "$app/Contents/MacOS/limark-notes"
clang -O2 -Wall -fobjc-arc mac/launch.m -framework AppKit -framework UniformTypeIdentifiers -o "$app/Contents/MacOS/Limark"
swift mac/icon.swift _build/Markdown.iconset
iconutil -c icns _build/Markdown.iconset -o "$app/Contents/Resources/Limark.icns"
# the font in it stays under its own license
cp fonts/OFL.md "$app/Contents/Resources/LimenMono-OFL.md"
cat > "$app/Contents/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>Limark</string>
  <key>CFBundleDisplayName</key><string>Limark</string>
  <key>CFBundleIdentifier</key><string>dev.limen.limark</string>
  <key>CFBundleExecutable</key><string>Limark</string>
  <key>CFBundleIconFile</key><string>Limark</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$version</string>
  <key>CFBundleVersion</key><string>$version</string>
  <key>LSMinimumSystemVersion</key><string>15.0</string>
  <key>LSApplicationCategoryType</key><string>public.app-category.productivity</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSDocumentsFolderUsageDescription</key><string>Your notes are in the folder you chose.</string>
  <key>NSDesktopFolderUsageDescription</key><string>Your notes are in the folder you chose.</string>
</dict>
</plist>
P
plutil -lint "$app/Contents/Info.plist"
# no developer certificate: signed for this Mac only
codesign --force --sign - "$app/Contents/MacOS/limark-notes"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
echo "$app"
