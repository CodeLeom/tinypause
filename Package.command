#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
if [[ $(uname -s) != Darwin ]]; then
    echo "Run on macOS with Apple's Command Line Tools." >&2
    exit 1
fi
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
app="$tmp/TinyPause.app"
bin="$app/Contents/MacOS/TinyPause"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" dist
cp Info.plist "$app/Contents/"
cp Assets/TinyPause.icns "$app/Contents/Resources/"
cp LICENSE "$app/Contents/Resources/"
version=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Info.plist)
xcrun clang -std=c11 -Wall -Werror test.c -o "$tmp/tests"
"$tmp/tests"
xcrun clang -arch arm64 -arch x86_64 -fobjc-arc -fblocks -O2 -mmacosx-version-min=12.0 TinyPause.m -framework Carbon -framework Cocoa -framework ApplicationServices -framework QuartzCore -o "$bin"
archs=$(xcrun lipo -archs "$bin")
echo "Built architectures: $archs"
for required in arm64 x86_64; do
    case " $archs " in
        *" $required "*) ;;
        *) echo "Missing architecture: $required" >&2; exit 1 ;;
    esac
done
if [[ -n "${APP_SIGN_ID:-}${INSTALLER_SIGN_ID:-}${NOTARY_PROFILE:-}" ]]; then
    : "${APP_SIGN_ID:?Set Developer ID Application identity}" "${INSTALLER_SIGN_ID:?Set Developer ID Installer identity}" "${NOTARY_PROFILE:?Set notarytool keychain profile}"
    codesign --force --options runtime --timestamp --sign "$APP_SIGN_ID" "$app"
    name="TinyPause-$version.pkg"
else
    codesign --force --sign - "$app"
    name="TinyPause-$version-unsigned.pkg"
fi
codesign --verify --strict "$app"
pkg="$tmp/$name"
if [[ -n "${APP_SIGN_ID:-}" ]]; then
    productbuild --component "$app" /Applications --sign "$INSTALLER_SIGN_ID" --timestamp "$pkg"
    xcrun notarytool submit "$pkg" --keychain-profile "$NOTARY_PROFILE" --wait
    xcrun stapler staple "$pkg"
    xcrun stapler validate "$pkg"
    spctl --assess --type install --verbose "$pkg"
else
    productbuild --component "$app" /Applications "$pkg"
fi
pkgutil --expand "$pkg" "$tmp/check"
mv "$pkg" "dist/$name"
(cd dist && shasum -a 256 "$name" > "$name.sha256")
echo "Built dist/$name and checksum"
