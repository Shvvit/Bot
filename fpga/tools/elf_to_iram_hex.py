#!/usr/bin/env python3
"""Pack a SparrowRV application ELF into a 32 KiB word-addressed IRAM image."""

from __future__ import annotations

import argparse
import struct
from pathlib import Path

IRAM_BYTES = 32 * 1024
IRAM_WORDS = IRAM_BYTES // 4
APP_BASE = 0x00002000
RESET_VECTOR_WORD = 0x0000206F  # JAL x0, +0x2000


def load_elf32(path: Path) -> tuple[int, list[tuple[int, bytes]]]:
    blob = path.read_bytes()
    if len(blob) < 52 or blob[:4] != b"\x7fELF":
        raise ValueError("input is not an ELF file")
    if blob[4] != 1:
        raise ValueError("expected ELF32")
    if blob[5] != 1:
        raise ValueError("expected little-endian ELF")
    machine = struct.unpack_from("<H", blob, 18)[0]
    if machine != 243:
        raise ValueError(f"expected RISC-V ELF (e_machine=243), got {machine}")

    entry = struct.unpack_from("<I", blob, 24)[0]
    phoff = struct.unpack_from("<I", blob, 28)[0]
    phentsize = struct.unpack_from("<H", blob, 42)[0]
    phnum = struct.unpack_from("<H", blob, 44)[0]
    if phentsize < 32:
        raise ValueError("invalid ELF32 program-header size")
    if phoff + phentsize * phnum > len(blob):
        raise ValueError("program-header table extends past end of ELF")

    segments: list[tuple[int, bytes]] = []
    for index in range(phnum):
        offset = phoff + index * phentsize
        p_type, p_offset, p_vaddr, p_paddr, p_filesz, p_memsz, _flags, _align = (
            struct.unpack_from("<IIIIIIII", blob, offset)
        )
        if p_type != 1 or p_filesz == 0:
            continue
        if p_filesz > p_memsz:
            raise ValueError(f"PT_LOAD segment {index}: filesz exceeds memsz")
        load_address = p_paddr if p_paddr != 0 else p_vaddr
        if load_address < APP_BASE:
            raise ValueError(
                f"PT_LOAD segment {index} starts at 0x{load_address:08x}; "
                f"application segments must be at or above 0x{APP_BASE:08x}"
            )
        if load_address + p_filesz > IRAM_BYTES:
            raise ValueError(
                f"PT_LOAD segment {index} exceeds 32 KiB IRAM "
                f"(load=0x{load_address:08x}, size={p_filesz})"
            )
        if p_offset + p_filesz > len(blob):
            raise ValueError(f"PT_LOAD segment {index} extends past end of ELF")
        segments.append((load_address, blob[p_offset : p_offset + p_filesz]))

    if not segments:
        raise ValueError("ELF contains no file-backed PT_LOAD segments")
    if entry != APP_BASE:
        raise ValueError(
            f"unexpected ELF entry 0x{entry:08x}; expected 0x{APP_BASE:08x}"
        )
    return entry, segments


def pack_image(segments: list[tuple[int, bytes]]) -> list[int]:
    memory = bytearray(IRAM_BYTES)
    memory[0:4] = RESET_VECTOR_WORD.to_bytes(4, "little")

    occupied: dict[int, int] = {}
    for address, payload in segments:
        for index, value in enumerate(payload):
            location = address + index
            previous = occupied.get(location)
            if previous is not None and previous != value:
                raise ValueError(f"conflicting ELF segments at IRAM address 0x{location:08x}")
            occupied[location] = value
            memory[location] = value

    return [
        int.from_bytes(memory[offset : offset + 4], "little")
        for offset in range(0, IRAM_BYTES, 4)
    ]


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("elf", type=Path, help="freestanding ASTRA ELF32 image")
    parser.add_argument("-o", "--output", type=Path, required=True, help="output readmemh file")
    args = parser.parse_args()

    entry, segments = load_elf32(args.elf)
    words = pack_image(segments)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text("".join(f"{word:08x}\n" for word in words), encoding="ascii")

    loaded = sum(len(data) for _, data in segments)
    print(
        f"ASTRA IRAM image: {len(words)} x 32-bit words, "
        f"{loaded} application bytes, entry 0x{entry:08x}, "
        f"reset vector 0x{RESET_VECTOR_WORD:08x}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
