"""Load a packed libcronet and see that it is what its name says.

check.py <directory of the unpacked archive>

Every function in the headers must be there, and an engine must start, name
the pinned Chromium version and stop. Needs no network.
"""

import ctypes
import pathlib
import re
import sys

# In the headers, but Chromium has never had a definition.
DECLARED_ONLY = {"Cronet_UploadDataSink_Create", "bidirectional_stream_is_done"}


def main(package):
    library = next(package.glob("libcronet.*"))
    pinned = re.search(r"^chromium=(.+)$", (package / "UPSTREAM").read_text(), re.M)[1]
    cronet = ctypes.CDLL(str(library.resolve()))

    names = set()
    for header in (package / "include").glob("*.h"):
        names.update(re.findall(
            r"^(?:CRONET_EXPORT|GRPC_SUPPORT_EXPORT)\s[^;(]*?\b(\w+)\s*\(",
            header.read_text("utf-8"), re.M,
        ))
    names -= DECLARED_ONLY
    missing = sorted(n for n in names if not hasattr(cronet, n))
    if missing or len(names) < 100:
        sys.exit(f"{len(names)} functions in the headers, not in the library: {missing}")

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


main(pathlib.Path(sys.argv[1]))
