#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

export THEOS="${THEOS:-$HOME/theos}"
export PATH="$THEOS/bin:$PATH"

# Theos' bundled strip needs the LLVM 16 runtime; TARGET_STRIP=: avoids it.
export LD_LIBRARY_PATH="/opt/llvm16/usr/lib/x86_64-linux-gnu:/opt/llvm16/usr/lib/llvm-16/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

# Tweak: build unstripped, then sign the fat dylib once.
make clean
make FINALPACKAGE=1 TARGET_STRIP=: TARGET_CODESIGN=
ldid -S .theos/obj/WRScreenRecorder.dylib

# App: the same strip-before-ldid caveat applies to the executable.
(
    cd app
    make clean
    make FINALPACKAGE=1 TARGET_STRIP=: TARGET_CODESIGN=
    ldid -S .theos/obj/WRScreenRecorder.app/WRScreenRecorder
)

VERSION=$(awk '/^Version:/ {print $2}' control)
DEB="packages/com.wat3ruse.screenrecorder_${VERSION}_iphoneos-arm.deb"

rm -rf .theos/_ "$DEB"
mkdir -p .theos/_/DEBIAN \
         .theos/_/Library/MobileSubstrate/DynamicLibraries \
         .theos/_/Applications

cp control .theos/_/DEBIAN/control
cp WRScreenRecorder.plist .theos/_/Library/MobileSubstrate/DynamicLibraries/
cp .theos/obj/WRScreenRecorder.dylib .theos/_/Library/MobileSubstrate/DynamicLibraries/

cp -R app/.theos/obj/WRScreenRecorder.app .theos/_/Applications/
cp app/Info.plist .theos/_/Applications/WRScreenRecorder.app/Info.plist

cat > .theos/_/DEBIAN/postinst <<'POSTINST'
#!/bin/sh
uicache -a >/dev/null 2>&1 || uicache >/dev/null 2>&1 || true
exit 0
POSTINST

chmod 755 .theos/_/DEBIAN/postinst
chmod 755 .theos/_/Library/MobileSubstrate/DynamicLibraries/WRScreenRecorder.dylib
chmod 644 .theos/_/DEBIAN/control
chmod 644 .theos/_/Library/MobileSubstrate/DynamicLibraries/WRScreenRecorder.plist
chmod 755 .theos/_/Applications/WRScreenRecorder.app/WRScreenRecorder
chmod 644 .theos/_/Applications/WRScreenRecorder.app/Info.plist
chmod 644 .theos/_/Applications/WRScreenRecorder.app/Icon*.png
chmod -R g-s .theos/_

dpkg-deb -Zgzip --root-owner-group -b .theos/_ "$DEB"
echo "built $DEB"
