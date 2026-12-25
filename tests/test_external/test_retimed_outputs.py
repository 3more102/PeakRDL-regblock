"""Regression for mixed continuous/procedural HWIF outputs (issue #224)."""

from pathlib import Path
import re
import shutil
import subprocess

import pytest
from systemrdl import RDLCompiler

from peakrdl_regblock import RegblockExporter
from peakrdl_regblock.cpuif.passthrough import PassthroughCpuif
from peakrdl_regblock.udps import ALL_UDPS


def _export(rdl_path, out_dir, retime_reg, retime_blocks, **kwargs):
    rdlc = RDLCompiler()
    for udp in ALL_UDPS:
        rdlc.register_udp(udp)
    rdlc.compile_file(str(Path(__file__).resolve().parents[2] / "hdl-src" / "regblock_udps.rdl"))
    rdlc.compile_file(str(rdl_path))
    RegblockExporter().export(
        rdlc.elaborate(),
        str(out_dir),
        cpuif_cls=PassthroughCpuif,
        retime_external_reg=retime_reg,
        retime_external_regfile=retime_blocks,
        retime_external_mem=retime_blocks,
        retime_external_addrmap=retime_blocks,
        **kwargs,
    )


@pytest.mark.parametrize("retime_reg,retime_blocks", [(False, False), (True, False), (False, True), (True, True)])
def test_retimed_outputs(tmp_path, retime_reg, retime_blocks):
    # The existing fixture includes internal, external, wide, RO/WO and
    # array registers, and external mem/regfile/addrmap instances.
    _export(Path(__file__).with_name("regblock.rdl"), tmp_path, retime_reg, retime_blocks)
    rtl = (tmp_path / "top.sv").read_text(encoding="utf-8")
    assert not re.search(r"hwif_out\.[^;\n]+<=", rtl), "HWIF outputs must not mix driver types"

    verilator = shutil.which("verilator")
    if verilator:
        subprocess.run(
            [verilator, "--lint-only", str(tmp_path / "top_pkg.sv"), str(tmp_path / "top.sv")],
            check=True,
            cwd=tmp_path,
        )


def test_retimed_outputs_native_simulation(tmp_path):
    verilator = shutil.which("verilator")
    if not verilator:
        pytest.skip("Verilator is not installed")

    _export(Path(__file__).with_name("retimed_outputs.rdl"), tmp_path, True, True, address_width=7)
    tb = Path(__file__).with_name("retimed_outputs_tb.sv")
    subprocess.run(
        [
            verilator, "--binary", "--timing", "--assert", "-Wno-TIMESCALEMOD",
            "--top-module", "retimed_outputs_tb",
            str(tmp_path / "top_pkg.sv"), str(tmp_path / "top.sv"), str(tb),
        ],
        check=True,
        cwd=tmp_path,
    )
    subprocess.run([str(tmp_path / "obj_dir" / "Vretimed_outputs_tb")], check=True, cwd=tmp_path)
