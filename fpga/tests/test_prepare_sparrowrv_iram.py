#!/usr/bin/env python3
"""Unit-test the idempotent SparrowRV source preparation patches."""

from __future__ import annotations

import importlib.util
import tempfile
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[1] / "tools/prepare_sparrowrv_iram.py"
SPEC = importlib.util.spec_from_file_location("prepare_sparrowrv_iram", SCRIPT)
if SPEC is None or SPEC.loader is None:
    raise RuntimeError("could not load SparrowRV preparation script")
PATCHER = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(PATCHER)


def main() -> int:
    with tempfile.TemporaryDirectory() as directory:
        root = Path(directory)
        dpram = root / "dpram.v"
        iram = root / "iram.v"
        config = root / "config.v"
        csr = root / "csr.v"
        csr = root / "csr.v"

        dpram.write_text(
            'parameter INIT_FILE = "NONE";\n'
            'reg [RAM_WIDTH-1:0] BRAM [0:RAM_DEPTH-1];\n'
            'case (RAM_SEL)\n"RTL_MODEL": begin\nend\nendcase\n',
            encoding="utf-8",
        )
        iram.write_text(
            'dpram #(.INIT_FILE("../../bsp/obj/SparrowRV.mif")) inst();\n',
            encoding="utf-8",
        )
        config.write_text("`define CPU_CLOCK_HZ 25_000_000\n", encoding="utf-8")
        csr.write_text(
            "`ifdef SM3_ACCL\n"
            "                `CSR_MCCTR: begin\n"
            "                    mcctr <= idex_csr_wdata_i[4:0];\n"
            "                end\n"
            "                `CSR_MSM3CT: begin\n"
            "                    msm3ct <= idex_csr_wdata_i[3:0];\n"
            "                end\n"
            "`endif\n",
            encoding="utf-8",
        )

        for _ in range(2):
            PATCHER.patch_dpram(dpram)
            PATCHER.patch_iram(iram)
            PATCHER.patch_config(config)
            PATCHER.patch_csr_mcctr(csr)
            PATCHER.patch_csr_mcctr(csr)

        dpram_text = dpram.read_text(encoding="utf-8")
        assert dpram_text.count("$readmemh(INIT_FILE, BRAM)") == 1
        assert dpram_text.count('syn_ramstyle = "block_ram"') == 1
        assert "../build/astra-iram.hex" in iram.read_text(encoding="utf-8")
        assert "`define CPU_CLOCK_HZ 27_000_000" in config.read_text(encoding="utf-8")
        csr_text = csr.read_text(encoding="utf-8")
        assert csr_text.count("`CSR_MCCTR: begin") == 1
        assert csr_text.index("`CSR_MCCTR: begin") < csr_text.index("`ifdef SM3_ACCL")

        csr_text = csr.read_text(encoding="utf-8")
        assert csr_text.count("`CSR_MCCTR: begin") == 1
        assert csr_text.index("`CSR_MCCTR: begin") < csr_text.index("`ifdef SM3_ACCL")
        assert csr_text.count("`CSR_MSM3CT: begin") == 1

    print("SparrowRV preparation patch tests: PASS")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
