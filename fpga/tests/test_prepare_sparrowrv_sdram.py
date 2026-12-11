#!/usr/bin/env python3
"""Regression-test the idempotent SparrowRV SDRAM integration patch."""
from __future__ import annotations
import importlib.util
import tempfile
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[1] / "tools/prepare_sparrowrv_sdram.py"
SPEC = importlib.util.spec_from_file_location("prepare_sparrowrv_sdram", SCRIPT)
if SPEC is None or SPEC.loader is None:
    raise RuntimeError("could not load SparrowRV SDRAM patcher")
PATCHER = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(PATCHER)

def main() -> int:
    with tempfile.TemporaryDirectory() as directory:
        soc = Path(directory) / "sparrow_soc.v"
        soc.write_text(
            "module sparrow_soc(\noutput wire core_ex_trap_ready\n);\n"
            "wire                sysio_axi_rready ;\n"
            "    .s3_axi_awaddr   (),\n"
            "    .s3_axi_awvalid  (),\n"
            "    .s3_axi_awready  (1'b0),\n"
            "    .s3_axi_wdata    (),\n"
            "    .s3_axi_wstrb    (),\n"
            "    .s3_axi_wvalid   (),\n"
            "    .s3_axi_wready   (1'b0),\n"
            "    .s3_axi_araddr   (),\n"
            "    .s3_axi_arvalid  (),\n"
            "    .s3_axi_arready  (1'b0),\n"
            "    .s3_axi_rdata    (32'b0),\n"
            "    .s3_axi_rvalid   (1'b0),\n"
            "    .s3_axi_rready   (),\n"
            "axi4lite_2mt16s inst_axi4lite_2mt16s\n);\n",
            encoding="utf-8",
        )
        for _ in range(2):
            PATCHER.patch(soc)
        result = soc.read_text(encoding="utf-8")
        assert result.count("input wire clk_sdram") == 1
        assert result.count("u_astra_sdram_bridge") == 1
        assert result.count("u_astra_sdram_controller") == 1
        assert "s3_axi_awready  (sdram_axi_awready)" in result
        assert "O_sdram_clk" in result and "IO_sdram_dq" in result
    print("SparrowRV SDRAM patch tests: PASS")
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
