Chromium's network stack with the Cronet C API and naiveproxy's extensions, for [kanade](https://github.com/ShirabeNetwork/Kanade).

Each archive has the library, its headers, the licences of everything in it (`LICENSES.txt`) and the exact source it was built from (`UPSTREAM`). The `source` archive is that source with this repository's patches applied.

From `v154.0.8037.49-2` on, the library can send and receive HTTP datagrams, which kanade needs for UDP.

From `v154.0.8037.49-3` on, there are builds for Android and iOS, and an `.xcframework` for apps. They are experimental: they are tested in emulators, a simulator and a virtual iPhone, but not yet on real phones. The one for macOS no longer raises `SIGPIPE`, which could end the program that uses it. Those for Linux and Windows are built from the same source as before.

Check a download with `sha256sum --check --ignore-missing SHA256SUMS`, or see that this repository's workflow built it: `gh attestation verify <file> --repo ShirabeNetwork/Kanade-Cronet`.

The libraries for macOS and iOS have no Developer ID signature, only an ad hoc one. An app signs them with its own.
