#!/usr/bin/env bash
# Builds the App Store edition for trying out on this Mac. It has its own ID, data and MCP port, so it can sit
# next to the installed app without touching its library, settings or links. Not for uploading.
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export NT_APPSTORE=1
# Built from a copy: this edition has no updater, and building in place would rewrite Package.resolved.
WORK="${WORK:-$ROOT_DIR/dist/appstore-build}"
OUT="${OUT:-$ROOT_DIR/dist/appstore}"
mkdir -p "$WORK" "$OUT"
rsync -a --delete --exclude .build "$ROOT_DIR/apps/macos" "$WORK/"
cd "$WORK/macos"
swift build -c release --arch arm64
APP="$OUT/NotchThing Store Test.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$(swift build -c release --arch arm64 --show-bin-path)/NotchThing" "$APP/Contents/MacOS/NotchThing"
cp "$ROOT_DIR/assets/AppIcon.icns" "$ROOT_DIR"/assets/app-icons/*.icns "$APP/Contents/Resources/"
cp -R "$ROOT_DIR/plugins" "$APP/Contents/Resources/plugins"
VERSION="${VERSION:-$(sed -nE 's/.*LATEST_VERSION = "([^"]+)".*/\1/p' "$ROOT_DIR/apps/web/src/lib/constants.ts")}"
cat > "$APP/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleIdentifier</key><string>com.notchthing.app.storetest</string>
    <key>CFBundleName</key><string>NotchThing Store Test</string>
    <key>CFBundleExecutable</key><string>NotchThing</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>${VERSION}</string>
    <key>CFBundleVersion</key><string>${VERSION}</string>
    <key>LSMinimumSystemVersion</key><string>14.2</string>
    <key>LSUIElement</key><true/>
    <key>NSHighResolutionCapable</key><true/>
    <key>NTMCPPort</key><integer>41921</integer>
    <key>NSAppleEventsUsageDescription</key><string>NotchThing shows and controls what plays in Music and Spotify, and keeps Quick Notes in step with Notes.</string>
    <key>CFBundleDocumentTypes</key>
    <array><dict>
        <key>CFBundleTypeName</key><string>Audio File</string>
        <key>CFBundleTypeRole</key><string>Viewer</string>
        <key>LSHandlerRank</key><string>None</string>
        <key>LSItemContentTypes</key><array><string>public.audio</string></array>
    </dict></array>
</dict>
</plist>
EOF
IDENTITY="${SIGNING_IDENTITY:-$(security find-identity -v -p codesigning | sed -nE 's/.*"(Developer ID Application[^"]*)".*/\1/p' | head -1)}"
codesign --force --options runtime --entitlements "$ROOT_DIR/apps/macos/AppStore.entitlements" --sign "${IDENTITY:--}" "$APP"
codesign --verify --strict "$APP"
echo "PASS: $APP"
