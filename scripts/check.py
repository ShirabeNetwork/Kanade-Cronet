"""Load a packed libcronet and see that it is what its name says.

check.py <directory of the unpacked archive> [command ...]

Every function in the headers must be there, and an engine must start, name
the pinned Chromium version and stop. Needs no network. A library for another
system goes to the command instead, which runs check.c there.
"""

import ctypes
import pathlib
import re
import subprocess
import sys

# In the headers, but Chromium has never had a definition.
DECLARED_ONLY = {"Cronet_UploadDataSink_Create", "bidirectional_stream_is_done"}


def main(package, *command):
    library = next(package.glob("libcronet.*"))
    pinned = re.search(r"^chromium=(.+)$", (package / "UPSTREAM").read_text(), re.M)[1]
    names = set()
    for header in (package / "include").glob("*.h"):
        names.update(re.findall(
            r"^(?:CRONET_EXPORT|GRPC_SUPPORT_EXPORT)\s[^;(]*?\b(\w+)\s*\(",
            header.read_text("utf-8"), re.M,
        ))
    names -= DECLARED_ONLY
    if len(names) < 100:
        sys.exit(f"only {len(names)} functions in the headers")
    if command:
        sys.exit(subprocess.run([*command, pinned, *sorted(names)]).returncode)

    cronet = ctypes.CDLL(str(library.resolve()))
    missing = sorted(n for n in names if not hasattr(cronet, n))
    if missing:
        sys.exit(f"not in the library: {missing}")

    def call(name, result, *arguments):
        function = getattr(cronet, name)
        function.restype = result
        function.argtypes = [ctypes.c_void_p] * len(arguments)
        return function(*arguments)

    engine = call("Cronet_Engine_Create", ctypes.c_void_p)
    version = call("Cronet_Engine_GetVersionString", ctypes.c_char_p, engine).decode()
    if version.split("@")[0] != pinned:
        sys.exit(f"the engine says {version}, not {pinned}")
    params = call("Cronet_EngineParams_Create", ctypes.c_void_p)
    for step, *arguments in (("StartWithParams", engine, params), ("Shutdown", engine)):
        result = call(f"Cronet_Engine_{step}", ctypes.c_int, *arguments)
        if result != 0:
            sys.exit(f"{step} returned {result}")
    call("Cronet_EngineParams_Destroy", None, params)
    call("Cronet_Engine_Destroy", None, engine)
    print(f"{library.name}: {len(names)} functions, {version}")


main(pathlib.Path(sys.argv[1]), *sys.argv[2:])
