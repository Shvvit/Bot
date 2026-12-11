#!/usr/bin/env python3
"""Apply ASTRA's Gowin-compatible IRAM initialization patch to pinned SparrowRV."""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SUBMODULE = ROOT / "fpga" / "rtl" / "vendor" / "SparrowRV"

def replace_once(path: Path, old: str, new: str) -> None:
    text = path.read_text(encoding="utf-8")
    if new in text:
        return
    if text.count(old) != 1:
        raise SystemExit(f"Expected one patch point in {path}, found {text.count(old)}")
    path.write_text(text.replace(old, new), encoding="utf-8")

def main() -> int:
    dpram = SUBMODULE / "rtl" / "core" / "dpram.v"
    iram = SUBMODULE / "rtl" / "core" / "iram.v"
    replace_once(
        dpram,
        "reg [RAM_WIDTH-1:0] BRAM [0:RAM_DEPTH-1];",
        "reg [RAM_WIDTH-1:0] BRAM [0:RAM_DEPTH-1];\n"
        "initial begin\n"
        "    if (INIT_FILE != \"NONE\") $readmemh(INIT_FILE, BRAM);\n"
        "end"
    )
    replace_once(
        iram,
        '.INIT_FILE("../../bsp/obj/SparrowRV.mif")',
        '.INIT_FILE("../../bsp/obj/SparrowRV.hex")'
    )
    print("Applied ASTRA SparrowRV readmemh initialization patch.")
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
