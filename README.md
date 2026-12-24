# Kanade-Cronet

Builds of libcronet for [kanade](https://github.com/ShirabeNetwork/Kanade): Chromium's network stack as a shared library, with the Cronet C API and the extensions of naiveproxy that kanade's client needs.

> [!IMPORTANT]
> **The code in the library is not ours.** It is [Chromium](https://www.chromium.org/) and [NaiveProxy](https://github.com/klzgrad/naiveproxy) (BSD 3-Clause), taken from the fork [SagerNet/naiveproxy](https://github.com/SagerNet/naiveproxy), which adds the Cronet C API. This repository only has the recipe, under the [Apache License 2.0](LICENSE). Every archive carries the licences of all components in `LICENSES.txt`.

## Get it

From the [releases](https://github.com/ShirabeNetwork/Kanade-Cronet/releases): `libcronet-<Chromium version>-<system>-<processor>.tar.gz` for Linux and macOS on x64 and arm64, and for Windows on x64.

- Linux: a system with glibc. The library uses nothing newer than glibc 2.17; it is tested on Ubuntu 22.04 and 24.04.
- macOS: 13 or newer. The library has only an ad hoc signature.

To see that a file comes from this repository's workflow:

```sh
gh attestation verify libcronet-154.0.8037.49-linux-x64.tar.gz --repo ShirabeNetwork/Kanade-Cronet
```

## Build it

```sh
scripts/build.sh x64    # or arm64
```

This fetches the source that [`UPSTREAM`](UPSTREAM) names, applies [`patches/`](patches), downloads the compiler that Chromium pins and writes `dist/libcronet-*.tar.gz`. It takes one to three hours on four cores and some 15 GB. The head of the script lists what has to be installed.

`python3 scripts/check.py <unpacked archive>` loads the result, looks for every function in the headers and starts an engine.

## What is changed

| Patch | Why |
|---|---|
| `0001-build.sh-choose-the-targets` | naiveproxy's build script can build something other than `naive` |
| `0002-cronet-shared-library-on-macOS` | the tree has this target for Linux and Windows only |

None of them changes what the library does. kanade needs no change to Chromium's network stack: B2ON is an option that Chromium already has, and recovery works on packets outside the library.

## Update it

1. Set the commit and the Chromium version in `UPSTREAM`, and see that the patches still apply: `scripts/source.sh source`.
2. Push to `main`. The workflow builds every target, checks it on its own system, and runs kanade's client with it against kanade's server.
3. Tag `v<Chromium version>-<number>`. The workflow builds again, from its cache, and publishes the release.
