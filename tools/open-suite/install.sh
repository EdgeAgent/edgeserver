#!/usr/bin/env bash
# Open Suite installer — fetches the latest official AppImage from the
# upstream GitHub releases. Nothing is installed system-wide; the AppImage
# lands in ./bin next to this script.
set -euo pipefail

cd "$(dirname "$0")"
mkdir -p bin

URL="https://github.com/scottsturrock/open-suite/releases/latest/download/opensuite-x86_64.appimage"
OUT="bin/opensuite-x86_64.appimage"

echo "Downloading Open Suite (latest release) from github.com/scottsturrock/open-suite ..."
curl -fL "$URL" -o "$OUT"
chmod +x "$OUT"
echo "Done: $OUT"
echo "Run it with: ./bin/opensuite-x86_64.appimage"
