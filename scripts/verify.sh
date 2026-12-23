#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MACOS_DIR="$ROOT_DIR/apps/macos"
cd "$ROOT_DIR"

echo "==> [1/4] Checking required docs & assets..."
required_files=(
  "README.md"
  "docs/problem-brief.md"
  "docs/prd.md"
  "docs/user-journey.md"
  "docs/ui-ontology.md"
  "docs/design-system.md"
  "docs/motion-system.md"
  "docs/ui-ux-guidelines.md"
  "docs/wireframes.md"
  "docs/build-spec.md"
  "docs/implementation-plan.md"
  "docs/verification-ledger.md"
  "assets/AppIcon.icns"
  "assets/app-icon.png"
  "assets/app-icons/AppIcon-Dusk.icns"
  "assets/app-icons/AppIcon-Pill.icns"
  "assets/menubar-icon.svg"
  "assets/empty-notch-drop.svg"
)
for f in "${required_files[@]}"; do
  if [[ ! -f "$f" ]]; then
    echo "FAIL: Missing required contract file: $f"
    exit 1
  fi
done

echo "==> [2/4] Checking Swift SOLID / safety / ontology invariants..."
if [[ -d "$MACOS_DIR/Sources" ]]; then
  while IFS= read -r -d '' swift_file; do
    lines=$(wc -l < "$swift_file" | tr -d ' ')
    if (( lines > 450 )); then
      echo "FAIL [SOLID-SRP]: $swift_file has $lines lines (max 450). Split into focused types."
      exit 1
    fi
    if grep -nE '(^|[^a-zA-Z0-9_])(try!|as!)([^a-zA-Z0-9_]|$)' "$swift_file"; then
      echo "FAIL [SAFETY]: Force cast/try (try!/as!) found in $swift_file"
      exit 1
    fi
  done < <(find "$MACOS_DIR/Sources" -name "*.swift" -print0)

  # Ontology NEVER invariant: NotchHUDView must not embed Spotlight search/list
  if [[ -f "$MACOS_DIR/Sources/NotchThing/Notch/NotchHUDView.swift" ]]; then
    if grep -nE 'SpotlightLibraryView|Search tracks' "$MACOS_DIR/Sources/NotchThing/Notch/NotchHUDView.swift"; then
      echo "FAIL [ONTOLOGY]: NotchHUDView must remain Player-First; never embed Spotlight search."
      exit 1
    fi
  fi

  # Ontology NEVER invariant: No CoreAudio Process Tap prompt in v1 launch path
  if grep -rn "AudioHardwareCreateProcessTap" "$MACOS_DIR/Sources/" >/dev/null 2>&1; then
    echo "FAIL [ONTOLOGY]: AudioHardwareCreateProcessTap is forbidden in v1 (causes OS capture prompt)."
    exit 1
  fi

  # UI/UX Regression Harness (see docs/ui-ux-guidelines.md)
  STYLE_FILE="$MACOS_DIR/Sources/NotchThing/Core/NotchStyleSettings.swift"
  if [[ -f "$STYLE_FILE" ]] && grep -qE 'static let hideInScreenShare\s*=\s*true' "$STYLE_FILE"; then
    echo "FAIL [UI-HARNESS]: hideInScreenShare must default to false (true hides HUD from macOS screenshots)."
    exit 1
  fi

  TABBAR_FILE="$MACOS_DIR/Sources/NotchThing/Notch/NotchPluginViews.swift"
  if [[ -f "$TABBAR_FILE" ]]; then
    if grep -q 'ScrollView(.horizontal' "$TABBAR_FILE"; then
      echo "FAIL [UI-HARNESS]: Do not use ScrollView(.horizontal) in NotchPluginViews.swift; use ViewThatFits + TouchBarDraggableStrip."
      exit 1
    fi
    if ! grep -q 'Spacer(minLength: 186)' "$TABBAR_FILE"; then
      echo "FAIL [UI-HARNESS]: Missing 186pt hardware camera dead-zone Spacer in NotchPluginViews.swift."
      exit 1
    fi
  fi

  if grep -rn 'LazyVGrid' "$MACOS_DIR/Sources/NotchThing/Notch" "$MACOS_DIR/Sources/NotchThing/Plugins" >/dev/null 2>&1; then
    echo "FAIL [UI-HARNESS]: LazyVGrid is forbidden inside borderless NSHostingView (AppKit SIGABRT)."
    exit 1
  fi
  # Endless SwiftUI animations redraw the whole open HUD every frame. Allowed: the refresh icon and the drop scan, both over in seconds, and the runtime's own timers.
  if grep -rnE 'repeatForever|TimelineView\(\.(animation|periodic)|while !Task\.isCancelled' "$MACOS_DIR/Sources/NotchThing/Notch" "$MACOS_DIR/Sources/NotchThing/Plugins" "$MACOS_DIR/Sources/NotchThing/DesignSystem" \
    | grep -vE 'NotchNodeButtonView\.swift|NotchDropFeedbackView\.swift|LoopingLayer\.swift|NotchPanelController\.swift|PluginRuntimeCoordinator'; then
    echo "FAIL [UI-HARNESS]: Endless SwiftUI animation in the HUD. Use LoopingLayer (Core Animation)."
    exit 1
  fi
  STUDIO_FILE="$MACOS_DIR/Sources/NotchThing/Notch/NotchStudioWorkspaceView.swift"
  if [[ -f "$STUDIO_FILE" ]]; then
    if ! grep -q '\.clipped()' "$STUDIO_FILE"; then
      echo "FAIL [UI-HARNESS]: StudioOLEDCard must hard-clip height with .clipped() to prevent card overflow."
      exit 1
    fi
  fi

  HUD_FILE="$MACOS_DIR/Sources/NotchThing/Notch/NotchHUDView.swift"
  if [[ -f "$HUD_FILE" ]] && ! grep -q 'hardwareNotchHeight' "$HUD_FILE"; then
    echo "FAIL [UI-HARNESS]: NotchHUDView must reserve hardwareNotchHeight camera clearance."
    exit 1
  fi
else
  echo "    (No apps/macos/Sources/ yet — skipping Swift source checks)"
fi

echo "==> [3/4] Running SwiftLint (if installed)..."
if command -v swiftlint >/dev/null 2>&1 && [[ -d "$MACOS_DIR/Sources" ]]; then
  (cd "$MACOS_DIR" && swiftlint lint --strict --config .swiftlint.yml)
else
  echo "    (swiftlint not installed or no Sources/ yet — skipped)"
fi

echo "==> [4/4] Running Swift build & tests (if apps/macos/Package.swift exists)..."
if [[ -f "$MACOS_DIR/Package.swift" ]]; then
  (cd "$MACOS_DIR" && swift build && swift test)
else
  echo "    (No apps/macos/Package.swift yet — skipping swift build/test)"
fi

echo "PASS: All deterministic verification gates succeeded."
