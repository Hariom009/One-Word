#!/bin/bash
# Renders frame.html into 1320x2868 (6.9") App Store screenshots in framed/. Needs Google Chrome.
set -euo pipefail
cd "$(dirname "$0")"
CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
COUNT=$(grep -c '^    \["raw/' frame.html)
mkdir -p framed
PROFILE=$(mktemp -d)
for ((i = 0; i < COUNT; i++)); do
  "$CHROME" --headless=new --user-data-dir="$PROFILE" --hide-scrollbars --allow-file-access-from-files \
    --force-device-scale-factor=2 --window-size=660,1434 \
    --screenshot="$PWD/framed/0$((i + 1)).png" "file://$PWD/frame.html?n=$i" 2>/dev/null
done
rm -rf "$PROFILE"
# App Store Connect requires the 6.3" size (1206x2622); 6.9" is the optional large slot.
mkdir -p framed_6.3
sips -z 2622 1206 framed/*.png --out framed_6.3 >/dev/null
sips -g pixelWidth -g pixelHeight framed/*.png framed_6.3/*.png | grep -v '^$'
