# Kanade-Cronet

Builds of libcronet for [kanade](https://github.com/ShirabeNetwork/Kanade): Chromium's network stack as a shared library, with the Cronet C API and the extensions of naiveproxy that kanade's client needs.

> [!IMPORTANT]
> **The code in the library is not ours.** It is [Chromium](https://www.chromium.org/) and [NaiveProxy](https://github.com/klzgrad/naiveproxy) (BSD 3-Clause), taken from the fork [SagerNet/naiveproxy](https://github.com/SagerNet/naiveproxy), which adds the Cronet C API. This repository only has the recipe, under the [Apache License 2.0](LICENSE). Every archive carries the licences of all components in `LICENSES.txt`.

## Get it

From the [releases](https://github.com/ShirabeNetwork/Kanade-Cronet/releases): `libcronet-<Chromium version>-<system>-<processor>.tar.gz` for Linux and macOS on x64 and arm64, for Windows on x64, for Android on arm64, arm and x64, and for iOS. For Xcode and Swift packages, `Cronet.xcframework.zip` has the ones for iOS, its simulator and macOS in one.

- Linux: a system with glibc. The library uses nothing newer than glibc 2.17; it is tested on Ubuntu 22.04 and 24.04.
- macOS: 13 or newer. The library has only an ad hoc signature.
- Android: 7.0 or newer, with pages of 4 or 16 kB. It needs no Java. It is tested in emulators with Android 11 and 15, which also translate the ARM builds.
- iOS: 15 or newer. It is tested in the simulator, and as a part of kanade on a virtual iPhone with iOS 27, but **not yet on a real one**. An app has to sign it. The builds for phones are new and experimental.

To see that a file comes from this repository's workflow:

```sh
gh attestation verify libcronet-154.0.8037.49-linux-x64.tar.gz --repo ShirabeNetwork/Kanade-Cronet
```

## Build it

```sh
scripts/build.sh x64              # or arm64, for the system this runs on
scripts/build.sh arm64 android    # or arm or x64, on Linux
scripts/build.sh arm64 ios        # or ios-simulator, also for x64, on macOS
```

This fetches the source that [`UPSTREAM`](UPSTREAM) names, applies [`patches/`](patches), downloads the compiler that Chromium pins and writes `dist/libcronet-*.tar.gz`. It takes one to three hours on four cores and some 15 GB. The head of the script lists what has to be installed.

`python3 scripts/check.py <unpacked archive>` loads the result, looks for every function in the headers and starts an engine. `scripts/check-phone.sh` does the same in an emulator or a simulator.

## What is changed

| Patch | Why |
|---|---|
| `0001-build.sh-choose-the-targets` | naiveproxy's build script can build something other than `naive` |
| `0002-cronet-shared-library-on-macOS` | the tree has this target for Linux and Windows only |
| `0003-HTTP-datagrams-for-bidirectional-streams` | Chromium's network stack has HTTP datagrams (RFC 9297), but the C API does not reach them |
| `0004-cronet-shared-library-on-Android-and-iOS` | the same as the second, for phones |
| `0005-no-SIGPIPE-on-Apple-s-systems` | iOS takes the sockets of a suspended app away, and the next write to one ended the app |
| `0006-headers-that-C-can-read` | they only compiled as C++, or after `stdbool.h` |

The first two, the fourth and the last do not change what the library does. The third adds two functions, `bidirectional_stream_set_datagram_callback` and `bidirectional_stream_send_datagrams`, and the request header `-connect-protocol` for extended CONNECT; `bidirectional_stream_c.h` describes them. Programs that do not use them get what they got before, and so does the network: Chromium announces its support for datagrams on every HTTP/3 connection anyway.

## Update it

1. Set the commit and the Chromium version in `UPSTREAM`, and see that the patches still apply: `scripts/source.sh source`.
2. Push to `main`. The workflow builds every target, checks it on its own system, and runs kanade's client with it against kanade's server.
3. When that run is green, tag the same commit `v<Chromium version>-<number>`. The workflow publishes what the run has built.
