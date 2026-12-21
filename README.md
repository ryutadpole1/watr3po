# wat3ruse — Cydia Repo

Repo URL: `https://ryutadpole1.github.io/wat3ruse/`

## Packages

- **watcord3r** (`com.wat3ruse.screenrecorder`) — iOS 6+ screen recorder for armv7/armv7s (iPhone 4/4S/5, iPad 2/3/4, iPod touch 5). Includes the **watcord3r** app and a floating REC button.
- **wat3ruse - Pinterest iOS 6 Fix** (`tweak/`) — source only; not currently in the package index.

## Structure

- `screenrecorder/` — Theos source for watcord3r
  - `Tweak.x`, `WRScreenRecorder.{h,m}`, `WROverlay.{h,m}` — SpringBoard tweak
  - `app/` — watcord3r app (programmatic iOS 6 UI, icons, `Info.plist`)
  - `Makefile`, `control`, `WRScreenRecorder.plist`, `build_linux.sh`
- `tweak/` — Theos tweak source for the Pinterest iOS 8 fix
- `debs/` — `.deb` packages installed by Cydia
- `Packages` / `Packages.bz2` / `Packages.gz` — Cydia index generated with `dpkg-scanpackages`
- `Release` — release metadata

## Add the repo in Cydia

1. Sources → Edit → Add → `https://ryutadpole1.github.io/wat3ruse/`
2. Install **watcord3r**
3. Respring SpringBoard after installation so MobileSubstrate loads the tweak and the app icon appears.

## Using watcord3r

- Open **watcord3r** from the Home screen. The app has Start Recording, Stop & Save, and Cancel (with confirmation), an elapsed timer, the last recording path, and a toggle for the floating REC button.
- Or tap the floating red **REC** button on SpringBoard. Recording starts after a one-second countdown so the toast is not captured.
- Stop from the app, or tap the **status bar**. A **Save / Discard** panel appears after capture has stopped, so it is not in the video. Save finalizes the MP4; Discard deletes it. If you do nothing, it auto-saves after 15 seconds.
- Videos are H.264 `.mp4` in the Camera Roll. If SpringBoard cannot write to the Camera Roll, the file is kept in `/var/mobile/Media/DCIM/100APPLE`, `/var/mobile/Library/WRScreenRecorder`, or `/tmp/WRScreenRecorder` (the toast shows the directory).

The app and tweak share state through `CFPreferences` and Darwin notifications. The recorder runs in SpringBoard so it can capture the whole display with `CARenderServerRenderDisplay` and encode with `AVAssetWriter`; no private headers are required.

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

`build_linux.sh` builds the tweak and the app with `TARGET_STRIP=: TARGET_CODESIGN=`, signs both with `ldid -S`, and builds the `.deb` with `dpkg-deb -Zgzip --root-owner-group` (iOS 6's dpkg cannot read xz; Theos' `make package` hangs in `fakeroot-sysv` here). The Makefiles select the 6.1 SDK and the cctools linker on Linux automatically. ld64 242 cannot read `.tbd` stubs, so `$THEOS/vendor/lib/CydiaSubstrate.framework/CydiaSubstrate` must be a real (stub) dylib. Do not strip before signing: `llvm-strip` leaves an overlapping `LC_CODE_SIGNATURE` that `ldid` cannot replace.

## ⚠️ Token safety

GitHub token was used for initial setup. It has been removed from this repo.
