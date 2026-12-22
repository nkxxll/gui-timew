#!/bin/sh
set -eu
cd "$(dirname "$0")"
app=.build/TimeBar.app/Contents
mkdir -p "$app/MacOS" "$app/Resources"
cp Resources/TimeBar.icns "$app/Resources/"
swiftc -parse-as-library -module-cache-path .build/modules Sources/*.swift -o "$app/MacOS/TimeBar"
cat > "$app/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key><string>TimeBar</string>
    <key>CFBundleIconFile</key><string>TimeBar.icns</string>
    <key>CFBundleIdentifier</key><string>local.gui-timew.TimeBar</string>
    <key>CFBundleName</key><string>TimeBar</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleVersion</key><string>1</string>
    <key>LSUIElement</key><true/>
</dict>
</plist>
PLIST
codesign --force --sign - .build/TimeBar.app
