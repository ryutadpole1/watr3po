#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

export THEOS="${THEOS:-$HOME/theos}"
export PATH="$THEOS/bin:$PATH"

# Theos' bundled strip needs the LLVM 16 runtime; TARGET_STRIP=: avoids it.
export LD_LIBRARY_PATH="/opt/llvm16/usr/lib/x86_64-linux-gnu:/opt/llvm16/usr/lib/llvm-16/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

make clean
# llvm-strip before ldid produces a malformed LC_CODE_SIGNATURE, so skip stripping
# and sign the unstripped fat binary once.
make FINALPACKAGE=1 TARGET_STRIP=: TARGET_CODESIGN=
ldid -S .theos/obj/WRScreenRecorder.dylib

VERSION=$(awk '/^Version:/ {print $2}' control)
DEB="packages/com.wat3ruse.screenrecorder_${VERSION}_iphoneos-arm.deb"
rm -rf .theos/_ "$DEB"
mkdir -p .theos/_/DEBIAN .theos/_/Library/MobileSubstrate/DynamicLibraries
cp control .theos/_/DEBIAN/control
cp WRScreenRecorder.plist .theos/_/Library/MobileSubstrate/DynamicLibraries/
cp .theos/obj/WRScreenRecorder.dylib .theos/_/Library/MobileSubstrate/DynamicLibraries/
chmod 755 .theos/_/Library/MobileSubstrate/DynamicLibraries/WRScreenRecorder.dylib
chmod 644 .theos/_/DEBIAN/control .theos/_/Library/MobileSubstrate/DynamicLibraries/WRScreenRecorder.plist
chmod -R g-s .theos/_
dpkg-deb -Zgzip --root-owner-group -b .theos/_ "$DEB"
echo "built $DEB"
