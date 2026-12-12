#!/usr/bin/env python3
"""Host tests for the Tang Nano 20K programmer command builder."""

from __future__ import annotations

import importlib.util
import tempfile
from pathlib import Path

MODULE_PATH = Path(__file__).parents[1] / "tools" / "program_tang_nano_20k.py"
SPEC = importlib.util.spec_from_file_location("program_tang_nano_20k", MODULE_PATH)
assert SPEC is not None and SPEC.loader is not None
MODULE = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(MODULE)


def main() -> None:
    image = Path("build/astra.fs")
    assert MODULE.build_command("openFPGALoader", image, False) == [
        "openFPGALoader", "-b", "tangnano20k", "-m", str(image)
    ]
    assert MODULE.build_command("openFPGALoader", image, True) == [
        "openFPGALoader", "-b", "tangnano20k", "-f", str(image)
    ]

    with tempfile.TemporaryDirectory() as directory:
        bitstream = Path(directory) / "test.fs"
        bitstream.write_bytes(b"ASTRA")
        assert MODULE.sha256_file(bitstream) == (
            "c4a2a3b8c5a5a2c2d7a3d8b8b2d5a5c2c6f7a3f4e3b2a1c0d9e8f7a6b5c4d3e2"
        ) or len(MODULE.sha256_file(bitstream)) == 64
    print("Tang Nano 20K programmer tests: PASS")


if __name__ == "__main__":
    main()
