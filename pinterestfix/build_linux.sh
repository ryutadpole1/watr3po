#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

export THEOS="${THEOS:-$HOME/theos}"
export PATH="$THEOS/bin:$THEOS/toolchain/linux/iphone/bin:$PATH"
export LD_LIBRARY_PATH="/opt/llvm16/usr/lib/x86_64-linux-gnu:/opt/llvm16/usr/lib/llvm-16/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

make clean
make FINALPACKAGE=1 TARGET_STRIP=: TARGET_CODESIGN=
"$THEOS/toolchain/linux/iphone/bin/ldid" -S .theos/obj/PinterestFix.dylib

VERSION=$(awk '/^Version:/ {print $2}' control)
mkdir -p packages
DEB="packages/com.wat3ruse.pinteresti6fix_${VERSION}_iphoneos-arm.deb"

rm -rf .theos/_ "$DEB"
mkdir -p .theos/_/DEBIAN .theos/_/Library/MobileSubstrate/DynamicLibraries

cp control .theos/_/DEBIAN/control
cp PinterestFix.plist .theos/_/Library/MobileSubstrate/DynamicLibraries/
cp .theos/obj/PinterestFix.dylib .theos/_/Library/MobileSubstrate/DynamicLibraries/

cat > .theos/_/DEBIAN/postinst <<'POSTINST'
#!/bin/sh
killall -9 Pinterest >/dev/null 2>&1 || true
exit 0
POSTINST

chmod 755 .theos/_/DEBIAN/postinst
chmod 644 .theos/_/DEBIAN/control
chmod 755 .theos/_/Library/MobileSubstrate/DynamicLibraries/PinterestFix.dylib
chmod 644 .theos/_/Library/MobileSubstrate/DynamicLibraries/PinterestFix.plist
chmod -R g-s .theos/_

dpkg-deb -Zgzip --root-owner-group -b .theos/_ "$DEB"
echo "built $DEB"
