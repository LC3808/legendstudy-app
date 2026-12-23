"""For an empty localqa database only. No connections are opened here."""

import sys
from pathlib import Path

from integration_v3 import setup
from bundle_v4 import build, compile_delta

if __name__ == "__main__":
    compiled = compile_delta(sys.argv[1])
    package = "\n".join(build(compiled))
    Path(sys.argv[2]).write_text(package + "\n")
    print("\\set ON_ERROR_STOP on")
    for statement in setup(lambda: compiled[0], lambda: [package]):
        print(statement)
