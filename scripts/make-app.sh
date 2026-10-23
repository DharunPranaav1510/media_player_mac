#!/bin/bash
# Wraps the SwiftPM executable into MediaPlayer.app. STANDALONE=1 also bundles libmpv and its dylibs.
set -euo pipefail
cd "$(dirname "$0")/.."

BREW_PREFIX="$(brew --prefix 2>/dev/null || echo /opt/homebrew)"
export PKG_CONFIG_PATH="$BREW_PREFIX/lib/pkgconfig:$BREW_PREFIX/share/pkgconfig:${PKG_CONFIG_PATH:-}"

BIN_DIR="$(swift build -c release --show-bin-path)"
APP="build/MediaPlayer.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$APP/Contents/Frameworks"
cp "$BIN_DIR/MediaPlayerMac" "$APP/Contents/MacOS/MediaPlayerMac"
cp packaging/Info.plist "$APP/Contents/Info.plist"
[ -f packaging/AppIcon.icns ] && cp packaging/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"

if [ "${STANDALONE:-0}" = "1" ]; then
  command -v dylibbundler >/dev/null || { echo "brew install dylibbundler"; exit 1; }
  dylibbundler -od -b -x "$APP/Contents/MacOS/MediaPlayerMac" \
    -d "$APP/Contents/Frameworks" -p @executable_path/../Frameworks >/dev/null

  # dyld refuses to launch a binary with a duplicate LC_RPATH (dylibbundler can add one that already exists).
  EXE="$APP/Contents/MacOS/MediaPlayerMac"
  RP="@executable_path/../Frameworks"
  count() { otool -l "$EXE" | awk '/cmd LC_RPATH/{f=1} f&&/path /{print $2; f=0}' | sed 's:/$::' | grep -cx "$RP" || true; }
  while [ "$(count)" -gt 1 ]; do
    install_name_tool -delete_rpath "$RP" "$EXE" 2>/dev/null || install_name_tool -delete_rpath "$RP/" "$EXE"
  done
  echo "rpath entries for $RP: $(count)"
fi

# Ad-hoc signature so the bundle launches locally (Developer ID signing comes with the release pipeline).
codesign --force --deep --sign - "$APP" 2>/dev/null || true
echo "Built $APP"
