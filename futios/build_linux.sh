#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

export THEOS="${THEOS:-$HOME/theos}"
export PATH="$THEOS/toolchain/linux/iphone/bin:$THEOS/bin:$PATH"

export LD_LIBRARY_PATH="/opt/llvm16/usr/lib/x86_64-linux-gnu:/opt/llvm16/usr/lib/llvm-16/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

make clean
make FINALPACKAGE=1 TARGET_STRIP=: TARGET_CODESIGN=
"$THEOS/toolchain/linux/iphone/bin/ldid" -S .theos/obj/FutiOS.app/FutiOS

mkdir -p packages
VERSION=$(awk '/^Version:/ {print $2}' control)
DEB="packages/com.wat3ruse.futios_${VERSION}_iphoneos-arm.deb"

rm -rf .theos/_ "$DEB"
mkdir -p .theos/_/DEBIAN .theos/_/Applications

cp control .theos/_/DEBIAN/control
cp -R .theos/obj/FutiOS.app .theos/_/Applications/
cp Info.plist .theos/_/Applications/FutiOS.app/Info.plist

cat > .theos/_/DEBIAN/postinst <<'POSTINST'
#!/bin/sh
uicache -a >/dev/null 2>&1 || uicache >/dev/null 2>&1 || true
exit 0
POSTINST

chmod 755 .theos/_/DEBIAN/postinst
chmod 644 .theos/_/DEBIAN/control
chmod 755 .theos/_/Applications/FutiOS.app/FutiOS
chmod 644 .theos/_/Applications/FutiOS.app/Info.plist
find .theos/_/Applications/FutiOS.app -name '*.png' -exec chmod 644 {} +
find .theos/_/Applications/FutiOS.app -name '*.cer' -exec chmod 644 {} +
chmod -R g-s .theos/_

dpkg-deb -Zgzip --root-owner-group -b .theos/_ "$DEB"
echo "built $DEB"
