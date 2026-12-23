#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

VERSION=$(awk '/^Version:/ {print $2}' DEBIAN/control)
DEB="packages/com.wat3ruse.wat3rsound_${VERSION}_iphoneos-arm.deb"

TOOLCHAIN="${THEOS_TOOLCHAIN:-$HOME/theos/toolchain/linux/iphone/bin}"
SDK="${IOS_SDK:-/tmp/ios-sdk}"
CC="$TOOLCHAIN/clang"
LDID="$TOOLCHAIN/ldid"

command -v "$CC" >/dev/null 2>&1 || CC=clang
command -v "$LDID" >/dev/null 2>&1 || LDID=ldid

rm -rf .build "$DEB"
mkdir -p packages .build/Library/MobileSubstrate/DynamicLibraries
cp -a layout/. .build/

"$CC" -target armv7-apple-ios6.0 \
    -miphoneos-version-min=6.0 \
    -isysroot "$SDK" \
    -fno-objc-arc \
    -fobjc-runtime=ios-6.0 \
    -dynamiclib \
    -F"$SDK/System/Library/Frameworks" \
    -framework Foundation \
    -framework UIKit \
    -framework Security \
    -framework AVFoundation \
    -lobjc \
    -Wl,-install_name,/Library/MobileSubstrate/DynamicLibraries/wat3rsound.dylib \
    -Wl,-undefined,dynamic_lookup \
    -Wno-deprecated-declarations \
    -o .build/Library/MobileSubstrate/DynamicLibraries/wat3rsound.dylib \
    wat3rsound.m

"$LDID" -S .build/Library/MobileSubstrate/DynamicLibraries/wat3rsound.dylib

cp -a DEBIAN .build/DEBIAN
chmod -R g-s .build
find .build -type d -exec chmod 755 {} +
chmod 755 .build/DEBIAN/postinst .build/DEBIAN/prerm
chmod 644 .build/DEBIAN/control
chmod 755 .build/Library/MobileSubstrate/DynamicLibraries/wat3rsound.dylib
chmod 644 .build/Library/MobileSubstrate/DynamicLibraries/wat3rsound.plist
chmod 644 .build/var/mobile/Documents/wat3rsound.example.json
chmod 644 .build/usr/share/wat3rsound/datadome-ui.js

dpkg-deb -Zgzip --root-owner-group -b .build "$DEB"
echo "built $DEB"
