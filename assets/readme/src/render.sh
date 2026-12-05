#!/usr/bin/env bash
# Renders each illustration to ../<name>.png at 2x with a transparent background.
# Usage: ./render.sh [name...]   (default: hero plugins layout build architecture)
set -euo pipefail
cd "$(dirname "$0")"
CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
PROFILE="$(mktemp -d)"; trap 'rm -rf "$PROFILE"' EXIT
height() { case "$1" in hero) echo 480;; plugins) echo 512;; layout) echo 290;; build) echo 416;; architecture) echo 492;; *) echo 400;; esac; }
names=("$@"); [ ${#names[@]} -eq 0 ] && names=(hero plugins layout build architecture)
for n in "${names[@]}"; do
  "$CHROME" --headless=new --disable-gpu --hide-scrollbars --force-device-scale-factor=2 \
    --default-background-color=00000000 --allow-file-access-from-files --user-data-dir="$PROFILE" \
    --window-size=880,"$(height "$n")" --virtual-time-budget=6000 \
    --screenshot="$PWD/../$n.png" "file://$PWD/$n.html" >/dev/null 2>&1
  echo "rendered $n.png"
done
