#!/usr/bin/env bash
# The App Store edition.
#   scripts/appstore.sh test     An app to try on this Mac. Its own ID, data and MCP port, so it can sit next to the
#                                installed app, and a shop that charges nothing.
#   scripts/appstore.sh upload   The signed package for App Store Connect. Xcode, signed in to the team below, makes
#                                the app ID, certificates and profile when they're missing. It never uploads by itself.
# Ready-made styles come from STYLES_DIR (default: private/styles).
set -euo pipefail
MODE="${1:-}"
[[ "$MODE" == "test" || "$MODE" == "upload" ]] || { sed -n '2,8p' "$0"; exit 2; }
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
STYLES_DIR="${STYLES_DIR:-$ROOT_DIR/private/styles}"
OUT="${OUT:-$ROOT_DIR/dist/appstore}"
# Built from a copy: this edition has no updater, and building in place would rewrite Package.resolved.
WORK="${WORK:-$ROOT_DIR/dist/appstore-build}/$MODE"
VERSION="${VERSION:-$(sed -nE 's/.*LATEST_VERSION = "([^"]+)".*/\1/p' "$ROOT_DIR/apps/web/src/lib/constants.ts")}"
BUILD_NUMBER="${BUILD_NUMBER:-$VERSION}"
fail() { echo "FAIL: $*" >&2; exit 1; }
identity() { security find-identity -v ${2:-} | sed -nE "s/.*\"(($1): [^\"]*)\".*/\1/p" | head -1; }

[[ -n "$VERSION" ]] || fail "No version found."
compgen -G "$STYLES_DIR/*.json" >/dev/null || fail "This edition sells styles, but there are none in $STYLES_DIR."
export NT_APPSTORE=1
unset NT_TESTSHOP
if [[ "$MODE" == "test" ]]; then
  export NT_TESTSHOP=1
  BUNDLE_ID="com.notchthing.app.storetest"; NAME="NotchThing Store Test"
  SIGNER="${SIGNING_IDENTITY:-$(identity 'Developer ID Application' '-p codesigning')}"; SIGNER="${SIGNER:--}"
else
  BUNDLE_ID="com.notchthing.app"; NAME="NotchThing"
  TEAM_ID="${TEAM_ID:-AL9W4G34UW}"
  SIGNER="-" # Xcode signs it again, with the App Store certificate, when it makes the package.
fi

mkdir -p "$WORK" "$OUT"
rsync -a --delete --exclude .build "$ROOT_DIR/apps/macos" "$WORK/"
cd "$WORK/macos"
swift build -c release --arch arm64
APP="$OUT/$NAME.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources/styles"
cp "$(swift build -c release --arch arm64 --show-bin-path)/NotchThing" "$APP/Contents/MacOS/NotchThing"
cp "$ROOT_DIR/assets/AppIcon.icns" "$ROOT_DIR"/assets/app-icons/*.icns "$ROOT_DIR/apps/macos/PrivacyInfo.xcprivacy" "$APP/Contents/Resources/"
cp -R "$ROOT_DIR/plugins" "$APP/Contents/Resources/plugins"
cp "$STYLES_DIR"/*.json "$STYLES_DIR"/*.jpg "$APP/Contents/Resources/styles/"

PLIST="$APP/Contents/Info.plist"
XCODE_BUILD="$(xcodebuild -version | sed -nE 's/^Build version (.*)/\1/p')"
cat > "$PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key><string>en</string>
    <key>CFBundleIdentifier</key><string>${BUNDLE_ID}</string>
    <key>CFBundleName</key><string>${NAME}</string>
    <key>CFBundleDisplayName</key><string>${NAME}</string>
    <key>CFBundleExecutable</key><string>NotchThing</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>${VERSION}</string>
    <key>CFBundleVersion</key><string>${BUILD_NUMBER}</string>
    <key>CFBundleSupportedPlatforms</key><array><string>MacOSX</string></array>
    <key>DTPlatformName</key><string>macosx</string>
    <key>DTSDKName</key><string>macosx$(xcrun --sdk macosx --show-sdk-version)</string>
    <key>DTSDKBuild</key><string>$(xcrun --sdk macosx --show-sdk-build-version)</string>
    <key>DTXcodeBuild</key><string>${XCODE_BUILD}</string>
    <key>LSApplicationCategoryType</key><string>public.app-category.productivity</string>
    <key>LSMinimumSystemVersion</key><string>14.2</string>
    <key>LSUIElement</key><true/>
    <key>NSHighResolutionCapable</key><true/>
    <key>ITSAppUsesNonExemptEncryption</key><false/>
    <key>NSAppleEventsUsageDescription</key><string>NotchThing shows and controls what plays in Music and Spotify, and keeps Quick Notes in step with Notes.</string>
</dict>
</plist>
EOF
if [[ "$MODE" == "test" ]]; then
  # No links or file types of its own, or it would take them from the installed app.
  plutil -insert NTMCPPort -integer 41921 "$PLIST"
else
  plutil -insert CFBundleURLTypes -json '[{"CFBundleURLName":"NotchThing Links","CFBundleURLSchemes":["notchthing"]}]' "$PLIST"
  plutil -insert CFBundleDocumentTypes -json '[
    {"CFBundleTypeName":"Audio File","CFBundleTypeRole":"Viewer","LSHandlerRank":"Alternate","LSItemContentTypes":["public.audio"]},
    {"CFBundleTypeName":"NotchThing Style","CFBundleTypeRole":"Editor","LSHandlerRank":"Owner","LSItemContentTypes":["com.notchthing.style"]}]' "$PLIST"
  plutil -insert UTExportedTypeDeclarations -json '[{"UTTypeIdentifier":"com.notchthing.style","UTTypeDescription":"NotchThing Style","UTTypeConformsTo":["public.json"],"UTTypeTagSpecification":{"public.filename-extension":["notchstyle"]}}]' "$PLIST"
fi
plutil -lint "$PLIST" >/dev/null

# Nothing Apple's rules forbid may be left in the program. Swift hides texts of 15 letters or fewer from this search.
WORDS="$(strings -a "$APP/Contents/MacOS/NotchThing")"
for word in polar.sh "license key" SPUStandardUpdater ytp-ad-skip doubleclick googlesyndication; do
  if grep -qiF -- "$word" <<<"$WORDS"; then fail "The App Store edition still contains “${word}”."; fi
done
HAS_TEST_SHOP=no
if grep -qF "test shop: nothing is charged" <<<"$WORDS"; then HAS_TEST_SHOP=yes; fi
[[ "$MODE" == "test" || "$HAS_TEST_SHOP" == "no" ]] || fail "The test shop is in this build."
[[ "$MODE" == "upload" || "$HAS_TEST_SHOP" == "yes" ]] || fail "The test build has no test shop, so this check can't be trusted."

ENTITLEMENTS="$WORK/entitlements.plist"
cp "$ROOT_DIR/apps/macos/AppStore.entitlements" "$ENTITLEMENTS"
xattr -cr "$APP"
codesign --force --options runtime --entitlements "$ENTITLEMENTS" --sign "$SIGNER" "$APP"
codesign --verify --strict "$APP"
if [[ "$MODE" == "test" ]]; then echo "PASS: $APP"; exit 0; fi

ARCHIVE="$WORK/NotchThing.xcarchive"
rm -rf "$ARCHIVE" "$WORK/export"
mkdir -p "$ARCHIVE/Products/Applications"
cp -R "$APP" "$ARCHIVE/Products/Applications/"
plutil -create xml1 "$ARCHIVE/Info.plist"
plutil -insert ArchiveVersion -integer 2 "$ARCHIVE/Info.plist"
plutil -insert Name -string NotchThing "$ARCHIVE/Info.plist"
plutil -insert SchemeName -string NotchThing "$ARCHIVE/Info.plist"
plutil -insert CreationDate -date "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$ARCHIVE/Info.plist"
plutil -insert ApplicationProperties -json "{\"ApplicationPath\":\"Applications/$NAME.app\",\"Architectures\":[\"arm64\"],\"CFBundleIdentifier\":\"$BUNDLE_ID\",\"CFBundleShortVersionString\":\"$VERSION\",\"CFBundleVersion\":\"$BUILD_NUMBER\",\"SigningIdentity\":\"\",\"Team\":\"$TEAM_ID\"}" "$ARCHIVE/Info.plist"
EXPORT="$WORK/export.plist"
plutil -create xml1 "$EXPORT"
plutil -insert method -string app-store-connect "$EXPORT"
plutil -insert destination -string export "$EXPORT"
plutil -insert signingStyle -string automatic "$EXPORT"
plutil -insert teamID -string "$TEAM_ID" "$EXPORT"
plutil -insert manageAppVersionAndBuildNumber -bool false "$EXPORT"
xcodebuild -exportArchive -archivePath "$ARCHIVE" -exportPath "$WORK/export" -exportOptionsPlist "$EXPORT" -allowProvisioningUpdates

PKG="$OUT/NotchThing-$VERSION-appstore.pkg"
cp "$WORK/export"/*.pkg "$PKG"
pkgutil --check-signature "$PKG" >/dev/null
echo "PASS: $PKG"
echo "Not uploaded. Open it in Transporter to send it to App Store Connect."
