#!/usr/bin/env python3
"""Regression test for the Gowin PNR report parser."""
from __future__ import annotations

import json
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def main() -> int:
    with tempfile.TemporaryDirectory() as directory:
        root = Path(directory)
        design = {
            "modules": {
                "top": {
                    "cells": {
                        "pll_sys": {"type": "rPLL"},
                        "pll_hdmi": {"type": "rPLL"},
                        "lut": {"type": "LUT4"},
                        "ram": {"type": "DP"},
                    }
                }
            }
        }
        (root / "pnr.json").write_text(json.dumps(design), encoding="utf-8")
        (root / "pnr.log").write_text(
            "Info: Max frequency for clock                  'clk_sys': 39.06 MHz (PASS at 27.00 MHz)\n"
            "Info: Max frequency for clock 'u_hdmi_video.pixel_clock': 142.33 MHz (PASS at 27.00 MHz)\n",
            encoding="utf-8",
        )
        result = subprocess.run(
            [sys.executable, str(ROOT / "fpga/tools/check_gowin_resources.py"),
             str(root / "pnr.json"), str(root / "pnr.log")],
            capture_output=True, text=True, check=False,
        )
        if result.returncode != 0:
            raise AssertionError(f"PNR report parser rejected valid report:\n{result.stdout}\n{result.stderr}")
        if "Gowin resource/timing budget: PASS" not in result.stdout:
            raise AssertionError("PNR parser did not report success")
    print("Gowin PNR report parser: PASS")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
