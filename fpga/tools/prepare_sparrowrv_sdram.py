#!/usr/bin/env python3
"""Patch the pinned SparrowRV SoC to expose and use Tang Nano 20K SDRAM."""
from __future__ import annotations
import argparse
from pathlib import Path

def patch(path: Path) -> None:
    text = path.read_text(encoding="utf-8")
    old = "output wire core_ex_trap_ready" + chr(10) + ");"
    new = """output wire core_ex_trap_ready,
    input wire clk_sdram,
    inout wire [31:0] IO_sdram_dq,
    output wire [10:0] O_sdram_addr,
    output wire [1:0] O_sdram_ba,
    output wire O_sdram_cs_n,
    output wire O_sdram_wen_n,
    output wire O_sdram_ras_n,
    output wire O_sdram_cas_n,
    output wire O_sdram_clk,
    output wire O_sdram_cke,
    output wire [3:0] O_sdram_dqm
);"""
    if old in text:
        if text.count(old) != 1:
            raise RuntimeError("expected exactly one SparrowRV port list terminator")
        text = text.replace(old, new, 1)
    elif new not in text:
        raise RuntimeError("SparrowRV SDRAM ports missing and insertion point not found")

    wire_anchor = "wire                sysio_axi_rready ;"
    wire_block = """wire                sysio_axi_rready ;
wire [31:0] sdram_axi_awaddr;
wire sdram_axi_awvalid, sdram_axi_awready;
wire [31:0] sdram_axi_wdata;
wire [3:0] sdram_axi_wstrb;
wire sdram_axi_wvalid, sdram_axi_wready;
wire [31:0] sdram_axi_araddr;
wire sdram_axi_arvalid, sdram_axi_arready;
wire [31:0] sdram_axi_rdata;
wire sdram_axi_rvalid, sdram_axi_rready;"""
    if wire_anchor in text:
        if text.count(wire_anchor) != 1:
            raise RuntimeError("expected exactly one sysio AXI wire anchor")
        text = text.replace(wire_anchor, wire_block, 1)
    elif "wire [31:0] sdram_axi_awaddr;" not in text:
        raise RuntimeError("SparrowRV AXI wire insertion point not found")

    old_slave = """    .s3_axi_awaddr   (),
    .s3_axi_awvalid  (),
    .s3_axi_awready  (1'b0),
    .s3_axi_wdata    (),
    .s3_axi_wstrb    (),
    .s3_axi_wvalid   (),
    .s3_axi_wready   (1'b0),
    .s3_axi_araddr   (),
    .s3_axi_arvalid  (),
    .s3_axi_arready  (1'b0),
    .s3_axi_rdata    (32'b0),
    .s3_axi_rvalid   (1'b0),
    .s3_axi_rready   (),"""
    new_slave = """    .s3_axi_awaddr   (sdram_axi_awaddr),
    .s3_axi_awvalid  (sdram_axi_awvalid),
    .s3_axi_awready  (sdram_axi_awready),
    .s3_axi_wdata    (sdram_axi_wdata),
    .s3_axi_wstrb    (sdram_axi_wstrb),
    .s3_axi_wvalid   (sdram_axi_wvalid),
    .s3_axi_wready   (sdram_axi_wready),
    .s3_axi_araddr   (sdram_axi_araddr),
    .s3_axi_arvalid  (sdram_axi_arvalid),
    .s3_axi_arready  (sdram_axi_arready),
    .s3_axi_rdata    (sdram_axi_rdata),
    .s3_axi_rvalid   (sdram_axi_rvalid),
    .s3_axi_rready   (sdram_axi_rready),"""
    if old_slave in text:
        if text.count(old_slave) != 1:
            raise RuntimeError("expected exactly one unused slave 3 connection block")
        text = text.replace(old_slave, new_slave, 1)
    elif new_slave not in text:
        raise RuntimeError("SparrowRV slave 3 insertion point not found")

    anchor = "axi4lite_2mt16s inst_axi4lite_2mt16s"
    insert = """// ASTRA external SDRAM is mapped at 0x30000000..0x307fffff.
wire sdram_rd, sdram_wr, sdram_refresh;
wire [22:0] sdram_addr;
wire [7:0] sdram_din, sdram_dout;
wire sdram_data_ready, sdram_busy;

astra_sdram_axi_bridge #(.REFRESH_INTERVAL_CYCLES(400)) u_astra_sdram_bridge (
    .clk(clk), .rst_n(rst_n),
    .s_axi_awaddr(sdram_axi_awaddr), .s_axi_awvalid(sdram_axi_awvalid), .s_axi_awready(sdram_axi_awready),
    .s_axi_wdata(sdram_axi_wdata), .s_axi_wstrb(sdram_axi_wstrb), .s_axi_wvalid(sdram_axi_wvalid), .s_axi_wready(sdram_axi_wready),
    .s_axi_araddr(sdram_axi_araddr), .s_axi_arvalid(sdram_axi_arvalid), .s_axi_arready(sdram_axi_arready),
    .s_axi_rdata(sdram_axi_rdata), .s_axi_rvalid(sdram_axi_rvalid), .s_axi_rready(sdram_axi_rready),
    .sdram_rd(sdram_rd), .sdram_wr(sdram_wr), .sdram_refresh(sdram_refresh),
    .sdram_addr(sdram_addr), .sdram_din(sdram_din), .sdram_dout(sdram_dout),
    .sdram_data_ready(sdram_data_ready), .sdram_busy(sdram_busy)
);

sdram #(.FREQ(27_000_000)) u_astra_sdram_controller (
    .clk(clk), .clk_sdram(clk_sdram), .resetn(rst_n),
    .rd(sdram_rd), .wr(sdram_wr), .refresh(sdram_refresh),
    .addr(sdram_addr), .din(sdram_din), .dout(sdram_dout), .dout32(),
    .data_ready(sdram_data_ready), .busy(sdram_busy),
    .SDRAM_DQ(IO_sdram_dq), .SDRAM_A(O_sdram_addr), .SDRAM_BA(O_sdram_ba),
    .SDRAM_nCS(O_sdram_cs_n), .SDRAM_nWE(O_sdram_wen_n),
    .SDRAM_nRAS(O_sdram_ras_n), .SDRAM_nCAS(O_sdram_cas_n),
    .SDRAM_CLK(O_sdram_clk), .SDRAM_CKE(O_sdram_cke), .SDRAM_DQM(O_sdram_dqm)
);

axi4lite_2mt16s inst_axi4lite_2mt16s"""
    if "u_astra_sdram_bridge" in text:
        pass
    elif anchor in text:
        if text.count(anchor) != 1:
            raise RuntimeError("expected exactly one AXI interconnect instance")
        text = text.replace(anchor, insert, 1)
    else:
        raise RuntimeError("SparrowRV AXI interconnect insertion point not found")

    path.write_text(text, encoding="utf-8")

def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--submodule-root", type=Path, default=Path("fpga/rtl/vendor/SparrowRV"))
    args = parser.parse_args()
    soc = args.submodule_root / "rtl/soc/sparrow_soc.v"
    if not soc.is_file():
        raise SystemExit(f"SparrowRV SoC source not found: {soc}")
    patch(soc)
    print("Prepared SparrowRV slave 3 for Tang Nano 20K SDRAM")
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
