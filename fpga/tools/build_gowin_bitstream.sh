#!/usr/bin/env bash
set -euo pipefail

FPGA_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$FPGA_DIR/gowin"

RTL_DIR="../rtl/vendor/SparrowRV/rtl"
RTL_FILES=()
while IFS= read -r file; do
    RTL_FILES+=("$file")
done < <(find "$RTL_DIR" -type f -name '*.v' ! -path '*/tb/*' ! -name 'W25Q128JVxIM.v' | sort)
RTL_FILES+=("../rtl/clock/astra_sdram_clock.v")
RTL_FILES+=("../rtl/clock/gowin_rpll_blackbox.v")
RTL_FILES+=("../rtl/memory/astra_sdram_axi_bridge.v")
RTL_FILES+=("../rtl/memory/sdram.v")
RTL_FILES+=("../rtl/video/astra_tmds_encoder.v")
RTL_FILES+=("../rtl/video/astra_dvi_tx.v")
RTL_FILES+=("../rtl/video/astra_hdmi_video.v")
RTL_FILES+=("../rtl/video/astra_hdmi_desktop.v")

if [[ ! -s ../build/astra-iram.hex ]]; then
    echo "Missing ../build/astra-iram.hex; build the RV32 firmware first." >&2
    exit 1
fi
if printf "%s\n" "${RTL_FILES[@]}" | grep -q "W25Q128JVxIM.v"; then
    echo "Behavioral flash simulation model must not be synthesized." >&2
    exit 1
fi
if [[ ${#RTL_FILES[@]} -eq 0 ]]; then
    echo "No SparrowRV Verilog source files found." >&2
    exit 1
fi

printf "Synthesizing %d SparrowRV RTL files (behavioral flash model excluded).\n" "${#RTL_FILES[@]}"
yosys -p "read_verilog -I$RTL_DIR ${RTL_FILES[*]} ../rtl/astra_tang_nano_20k_top.v; hierarchy -check -top astra_tang_nano_20k_top; synth_gowin -top astra_tang_nano_20k_top -family gw2a -nowidelut -json ../build/astra.json"

nextpnr-himbaechel \
    --json ../build/astra.json \
    --write ../build/astra-pnr.json \
    --device GW2AR-LV18QN88C8/I7 \
    --vopt family=GW2A-18C \
    --vopt cst=../rtl/astra_tang_nano_20k.cst \
    --freq 27 2>&1 | tee ../build/astra-pnr.log

python3 ../tools/check_gowin_resources.py ../build/astra-pnr.json ../build/astra-pnr.log

gowin_pack -d GW2A-18C -o ../build/astra_tang_nano_20k.fs ../build/astra-pnr.json

test -s ../build/astra_tang_nano_20k.fs
printf 'ASTRA bitstream generated: %s\n' "$FPGA_DIR/build/astra_tang_nano_20k.fs"
