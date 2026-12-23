#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MACOS_DIR="$ROOT_DIR/apps/macos"
cd "$ROOT_DIR"

APP_NAME="NotchThing"
BIN_NAME="NotchThing"
DISPLAY_NAME="NotchThing"
BUNDLE_ID="${BUNDLE_ID:-com.notchthing.app}"
VERSION="${VERSION:-1.0.0}"
BUILD_NUMBER="${BUILD_NUMBER:-$VERSION}"
ARCH="${ARCH:-arm64}"

if [[ "$BUILD_NUMBER" != "$VERSION" && "${ALLOW_MISMATCHED_BUILD_NUMBER:-0}" != "1" ]]; then
  echo "FAIL: BUILD_NUMBER ($BUILD_NUMBER) must match VERSION ($VERSION) for Sparkle appcast comparison."
  echo "      Pass ALLOW_MISMATCHED_BUILD_NUMBER=1 only if you intentionally override CFBundleVersion."
  exit 1
fi

DIST_DIR="${DIST_DIR:-$ROOT_DIR/dist}"
APP_BUNDLE="$DIST_DIR/${APP_NAME}.app"
DMG_STAGE="$DIST_DIR/dmg-stage"
DMG_PATH="$DIST_DIR/${APP_NAME}-${VERSION}-${ARCH}.dmg"

echo "==> [1/5] Building release binary (${ARCH})..."
(cd "$MACOS_DIR" && swift build -c release --arch "$ARCH")
BIN_PATH="$(cd "$MACOS_DIR" && swift build -c release --arch "$ARCH" --show-bin-path)/${BIN_NAME}"
if [[ ! -f "$BIN_PATH" ]]; then
  echo "FAIL: Release binary not found at $BIN_PATH"
  exit 1
fi

echo "==> [2/5] Copying AppIcon.icns from assets/AppIcon.icns..."
rm -rf "$APP_BUNDLE" "$DMG_STAGE" "$DMG_PATH"
mkdir -p "$APP_BUNDLE/Contents/MacOS" "$APP_BUNDLE/Contents/Resources"
if [[ ! -f "$ROOT_DIR/assets/AppIcon.icns" ]]; then
  echo "FAIL: assets/AppIcon.icns not found"
  exit 1
fi
cp "$ROOT_DIR/assets/AppIcon.icns" "$APP_BUNDLE/Contents/Resources/AppIcon.icns"
# Alternate tiles for Settings › Appearance › App Icon (AppIconManager); Paper is AppIcon.icns.
cp "$ROOT_DIR"/assets/app-icons/*.icns "$APP_BUNDLE/Contents/Resources/"

echo "==> [3/5] Assembling ${APP_NAME}.app bundle..."
cp "$BIN_PATH" "$APP_BUNDLE/Contents/MacOS/${APP_NAME}"
chmod +x "$APP_BUNDLE/Contents/MacOS/${APP_NAME}"
printf 'APPL????' > "$APP_BUNDLE/Contents/PkgInfo"
mkdir -p "$APP_BUNDLE/Contents/Resources/plugins"
cp -R "$ROOT_DIR/plugins/"* "$APP_BUNDLE/Contents/Resources/plugins/"

# Paid styles (docs/styles.md). They live outside the repository, and ship only when there is a shop to buy them from.
STYLES_DIR="${STYLES_DIR:-$ROOT_DIR/private/styles}"
SHOP_KEYS=""
if [[ -n "${POLAR_CHECKOUT_URL:-}" ]]; then
  for name in POLAR_ORGANIZATION_ID POLAR_BENEFIT_ID; do
    if [[ -z "${!name:-}" ]]; then echo "FAIL: POLAR_CHECKOUT_URL is set but $name is missing."; exit 1; fi
    if ! [[ "${!name}" =~ ^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$ ]]; then echo "FAIL: $name is not a Polar ID."; exit 1; fi
  done
  if ! compgen -G "$STYLES_DIR/*.json" >/dev/null; then
    echo "FAIL: This build sells styles, but there are none in $STYLES_DIR."
    exit 1
  fi
  mkdir -p "$APP_BUNDLE/Contents/Resources/styles"
  cp "$STYLES_DIR"/*.json "$STYLES_DIR"/*.jpg "$APP_BUNDLE/Contents/Resources/styles/"
  SHOP_KEYS="    <key>NTPolarOrganizationID</key>
    <string>${POLAR_ORGANIZATION_ID}</string>
    <key>NTPolarBenefitID</key>
    <string>${POLAR_BENEFIT_ID}</string>
    <key>NTPolarCheckoutURL</key>
    <string>$(printf '%s' "$POLAR_CHECKOUT_URL" | sed 's/&/\&amp;/g')</string>"
  if [[ "${POLAR_SANDBOX:-0}" == "1" ]]; then
    SHOP_KEYS+=$'\n    <key>NTPolarSandbox</key>\n    <true/>'
  fi
  echo "    Paid styles: $(ls "$STYLES_DIR"/*.json | wc -l | tr -d ' ') included."
else
  echo "    NOTE: POLAR_CHECKOUT_URL is not set, so this build has no paid styles and no way to buy them."
fi

SPARKLE_FW="$MACOS_DIR/.build/artifacts/sparkle/Sparkle/Sparkle.xcframework/macos-arm64_x86_64/Sparkle.framework"
if [[ -d "$SPARKLE_FW" ]]; then
  mkdir -p "$APP_BUNDLE/Contents/Frameworks"
  cp -R "$SPARKLE_FW" "$APP_BUNDLE/Contents/Frameworks/"
  install_name_tool -add_rpath "@executable_path/../Frameworks" "$APP_BUNDLE/Contents/MacOS/${APP_NAME}" 2>/dev/null || true
fi

SU_FEED_URL="${SU_FEED_URL:-https://raw.githubusercontent.com/jamesng-minhkhoi/notchthing/main/apps/web/public/appcast.xml}"
SU_PUBLIC_ED_KEY="${SU_PUBLIC_ED_KEY:-k/Xve9Dra6USyXWy/xYhViFWE+WfH54/SvJvDGWkvus=}"

cat > "$APP_BUNDLE/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleDisplayName</key>
    <string>${DISPLAY_NAME}</string>
    <key>CFBundleExecutable</key>
    <string>${APP_NAME}</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>${BUNDLE_ID}</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>${APP_NAME}</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>${VERSION}</string>
    <key>CFBundleVersion</key>
    <string>${BUILD_NUMBER}</string>
    <key>LSApplicationCategoryType</key>
    <string>public.app-category.music</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.2</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSAppleEventsUsageDescription</key>
    <string>NotchThing uses Apple Events to sync your Quick Notes with the built-in macOS Notes app.</string>
    <key>SUFeedURL</key>
    <string>${SU_FEED_URL}</string>
    <key>SUPublicEDKey</key>
    <string>${SU_PUBLIC_ED_KEY}</string>
    <key>SUEnableAutomaticChecks</key>
    <true/>
${SHOP_KEYS}
    <key>CFBundleURLTypes</key>
    <array>
        <dict>
            <key>CFBundleURLName</key>
            <string>NotchThing Deep Links</string>
            <key>CFBundleURLSchemes</key>
            <array>
                <string>notchthing</string>
            </array>
        </dict>
    </array>
    <key>CFBundleDocumentTypes</key>
    <array>
        <dict>
            <key>CFBundleTypeName</key>
            <string>Audio File</string>
            <key>CFBundleTypeRole</key>
            <string>Viewer</string>
            <key>LSHandlerRank</key>
            <string>Alternate</string>
            <key>LSItemContentTypes</key>
            <array>
                <string>public.audio</string>
            </array>
        </dict>
        <dict>
            <key>CFBundleTypeName</key>
            <string>NotchThing Style</string>
            <key>CFBundleTypeRole</key>
            <string>Editor</string>
            <key>LSHandlerRank</key>
            <string>Owner</string>
            <key>LSItemContentTypes</key>
            <array>
                <string>com.notchthing.style</string>
            </array>
        </dict>
    </array>
    <key>UTExportedTypeDeclarations</key>
    <array>
        <dict>
            <key>UTTypeIdentifier</key>
            <string>com.notchthing.style</string>
            <key>UTTypeDescription</key>
            <string>NotchThing Style</string>
            <key>UTTypeConformsTo</key>
            <array>
                <string>public.data</string>
            </array>
            <key>UTTypeTagSpecification</key>
            <dict>
                <key>public.filename-extension</key>
                <array>
                    <string>notchstyle</string>
                </array>
            </dict>
        </dict>
    </array>
</dict>
</plist>
EOF

echo "==> [4/5] Signing ${APP_NAME}.app..."
if [[ -z "${SIGNING_IDENTITY:-}" ]]; then
  AUTO_ID="$(security find-identity -v -p codesigning | grep "Developer ID Application" | head -n 1 | sed -E 's/.*"([^"]+)".*/\1/' || true)"
  if [[ -n "$AUTO_ID" ]]; then
    SIGNING_IDENTITY="$AUTO_ID"
    echo "    Auto-detected signing identity: $SIGNING_IDENTITY"
  fi
fi

if [[ -n "${SIGNING_IDENTITY:-}" ]]; then
  codesign --force --deep --options runtime --timestamp --sign "$SIGNING_IDENTITY" "$APP_BUNDLE"
else
  echo "    (No Developer ID Application certificate found — falling back to ad-hoc signing)"
  codesign --force --deep --sign - "$APP_BUNDLE"
fi
codesign --verify --deep --strict "$APP_BUNDLE"

echo "==> [5/5] Packaging drag-to-Applications DMG..."
mkdir -p "$DMG_STAGE"
cp -R "$APP_BUNDLE" "$DMG_STAGE/"
ln -s /Applications "$DMG_STAGE/Applications"
hdiutil create -volname "$DISPLAY_NAME" -srcfolder "$DMG_STAGE" -ov -format UDZO "$DMG_PATH" >/dev/null
rm -rf "$DMG_STAGE"

if [[ -n "${SIGNING_IDENTITY:-}" ]]; then
  codesign --force --timestamp --sign "$SIGNING_IDENTITY" "$DMG_PATH"
fi

if [[ -n "${SIGNING_IDENTITY:-}" && -n "${NOTARY_PROFILE:-}" ]]; then
  echo "==> Submitting DMG for Apple notarization (profile: ${NOTARY_PROFILE})..."
  xcrun notarytool submit "$DMG_PATH" --keychain-profile "$NOTARY_PROFILE" --wait
  echo "==> Stapling notarization ticket..."
  xcrun stapler staple "$DMG_PATH"
  xcrun stapler validate "$DMG_PATH"
  echo "==> Verifying Gatekeeper acceptance (spctl)..."
  spctl -a -t open --context context:primary-signature -v "$DMG_PATH"
fi

echo ""
echo "PASS: Release artifacts ready:"
echo "  App: $APP_BUNDLE"
echo "  DMG: $DMG_PATH"
echo "  Install locally: cp -R \"$APP_BUNDLE\" /Applications/"
