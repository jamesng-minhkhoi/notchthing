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
  "docs/wireframes.md"
  "docs/build-spec.md"
  "docs/implementation-plan.md"
  "docs/verification-ledger.md"
  "assets/app-icon.svg"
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
  if [[ -f "$MACOS_DIR/Sources/NotchPlayer/Notch/NotchHUDView.swift" ]]; then
    if grep -nE 'SpotlightLibraryView|Search tracks' "$MACOS_DIR/Sources/NotchPlayer/Notch/NotchHUDView.swift"; then
      echo "FAIL [ONTOLOGY]: NotchHUDView must remain Player-First; never embed Spotlight search."
      exit 1
    fi
  fi

  # Ontology NEVER invariant: No CoreAudio Process Tap prompt in v1 launch path
  if grep -rn "AudioHardwareCreateProcessTap" "$MACOS_DIR/Sources/" >/dev/null 2>&1; then
    echo "FAIL [ONTOLOGY]: AudioHardwareCreateProcessTap is forbidden in v1 (causes OS capture prompt)."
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
