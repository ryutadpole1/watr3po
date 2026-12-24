#!/usr/bin/env bash
set -e

ROOT="$(cd "$(dirname "$0")" && pwd)"
SDK="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$ROOT/../.cache/android/sdk}}"
JDK="${JAVA_HOME:-$ROOT/../.cache/android/jdk-17.0.21.1+2}"

export ANDROID_HOME="$SDK"
export ANDROID_SDK_ROOT="$SDK"
export JAVA_HOME="$JDK"
export PATH="$JAVA_HOME/bin:$SDK/platform-tools:$PATH"

if [ ! -d "$SDK/platforms/android-37" ] && [ -d "$SDK/platforms/android-37.0" ]; then
    ln -s android-37.0 "$SDK/platforms/android-37"
fi

if [ ! -f "$ROOT/local.properties" ]; then
    echo "sdk.dir=$SDK" > "$ROOT/local.properties"
fi

cd "$ROOT"
./gradlew --no-daemon assembleDebug
mkdir -p out
cp app/build/outputs/apk/debug/app-debug.apk out/FutiOS-0.1.0-android-debug.apk
sha256sum out/FutiOS-0.1.0-android-debug.apk
