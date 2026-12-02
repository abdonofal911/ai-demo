#!/bin/sh
# Renders the brand SVGs to the 1024x1024 PNGs app.json uses, with headless Google Chrome
# (already installed; nothing to download). Transparent where the SVG has no background,
# except icon.png, which is flattened (no alpha) because iOS app icons must be opaque.
# macOS only (uses sips). Override the Chrome location with CHROME=/path/to/chrome.
set -e
cd "$(dirname "$0")"
CHROME="${CHROME:-/Applications/Google Chrome.app/Contents/MacOS/Google Chrome}"

if [ ! -x "$CHROME" ]; then
  echo "error: Chrome not found at: $CHROME" >&2
  echo "Set CHROME=/path/to/chrome and run again." >&2
  exit 1
fi
if ! command -v sips >/dev/null 2>&1; then
  echo "error: sips not found (this script needs macOS)." >&2
  exit 1
fi

render() {
  # Chrome is noisy on stderr even when it works, so only show its output if it fails.
  if ! log=$("$CHROME" --headless=new --disable-gpu --hide-scrollbars --default-background-color=00000000 \
      --window-size=1024,1024 --screenshot="$PWD/../$2" "file://$PWD/$1" 2>&1); then
    echo "error: Chrome failed to render $1:" >&2
    echo "$log" >&2
    exit 1
  fi
  echo "$2: $(sips -g pixelWidth -g pixelHeight "../$2" | awk '/pixel/ {printf "%s ", $2}')"
}

# Drops the alpha channel by round-tripping through JPEG at maximum quality.
flatten() {
  tmp="$(mktemp -t icon).jpg"
  sips -s format jpeg -s formatOptions 100 "../$1" --out "$tmp" >/dev/null
  sips -s format png "$tmp" --out "../$1" >/dev/null
  rm -f "$tmp"
  echo "$1: flattened (hasAlpha: $(sips -g hasAlpha "../$1" | awk '/hasAlpha/ {print $2}'))"
}

render icon.svg            icon.png
flatten icon.png
render adaptive-icon.svg   android-icon-foreground.png
render monochrome-icon.svg android-icon-monochrome.png
render splash-icon.svg     splash-icon.png
