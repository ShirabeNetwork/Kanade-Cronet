Chromium's network stack with the Cronet C API and naiveproxy's extensions, for [kanade](https://github.com/ShirabeNetwork/Kanade).

Each archive has the library, its headers, the licences of everything in it (`LICENSES.txt`) and the exact source it was built from (`UPSTREAM`). The `source` archive is that source with this repository's patches applied.

From `v154.0.8037.49-2` on, the library can send and receive HTTP datagrams, which kanade needs for UDP.

Check a download with `sha256sum --check --ignore-missing SHA256SUMS`, or see that this repository's workflow built it: `gh attestation verify <file> --repo ShirabeNetwork/Kanade-Cronet`.

The macOS libraries have no Developer ID signature, only the ad hoc one that the linker makes.
