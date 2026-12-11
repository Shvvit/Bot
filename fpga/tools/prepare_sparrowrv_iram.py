#!/usr/bin/env python3
"""Apply the small, reproducible SparrowRV IRAM-init patch for Gowin builds."""

from __future__ import annotations

import argparse
from pathlib import Path

DPRAM_ARRAY = "reg [RAM_WIDTH-1:0] BRAM [0:RAM_DEPTH-1];"
IRAM_OLD = '.INIT_FILE("../../bsp/obj/SparrowRV.mif")'
IRAM_NEW = '.INIT_FILE("../build/astra-iram.hex")'
CLOCK_OLD = "`define CPU_CLOCK_HZ 25_000_000"
CLOCK_NEW = "`define CPU_CLOCK_HZ 27_000_000"


def patch_dpram(path: Path) -> None:
    text = path.read_text(encoding="utf-8")
    if "$readmemh(INIT_FILE, BRAM)" not in text:
        needle = '"RTL_MODEL": begin'
        if text.count(needle) != 1:
            raise RuntimeError(f"could not find one RTL_MODEL branch in {path}")
        text = text.replace(
            needle,
            needle
            + """
            initial begin
                if (INIT_FILE != "NONE") begin
                    $readmemh(INIT_FILE, BRAM);
                end
            end
""",
            1,
        )
    if "syn_ramstyle = \"block_ram\"" not in text:
        if text.count(DPRAM_ARRAY) != 1:
            raise RuntimeError(f"could not find BRAM array declaration in {path}")
        text = text.replace(
            DPRAM_ARRAY,
            "reg [RAM_WIDTH-1:0] BRAM [0:RAM_DEPTH-1] "
            "/* synthesis syn_ramstyle = \"block_ram\" */;",
            1,
        )
    path.write_text(text, encoding="utf-8")


def patch_iram(path: Path) -> None:
    text = path.read_text(encoding="utf-8")
    if IRAM_OLD in text:
        text = text.replace(IRAM_OLD, IRAM_NEW, 1)
    elif IRAM_NEW not in text:
        raise RuntimeError(f"could not find expected SparrowRV IRAM INIT_FILE parameter in {path}")
    path.write_text(text, encoding="utf-8")


def patch_config(path: Path) -> None:
    text = path.read_text(encoding="utf-8")
    if CLOCK_OLD in text:
        text = text.replace(CLOCK_OLD, CLOCK_NEW, 1)
    elif CLOCK_NEW not in text:
        raise RuntimeError(f"could not find SparrowRV CPU_CLOCK_HZ definition in {path}")
    path.write_text(text, encoding="utf-8")


def patch_csr_mcctr(path: Path) -> None:
    """Keep the machine control CSR writable even when the optional SM3 core is off."""
    text = path.read_text(encoding="utf-8")
    old = """`ifdef SM3_ACCL
                `CSR_MCCTR: begin
                    mcctr <= idex_csr_wdata_i[4:0];
                end
                `CSR_MSM3CT: begin"""
    new = """                `CSR_MCCTR: begin
                    mcctr <= idex_csr_wdata_i[4:0];
                end
`ifdef SM3_ACCL
                `CSR_MSM3CT: begin"""
    if old in text:
        if text.count(old) != 1:
            raise RuntimeError(f"expected exactly one guarded MCCTR case in {path}")
        text = text.replace(old, new, 1)
    elif new not in text:
        raise RuntimeError(f"could not find SparrowRV MCCTR case to unguard in {path}")
    path.write_text(text, encoding="utf-8")



def patch_fpioa_width(submodule_root: Path) -> None:
    """Expose only the eight FPIOA pins physically routed on the Tang Nano wrapper."""
    soc = submodule_root / "rtl/soc/sparrow_soc.v"
    sysio = submodule_root / "rtl/perips/sysio/sysio.v"
    fpioa = submodule_root / "rtl/perips/sysio/fpioa.v"
    for path in (soc, sysio, fpioa):
        text = path.read_text(encoding="utf-8")
        old = "inout wire [31:0] fpioa"
        new = "inout wire [7:0] fpioa"
        if old in text:
            if text.count(old) != 1:
                raise RuntimeError(f"expected one FPIOA port declaration in {path}")
            text = text.replace(old, new, 1)
        elif new not in text:
            raise RuntimeError(f"could not find FPIOA port declaration in {path}")
        if path == fpioa:
            loop_old = "for ( i=0 ; i<32 ; i=i+1 ) begin"
            loop_new = "for ( i=0 ; i<8 ; i=i+1 ) begin"
            if loop_old in text:
                if text.count(loop_old) != 1:
                    raise RuntimeError(f"expected one FPIOA output bridge loop in {path}")
                text = text.replace(loop_old, loop_new, 1)
            elif loop_new not in text:
                raise RuntimeError(f"could not find FPIOA output bridge loop in {path}")
        path.write_text(text, encoding="utf-8")

def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--submodule-root",
        type=Path,
        default=Path("fpga/rtl/vendor/SparrowRV"),
        help="checked-out SparrowRV submodule directory",
    )
    args = parser.parse_args()

    dpram = args.submodule_root / "rtl/core/dpram.v"
    iram = args.submodule_root / "rtl/core/iram.v"
    config = args.submodule_root / "rtl/config.v"
    csr = args.submodule_root / "rtl/core/csr.v"
    soc = args.submodule_root / "rtl/soc/sparrow_soc.v"
    sysio = args.submodule_root / "rtl/perips/sysio/sysio.v"
    fpioa = args.submodule_root / "rtl/perips/sysio/fpioa.v"
    if not dpram.is_file() or not iram.is_file() or not config.is_file() or not csr.is_file():
        raise SystemExit(f"SparrowRV RTL/config not found under {args.submodule_root}")

    patch_dpram(dpram)
    patch_iram(iram)
    patch_config(config)
    patch_csr_mcctr(csr)
    patch_fpioa_width(args.submodule_root)
    print("Prepared SparrowRV IRAM, 27 MHz clock, MCCTR CSR and 8-pin FPIOA")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
