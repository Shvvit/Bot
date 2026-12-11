#!/usr/bin/env python3
"""Unit tests for the SparrowRV reset-vector and IRAM ELF packer."""
from __future__ import annotations
import struct
import unittest
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import elf_to_iram_hex as packer


def make_elf(entry: int = packer.APP_BASE, load: int = packer.APP_BASE) -> bytes:
    payload = b"\x13\x00\x00\x00"
    blob = bytearray(52 + 32 + len(payload))
    blob[0:4] = b"\x7fELF"
    blob[4] = 1  # ELFCLASS32
    blob[5] = 1  # little endian
    struct.pack_into("<H", blob, 18, 243)  # EM_RISCV
    struct.pack_into("<I", blob, 24, entry)
    struct.pack_into("<I", blob, 28, 52)
    struct.pack_into("<H", blob, 42, 32)
    struct.pack_into("<H", blob, 44, 1)
    struct.pack_into(
        "<IIIIIIII", blob, 52,
        1, 84, load, load, len(payload), len(payload), 5, 4
    )
    blob[84:88] = payload
    return bytes(blob)


class IramPackerTests(unittest.TestCase):
    def test_reset_vector_and_app_segment(self) -> None:
        path = Path(__file__).with_suffix(".tmp.elf")
        try:
            path.write_bytes(make_elf())
            entry, segments = packer.load_elf32(path)
            words = packer.pack_image(segments)
            self.assertEqual(entry, 0x2000)
            self.assertEqual(len(words), 8192)
            self.assertEqual(words[0], packer.RESET_VECTOR_WORD)
            self.assertEqual(words[0x2000 // 4], 0x00000013)
        finally:
            path.unlink(missing_ok=True)

    def test_rejects_wrong_entry(self) -> None:
        path = Path(__file__).with_suffix(".tmp.elf")
        try:
            path.write_bytes(make_elf(entry=0x2004))
            with self.assertRaises(ValueError):
                packer.load_elf32(path)
        finally:
            path.unlink(missing_ok=True)

    def test_rejects_segment_below_application(self) -> None:
        path = Path(__file__).with_suffix(".tmp.elf")
        try:
            path.write_bytes(make_elf(load=0x1000))
            with self.assertRaises(ValueError):
                packer.load_elf32(path)
        finally:
            path.unlink(missing_ok=True)


if __name__ == "__main__":
    unittest.main()
