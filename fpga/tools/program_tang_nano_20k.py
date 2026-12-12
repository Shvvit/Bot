#!/usr/bin/env python3
"""Safely program a Tang Nano 20K with an ASTRA .fs image.

The default mode loads volatile FPGA SRAM. Use --flash explicitly to write
the persistent configuration flash.
"""

from __future__ import annotations

import argparse
import hashlib
import shutil
import subprocess
import sys
from pathlib import Path
from typing import Sequence


def build_command(loader: str, image: Path, flash: bool) -> list[str]:
    mode = "-f" if flash else "-m"
    return [loader, "-b", "tangnano20k", mode, str(image)]


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def main(argv: Sequence[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("image", type=Path, help="ASTRA Tang Nano 20K .fs bitstream")
    parser.add_argument(
        "--flash",
        action="store_true",
        help="write persistent onboard configuration flash (default: volatile SRAM)",
    )
    parser.add_argument(
        "--dry-run",
        action="store_true",
        help="print the exact command without accessing the board",
    )
    args = parser.parse_args(argv)

    image = args.image.expanduser().resolve()
    if image.suffix.lower() != ".fs" or not image.is_file() or image.stat().st_size == 0:
        print(f"error: expected a non-empty .fs bitstream file: {image}", file=sys.stderr)
        return 2

    loader = shutil.which("openFPGALoader")
    if loader is None:
        print(
            "error: openFPGALoader was not found in PATH; install it and reconnect the board",
            file=sys.stderr,
        )
        return 2

    command = build_command(loader, image, args.flash)
    mode_name = "persistent configuration flash" if args.flash else "volatile FPGA SRAM"
    print(f"Target: Sipeed Tang Nano 20K ({mode_name})")
    print(f"Image:  {image}")
    print(f"SHA256: {sha256_file(image)}")
    print("Command:", " ".join(f'"{part}"' if " " in part else part for part in command))

    if args.dry_run:
        print("Dry run only; the FPGA was not programmed.")
        return 0

    result = subprocess.run(command, check=False)
    if result.returncode != 0:
        print(f"error: openFPGALoader exited with status {result.returncode}", file=sys.stderr)
        return result.returncode

    if args.flash:
        print("openFPGALoader completed the persistent-flash programming command.")
    else:
        print("openFPGALoader completed the volatile-SRAM programming command.")
        print("The configuration will be lost when the board is powered off.")
    print("Next: connect the USB-UART port at 115200 baud and check the ASTRA boot banner.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
