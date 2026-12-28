#!/usr/bin/env bash
# See that a packed libcronet for Android or iOS is what its name says.
#
#   scripts/check-phone.sh <directory of the unpacked archive>
#
# Runs check.c in an emulator (on Linux, with KVM and the Android SDK) or in a
# simulator (on macOS, with Xcode). A library for a real iPhone is not run.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
package=$(cd "$1" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

android() {
    local ndk=${ANDROID_NDK_LATEST_HOME:-$ANDROID_NDK_HOME} sdk=$ANDROID_HOME
    local bin=$ndk/toolchains/llvm/prebuilt/linux-x86_64/bin
    # Google Play demands pages of 16 kB on 64 bits.
    "$bin/llvm-readelf" -lW "$package/libcronet.so" | awk '$1 == "LOAD" { print $1, $NF }' | sort | uniq -c
    if [ "$1" != armv7a-linux-androideabi ]; then
        "$bin/llvm-readelf" -lW "$package/libcronet.so" | awk '$1 == "LOAD" && $NF != "0x4000" { exit 1 }'
    fi
    "$bin/llvm-readelf" -dW "$package/libcronet.so" | grep -E 'NEEDED|SONAME'
    "$bin/${1}24-clang" -Wall -o "$work/check" "$here/check.c" -ldl

    # These images translate ARM programs. The last one with 32 bits is that of
    # Android 11, which in turn does not know every instruction for 64 bits.
    local image="system-images;android-$2;google_apis;x86_64"
    { yes || true; } | "$sdk/cmdline-tools/latest/bin/sdkmanager" --install emulator platform-tools "$image" >/dev/null
    # Its two programs do not agree on where this is if XDG_CONFIG_HOME is set.
    export ANDROID_AVD_HOME=$work/avd
    mkdir "$ANDROID_AVD_HOME"
    echo no | "$sdk/cmdline-tools/latest/bin/avdmanager" create avd -n check -k "$image" >/dev/null
    sudo chmod 666 /dev/kvm
    "$sdk/emulator/emulator" -avd check -no-window -no-audio -no-boot-anim -no-snapshot -gpu swiftshader_indirect >"$work/emulator.log" 2>&1 &
    local adb=$sdk/platform-tools/adb
    timeout 240 "$adb" wait-for-device shell 'while [ -z "$(getprop sys.boot_completed)" ]; do sleep 1; done' ||
        { tail -40 "$work/emulator.log"; exit 1; }
    "$adb" push "$work/check" "$package/libcronet.so" /data/local/tmp/ >/dev/null
    "$adb" shell chmod 755 /data/local/tmp/check
    "$python" "$here/check.py" "$package" "$adb" shell /data/local/tmp/check /data/local/tmp/libcronet.so ||
        { "$adb" logcat -d -b crash,main | grep -E 'DEBUG|FATAL|chromium|linker' | tail -80; exit 1; }
    "$adb" emu kill >/dev/null
    wait
}

ios() {
    vtool -show-build "$package/libcronet.dylib"
    otool -D "$package/libcronet.dylib"
    codesign --verify "$package/libcronet.dylib"
    if [ "$2" = device ]; then
        nm -gU "$package/libcronet.dylib" | sed 's/.* _//' | sort >"$work/there"
        "$python" "$here/check.py" "$package" bash -c 'shift; printf "%s\n" "$@"' - | sort >"$work/wanted"
        comm -13 "$work/there" "$work/wanted" | tee "$work/missing"
        [ ! -s "$work/missing" ]
        echo "$(wc -l <"$work/wanted") functions; not run"
        return
    fi
    xcrun -sdk iphonesimulator clang -arch "$1" -mios-simulator-version-min=15.0 -Wall -o "$work/check" "$here/check.c"
    local phone
    phone=$(xcrun simctl list devices available -j | "$python" -c '
import json, sys
print(next(d["udid"] for r, ds in sorted(json.load(sys.stdin)["devices"].items(), reverse=True) if "iOS" in r for d in ds))')
    xcrun simctl bootstatus "$phone" -b
    "$python" "$here/check.py" "$package" xcrun simctl spawn "$phone" "$work/check" "$package/libcronet.dylib"
    xcrun simctl shutdown "$phone"
}

python=$(command -v python3)
case $(basename "$package") in
    *-android-arm64) android aarch64-linux-android 35 ;;
    *-android-arm) android armv7a-linux-androideabi 30 ;;
    *-android-x64) android x86_64-linux-android 35 ;;
    *-ios-arm64) ios arm64 device ;;
    *-ios-arm64-simulator) ios arm64 simulator ;;
    *-ios-x64-simulator) ios x86_64 simulator ;;
    *) echo "not for a phone" >&2; exit 1 ;;
esac
