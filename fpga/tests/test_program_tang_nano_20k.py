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
            "8a0f34a157de5c12cea1388a1f1e70ffb1087b841d88b6ad3680e06ed6040c3d"
        )
    print("Tang Nano 20K programmer tests: PASS")


if __name__ == "__main__":
    main()
