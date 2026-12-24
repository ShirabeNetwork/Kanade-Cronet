"""Print the licences of everything in the source tree that ends up in the library.

licenses.py <source directory>

Chromium describes each third-party component in a README.chromium. For a
component without one, every licence file below its directory counts, and
licenses/<directory>.txt here, for texts that the source tree has lost. A
component whose licence text cannot be found is an error: the library must not
go out without it.
"""

import pathlib
import re
import sys

LICENCE_FILES = {"LICENSE", "LICENSE.txt", "LICENSE.TXT", "LICENSE.md", "COPYING", "NOTICE"}
EXTRA = pathlib.Path(__file__).resolve().parent.parent / "licenses"
# Tools, tests and build settings: nothing of them is in the library.
NOT_SHIPPED = {
    "angle", "closure_compiler", "depot_tools", "googletest", "icu",
    "llvm-build", "nasm",
}


def described(readme, src):
    """The components of one README.chromium: (name, licence files)."""
    for part in re.split(r"^-+ DEPENDENCY DIVIDER -+$", readme.read_text("utf-8"), flags=re.M):
        fields = dict(re.findall(r"^([A-Z][A-Za-z ]+):[ \t]*(.+?)\s*$", part, flags=re.M))
        if "License File" not in fields:
            continue
        files = [
            src / name[2:] if name.startswith("//") else readme.parent / name
            for name in re.split(r"\s*,\s*", fields["License File"])
        ]
        yield fields["Name"], files


def main(source):
    src = source / "src"
    components = [("Chromium and NaiveProxy", [source / "LICENSE"])]
    covered = set()
    for readme in sorted(src.rglob("README.chromium")):
        relative = readme.relative_to(src)
        covered.add(readme.parent)
        top = relative.parts[:2]
        if top[0] == "build" or "tests" in relative.parts:
            continue
        if top[0] == "third_party" and top[1] in NOT_SHIPPED:
            continue
        components += described(readme, src)
    for directory in sorted((src / "third_party").iterdir()):
        if not directory.is_dir() or directory.name in NOT_SHIPPED or directory in covered:
            continue
        if directory.name == "blink":  # Chromium's own
            continue
        found = sorted(f for f in directory.rglob("*") if f.name in LICENCE_FILES)
        extra = EXTRA / f"{directory.name}.txt"
        components.append((directory.name, [extra] * extra.is_file() + found))

    missing = [name for name, files in components if not files or not all(f.is_file() for f in files)]
    if missing:
        sys.exit("no licence text for: " + ", ".join(missing))

    texts = {}
    for name, files in components:
        text = "\n\n".join(f.read_text("utf-8", errors="replace").strip() for f in files)
        texts.setdefault(text, []).append(name)
    sys.stdout.reconfigure(encoding="utf-8", newline="\n")
    print("libcronet contains the following components.")
    for text, names in texts.items():
        print("\n" + "=" * 78 + "\n" + ", ".join(dict.fromkeys(names)) + "\n" + "=" * 78 + "\n")
        print(text)


main(pathlib.Path(sys.argv[1]))
