#!/usr/bin/env python3
"""Pack SparrowRV boot ROM and ASTRA application binaries into readmemh words."""
from __future__ import annotations
import argparse
from pathlib import Path

IRAM_BYTES = 32 * 1024
BOOT_BYTES = 8 * 1024
APP_OFFSET = BOOT_BYTES
NOP_WORD = bytes((0x13, 0x00, 0x00, 0x00))

def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--bootrom", required=True, type=Path)
    parser.add_argument("--app", required=True, type=Path)
    parser.add_argument("--output", required=True, type=Path)
    args = parser.parse_args()

    boot = args.bootrom.read_bytes()
    app = args.app.read_bytes()
    if len(boot) > BOOT_BYTES:
        raise SystemExit(f"boot ROM is {len(boot)} bytes; maximum is {BOOT_BYTES}")
    if len(app) > IRAM_BYTES - APP_OFFSET:
        raise SystemExit(f"ASTRA app is {len(app)} bytes; maximum is {IRAM_BYTES - APP_OFFSET}")
    if len(boot) % 4 or len(app) % 4:
        raise SystemExit("boot ROM and application binaries must be 4-byte aligned")

    image = bytearray(NOP_WORD * (IRAM_BYTES // 4))
    image[:len(boot)] = boot
    image[APP_OFFSET:APP_OFFSET + len(app)] = app

    args.output.parent.mkdir(parents=True, exist_ok=True)
    with args.output.open("w", encoding="ascii", newline="\n") as out:
        for offset in range(0, IRAM_BYTES, 4):
            word = int.from_bytes(image[offset:offset + 4], "little")
            out.write(f"{word:08x}\n")

    print(f"IRAM image: {args.output} ({IRAM_BYTES} bytes, 8192 words)")
    print(f"  boot ROM: {len(boot)} bytes at 0x00000000")
    print(f"  ASTRA app: {len(app)} bytes at 0x{APP_OFFSET:08x}")
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
