#!/usr/bin/env bash
# Build libcronet and pack it with its headers and licences.
#
#   scripts/build.sh <x64|arm64|arm> [android|ios|ios-simulator]
#
# Builds for the system it runs on: Linux (x64 machines), macOS or Windows
# (Git Bash). Linux builds for Android too, and macOS with Xcode for iOS.
# Needs git, python3, curl, unzip, ninja, and on Linux gpg and
# pkg-config; ccache is used if it is there. Downloads Chromium's own compiler
# and takes some 15 GB in source/. The result is dist/libcronet-*.tar.gz.
set -euo pipefail

arch=${1:?usage: scripts/build.sh <x64|arm64|arm> [android|ios|ios-simulator]}
phone=${2:-}
root=$(cd "$(dirname "$0")/.." && pwd)
# shellcheck source=../UPSTREAM
. "$root/UPSTREAM"
case $(uname) in
    Linux) system=linux built=libcronet.so library=libcronet.so ;;
    Darwin) system=macos built=libcronet.dylib library=libcronet.dylib ;;
    MINGW* | MSYS*) system=windows built=cronet.dll library=libcronet.dll ;;
    *) echo "unknown system" >&2; exit 1 ;;
esac
host=$system
name=$system-$arch
flags="target_cpu=\"$arch\""
case $host/$phone in
    */) ;;
    linux/android)
        system=android name=android-$arch
        flags="$flags target_os=\"android\""
        ;;
    macos/ios)
        system=ios name=ios-$arch
        flags="$flags target_os=\"ios\" target_environment=\"device\""
        ;;
    macos/ios-simulator)
        system=ios name=ios-$arch-simulator
        flags="$flags target_os=\"ios\" target_environment=\"simulator\""
        ;;
    *) echo "$host cannot build for $phone" >&2; exit 1 ;;
esac
python=$(command -v python3 || command -v python)

"$root/scripts/source.sh" "$root/source"
cd "$root/source/src"
if [ "$system" = linux ]; then
    # The Debian keys in the tree expire.
    rm -f build/linux/sysroot_scripts/keyring.gpg
    GPG_TTY=/dev/null build/linux/sysroot_scripts/generate_keyring.sh
fi
export EXTRA_FLAGS="$flags" NINJA_TARGETS=components/cronet:cronet
./get-clang.sh
if [ "$host" = macos ]; then
    # Linking a dynamic library takes these two; the compiler's archive has
    # neither, and naiveproxy itself never links one.
    for tool in llvm-otool llvm-nm; do
        [ -e "third_party/llvm-build/Release+Asserts/bin/$tool" ] ||
            ln -s "$(xcrun -f "$tool")" "third_party/llvm-build/Release+Asserts/bin/$tool"
    done
fi
./build.sh

name=libcronet-$chromium-$name
out=$root/dist/$name
rm -rf "$out"
mkdir -p "$out/include"
cp "out/Release/$built" "$out/$library"
case $system in
    linux | android) third_party/llvm-build/Release+Asserts/bin/llvm-objcopy --strip-unneeded "$out/$library" ;;
    # Stripping breaks the ad hoc signature that arm64 demands.
    macos | ios) strip -x "$out/$library" && codesign --force --sign - "$out/$library" ;;
esac
cp components/cronet/native/include/cronet_c.h \
    components/cronet/native/include/cronet_export.h \
    components/cronet/native/generated/cronet.idl_c.h \
    components/grpc_support/include/bidirectional_stream_c.h "$out/include/"
"$python" "$root/scripts/licenses.py" "$root/source" >"$out/LICENSES.txt"
cp "$root/UPSTREAM" "$out/"
tar czf "$root/dist/$name.tar.gz" -C "$root/dist" "$name"
ls -l "$out" "$root/dist/$name.tar.gz"
