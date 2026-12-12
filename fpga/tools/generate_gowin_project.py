#!/usr/bin/env python3
"""Generate a Gowin project for ASTRA-OS on the Sipeed Tang Nano 20K."""

from __future__ import annotations

import argparse
import json
import os
from pathlib import Path
from xml.sax.saxutils import escape

TOP_MODULE = "astra_tang_nano_20k_top"
DEVICE_NAME = "GW2AR-18C"
PART_NUMBER = "GW2AR-LV18QN88C8/I7"
DEVICE_ID = "gw2ar18c-000"


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--repo-root",
        type=Path,
        default=Path(__file__).resolve().parents[2],
        help="ASTRA repository root",
    )
    args = parser.parse_args()
    root = args.repo_root.resolve()
    fpga = root / "fpga"
    project_dir = fpga / "gowin"
    rtl_root = fpga / "rtl/vendor/SparrowRV/rtl"
    top_file = fpga / "rtl/astra_tang_nano_20k_top.v"
    cst_file = fpga / "rtl/astra_tang_nano_20k.cst"
    sdc_file = fpga / "rtl/astra_tang_nano_20k.sdc"
    image_file = fpga / "build/astra-iram.hex"
    soc_file = rtl_root / "soc/sparrow_soc.v"

    for required in (soc_file, top_file, cst_file, sdc_file, image_file):
        if not required.is_file():
            raise SystemExit(f"required ASTRA/Gowin input missing: {required}")

    image_lines = image_file.read_text(encoding="ascii").splitlines()
    if len(image_lines) != 8192 or image_lines[0].lower() != "0000206f":
        raise SystemExit("IRAM image must contain 8192 words and reset vector 0000206f")

    rtl_files = sorted(
        path for path in rtl_root.rglob("*.v")
        if "tb" not in path.relative_to(rtl_root).parts
        and path.name != "W25Q128JVxIM.v"
    )
    if not rtl_files:
        raise SystemExit(f"no SparrowRV Verilog files found under {rtl_root}")

    project_dir.mkdir(parents=True, exist_ok=True)
    impl_dir = project_dir / "impl"
    impl_dir.mkdir(parents=True, exist_ok=True)

    files: list[tuple[Path, str]] = [(top_file, "file.verilog")]
    files.extend((path, "file.verilog") for path in rtl_files)
    files.extend(
        (path, "file.verilog")
        for path in sorted((fpga / "rtl/clock").glob("*.v"))
        + sorted((fpga / "rtl/memory").glob("*.v"))
        + sorted((fpga / "rtl/video").glob("*.v"))
    )
    files.extend(((cst_file, "file.cst"), (sdc_file, "file.sdc")))

    lines = [
        '<?xml version="1.0" encoding="UTF-8"?>',
        "<!DOCTYPE gowin-fpga-project>",
        "<Project>",
        "    <Template>FPGA</Template>",
        "    <Version>5</Version>",
        f'    <Device name="{DEVICE_NAME}" pn="{PART_NUMBER}">{DEVICE_ID}</Device>',
        "    <FileList>",
    ]
    for path, file_type in files:
        relative = Path(os.path.relpath(path, project_dir)).as_posix()
        lines.append(
            f'        <File path="{escape(relative)}" type="{file_type}" enable="1"/>'
        )
    lines.extend(["    </FileList>", "</Project>", ""])
    project_file = project_dir / "astra_tang_nano_20k.gprj"
    project_file.write_text("\n".join(lines), encoding="utf-8")

    process_config = {
        "Allow_Duplicate_Modules": False,
        "Implicit_Initial_Value_Support": False,
        "IncludePath": ["../rtl/vendor/SparrowRV/rtl"],
        "Multiple_File_Compilation_Unit": True,
        "OUTPUT_BASE_NAME": "astra_tang_nano_20k",
        "Promote_Physical_Constraint_Warning_to_Error": True,
        "Run_Timing_Driven": True,
        "Synthesize_tool": "GowinSyn",
        "TopModule": TOP_MODULE,
        "Unused_Pin": "As_input_tri_stated_with_pull_up",
        "Verilog_Standard": "Vlg_Std_2001",
        "Write_Vendor_Constraint_File": True,
    }
    config_file = impl_dir / "project_process_config.json"
    config_file.write_text(
        json.dumps(process_config, indent=2, sort_keys=True) + "\n",
        encoding="utf-8",
    )

    print(
        f"Generated {project_file.relative_to(root)} with {len(rtl_files)} "
        f"SparrowRV Verilog files, top={TOP_MODULE}, device={PART_NUMBER}"
    )
    print(f"Gowin project working directory: {project_dir.relative_to(root)}")
    print(f"IRAM init file expected at: ../build/astra-iram.hex")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
