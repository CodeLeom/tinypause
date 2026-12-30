#!/bin/bash
set -eu
cd "$(dirname "$0")"
if ! xcode-select -p >/dev/null 2>&1; then
    echo "Finish installing Apple's Command Line Tools, then run this again."
    xcode-select --install
    exit 1
fi
dest="$HOME/Applications/TinyPause.app"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
app="$tmp/TinyPause.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$HOME/Applications"
xcrun clang test.c -o "$tmp/test"
"$tmp/test"
xcrun clang -fobjc-arc -fblocks -O2 -mmacosx-version-min=12.0 TinyPause.m -framework Carbon -framework Cocoa -framework ApplicationServices -framework QuartzCore -o "$app/Contents/MacOS/TinyPause"
cp Info.plist "$app/Contents/"
cp Assets/TinyPause.icns "$app/Contents/Resources/"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
if [ -e "$dest" ]; then
    if [ -L "$dest" ] || [ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$dest/Contents/Info.plist")" != local.leom.TinyPause ]; then
        echo "Unexpected app at $dest. Leaving it untouched."
        exit 1
    fi
    if pgrep -x -u "$(id -u)" TinyPause >/dev/null; then
        osascript -e 'tell application id "local.leom.TinyPause" to quit' || true
        sleep 2
        if pgrep -x -u "$(id -u)" TinyPause >/dev/null; then
            echo "Quit TinyPause in Activity Monitor and run this again."
            exit 1
        fi
    fi
    backup=$(mktemp -d "$HOME/Applications/TinyPause-backup.XXXXXX")
    mv "$dest" "$backup/TinyPause.app.old"
    echo "Previous version saved in $backup"
fi
mv "$app" "$dest"
open "$dest"
sleep 3
if ! pgrep -x -u "$(id -u)" TinyPause >/dev/null; then
    echo "TinyPause exited during launch. Starting directly to show any errors."
    exec "$dest/Contents/MacOS/TinyPause"
fi
echo "TinyPause is running. Click its Dock icon to reopen the controls."
