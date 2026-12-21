# wat3ruse — Cydia Repo

Repo URL: `https://ryutadpole1.github.io/wat3ruse/`

## Packages

- **wat3ruse Screen Recorder** (`com.wat3ruse.screenrecorder`) — iOS 6+ screen recorder for armv7/armv7s (iPhone 4/4S/5, iPad 2/3/4, iPod touch 5).
- **wat3ruse - Pinterest iOS 6 Fix** (`tweak/`) — source only; not currently in the package index.

## Structure

- `screenrecorder/` — Theos source for the iOS 6 screen recorder (`Tweak.x`, `WRScreenRecorder.m`, `WROverlay.m`, `Makefile`, `control`, `WRScreenRecorder.plist`)
- `tweak/` — Theos tweak source (`Tweak.x`, `Makefile`, `control`, `wat3ruse.plist`)
- `debs/` — `.deb` packages go here (Cydia installs from this directory)
- `Packages` / `Packages.bz2` / `Packages.gz` — Cydia index generated with `dpkg-scanpackages`
- `Release` — release metadata

## Add the repo in Cydia/Sileo

1. Sources → Edit → Add → `https://ryutadpole1.github.io/wat3ruse/`
2. Install **wat3ruse Screen Recorder**
3. Respring SpringBoard after installation so MobileSubstrate loads the tweak.

## Screen recorder usage

- A floating red **REC** button appears at the top-right of SpringBoard. Drag it anywhere.
- Tap **REC** to start. Recording begins after a one-second countdown so the toast is not captured.
- Tap the **status bar** to stop. The video is saved to the Camera Roll (`.mp4`, H.264).
- If SpringBoard cannot write to the Camera Roll, the file is kept in `/var/mobile/Media/DCIM/100APPLE`, `/var/mobile/Library/WRScreenRecorder`, or `/tmp/WRScreenRecorder` (the toast shows the directory).

The recorder renders the display through `CARenderServerRenderDisplay` into an IOSurface and encodes with `AVAssetWriter`. No private headers are required.

## Building

### macOS

Requires Xcode, Theos, and an SDK that still ships armv7 slices:

```
cd screenrecorder
make package FINALPACKAGE=1
```

### Linux

`ld64.lld` cannot link armv7 Mach-O (it emits `VANILLA relocation` errors), so use a cctools-port `ld64` and the iOS 6.1 SDK:

```
# cctools-port ld64 at /opt/cctools/bin/x86_64-apple-darwin11-ld
# iOS 6.1 SDK at $THEOS/sdks/iPhoneOS6.1.sdk
cd screenrecorder
./build_linux.sh
```

`build_linux.sh` runs `make FINALPACKAGE=1 TARGET_STRIP=: TARGET_CODESIGN=`, signs the unstripped fat binary with `ldid -S`, and builds the `.deb` with `dpkg-deb -Zgzip --root-owner-group` (iOS 6's dpkg cannot read xz) (Theos' `make package` hangs in `fakeroot-sysv` here). The Makefile selects the 6.1 SDK and the cctools linker on Linux automatically. ld64 242 cannot read `.tbd` stubs, so `$THEOS/vendor/lib/CydiaSubstrate.framework/CydiaSubstrate` must be a real (stub) dylib. Do not strip before signing: `llvm-strip` leaves an overlapping `LC_CODE_SIGNATURE` that `ldid` cannot replace.

## ⚠️ Token safety

GitHub token was used for initial setup. It has been removed from this repo.
