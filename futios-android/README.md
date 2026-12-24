# FutiOS for Android

Android port of [FutiOS](../futios), the iOS 6 football scores app. This first
Android build keeps the compact dark UI and the same ESPN public soccer API.

- Package: `com.wat3ruse.futios`
- Version: `0.1.0-android` (versionCode 1)
- Minimum: Android 7.0, API 24
- Built against: Android 17, API 37
- APK: `out/FutiOS-0.1.0-android-debug.apk`

## What works

- Yesterday, today and tomorrow scoreboards with league sections
- Followed clubs and nations pinned to the top of the score list
- League tables with group support and team badges
- Match screen: events, stats, lineups, venue, attendance and TV info
- Follow screen with ESPN club/nation search and on-device storage
- Bundled roots for Android 7 system trust stores
- Edge-to-edge inset handling for Android 15 and newer

## Build

The repository ships a Gradle wrapper. Install JDK 17, Android SDK
platform-tools, build-tools and `platforms;android-37.0`, then run:

```sh
./build_android.sh
```

Without the bundled cache:

```sh
export JAVA_HOME=/path/to/jdk17
export ANDROID_HOME=/path/to/android-sdk
./gradlew assembleDebug
```

If the SDK package is installed as `platforms/android-37.0`, create the
`platforms/android-37` symlink expected by AGP; `build_android.sh` does this.

## Tested

- Android 7.0 / API 24 emulator (x86_64), installed and exercised live against
  ESPN: scores, tables, match details and follow search.
- `minSdkVersion 24`, `targetSdkVersion 37`, `compileSdkVersion 37` verified
  with `aapt2 dump badging`.

## Next phases

- Team profiles: overview, news, fixtures, squad, stats, transfers, trophies
- Player profiles and SofaScore lineup fallback
- News and TV guide tabs
- Cydia-side packaging is unchanged; this is an Android APK, not a Debian package.
