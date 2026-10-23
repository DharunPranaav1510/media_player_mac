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
if [ -d packaging/AppIcon.iconset ]; then
  iconutil -c icns packaging/AppIcon.iconset -o "$APP/Contents/Resources/AppIcon.icns" || echo "warning: iconutil failed"
fi

if [ "${STANDALONE:-0}" = "1" ]; then
  command -v dylibbundler >/dev/null || { echo "brew install dylibbundler"; exit 1; }
  dylibbundler -od -b -x "$APP/Contents/MacOS/MediaPlayerMac" \
    -d "$APP/Contents/Frameworks" -p @executable_path/../Frameworks >/dev/null

  # dyld refuses to launch a binary with a duplicate LC_RPATH, and dylibbundler can leave one behind.
  # Remove every rpath, then add exactly one.
  EXE="$APP/Contents/MacOS/MediaPlayerMac"
  RPS="$(otool -l "$EXE" | awk '/cmd LC_RPATH/{f=1;next} f&&/^ *path /{print $2; f=0}')"
  for r in $RPS; do install_name_tool -delete_rpath "$r" "$EXE" 2>/dev/null || true; done
  install_name_tool -add_rpath "@executable_path/../Frameworks" "$EXE"
  echo "rpaths now:"; otool -l "$EXE" | awk '/cmd LC_RPATH/{f=1;next} f&&/^ *path /{print "  " $2; f=0}'

  # The bundled dylibs can carry duplicate LC_RPATHs too (dyld names the *dylib* in its error). dylibbundler has
  # already rewritten their dependencies to absolute @executable_path/../Frameworks/ paths, so they need no rpaths.
  for lib in "$APP"/Contents/Frameworks/*.dylib; do
    LRPS="$(otool -l "$lib" | awk '/cmd LC_RPATH/{f=1;next} f&&/^ *path /{print $2; f=0}')"
    for r in $LRPS; do install_name_tool -delete_rpath "$r" "$lib" 2>/dev/null || true; done
  done
  LEFT=0
  for lib in "$APP"/Contents/Frameworks/*.dylib; do
    n="$(otool -l "$lib" | grep -c LC_RPATH || true)"; LEFT=$((LEFT + n))
  done
  echo "dylib LC_RPATH entries remaining: $LEFT"
  # install_name_tool invalidates signatures; re-sign each library before the final bundle signature.
  for lib in "$APP"/Contents/Frameworks/*.dylib; do codesign --force --sign - "$lib" 2>/dev/null || true; done
fi

# Ad-hoc signature so the bundle launches locally (Developer ID signing comes with the release pipeline).
codesign --force --deep --sign - "$APP" 2>/dev/null || true
echo "Built $APP"
