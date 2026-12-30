#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
icons="$tmp/TinyPause.iconset"
mkdir "$icons"
for size in 16 32 128 256 512; do
    sips -z "$size" "$size" TinyPause.png --out "$icons/icon_${size}x${size}.png"
    sips -z "$((size*2))" "$((size*2))" TinyPause.png --out "$icons/icon_${size}x${size}@2x.png"
done
iconutil -c icns "$icons" -o TinyPause.icns
