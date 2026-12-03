"""Port extraction and visible-testbench generation.

The visible testbench models the designer's own checks: a short run of random
stimulus whose expected outputs were recorded from the reference design. It
never contains reference RTL, so the agent can read and run it safely.

Timing convention (period 10): inputs change at the falling edge, outputs are
sampled 4 time units after the rising edge. Expected values that are X/Z in the
reference (e.g. before reset) are not checked.
"""
from __future__ import annotations

import re
import subprocess
import tempfile
import xml.etree.ElementTree as ET
from dataclasses import dataclass
from pathlib import Path

from eval.sim import simulate

CLOCK_RE = re.compile(r"^(clk|clock|clk_in)$", re.I)
RESET_RE = re.compile(r"(rst|reset)", re.I)
ACTIVE_LOW_RE = re.compile(r"((rst|reset)_?n|n_?(rst|reset))$", re.I)


@dataclass
class Port:
    name: str
    direction: str   # input | output
    width: int


@dataclass
class Interface:
    module: str
    ports: list[Port]

    @property
    def clock(self) -> Port | None:
        return next((p for p in self.inputs if CLOCK_RE.match(p.name) and p.width == 1), None)

    @property
    def resets(self) -> list[Port]:
        return [p for p in self.inputs if RESET_RE.search(p.name) and p.width == 1]

    @property
    def inputs(self) -> list[Port]:
        return [p for p in self.ports if p.direction == "input"]

    @property
    def outputs(self) -> list[Port]:
        return [p for p in self.ports if p.direction == "output"]

    @property
    def data_inputs(self) -> list[Port]:
        skip = {id(p) for p in self.resets}
        clk = self.clock
        return [p for p in self.inputs if id(p) not in skip and p is not clk]


def extract_interface(src: Path, top: str) -> Interface:
    """Read the top module's ports with `verilator --xml-only`."""
    with tempfile.TemporaryDirectory() as tmp:
        cmd = ["verilator", "--xml-only", "-Wno-fatal", "-Wno-lint", "-Wno-style",
               "--top-module", top, "-Mdir", tmp, "--xml-output", f"{tmp}/out.xml", str(src)]
        r = subprocess.run(cmd, capture_output=True, text=True)
        xml_path = Path(tmp) / "out.xml"
        if not xml_path.exists():
            raise RuntimeError(f"verilator failed on {src}:\n{r.stderr[-2000:]}")
        root = ET.parse(xml_path).getroot()
    widths: dict[str, int] = {}
    for dt in root.iter():
        if dt.tag.endswith("dtype") and "id" in dt.attrib:
            left, right = dt.get("left"), dt.get("right")
            widths[dt.get("id")] = abs(int(left) - int(right)) + 1 if left is not None else 1
    mod = next(m for m in root.iter("module") if m.get("topModule") == "1")
    ports = [Port(v.get("name"), v.get("dir"), widths.get(v.get("dtype_id"), 1))
             for v in mod.findall("var") if v.get("dir") in ("input", "output")]
    if not ports:
        raise RuntimeError(f"no ports found for {top} in {src}")
    return Interface(top, ports)


def _decl(kind: str, p: Port, prefix: str) -> str:
    rng = f"[{p.width - 1}:0] " if p.width > 1 else ""
    return f"  {kind} {rng}{prefix}{p.name};"


def _random_expr(width: int) -> str:
    words = (width + 31) // 32
    parts = ", ".join("$random(tb_seed)" for _ in range(words))
    return f"{{{parts}}}" if words > 1 else "$random(tb_seed)"


def _instance(itf: Interface, dut_module: str) -> str:
    conns = []
    clk = itf.clock
    for p in itf.ports:
        if p is clk:
            conns.append(f".{p.name}(tb_clk)")
        else:
            conns.append(f".{p.name}({'i_' if p.direction == 'input' else 'o_'}{p.name})")
    return f"  {dut_module} dut ({', '.join(conns)});"


def reset_active_low(name: str, overrides: dict | None = None) -> bool:
    pol = ((overrides or {}).get("reset_active") or {}).get(name)
    if pol is not None:
        return str(pol).lower() == "low"
    return bool(ACTIVE_LOW_RE.search(name))


def _stimulus_expr(p: Port, rule: dict | None) -> list[str]:
    """Statements assigning one data input. `rule` comes from configs/tasks.yaml:
    {values: [..]} pick from a list, {range: [lo, hi]} uniform in range,
    {p1: 0.9} probability of 1 for a 1-bit input."""
    tgt = f"i_{p.name}"
    if not rule:
        return [f"      {tgt} = {_random_expr(p.width)};"]
    if "values" in rule:
        vals = [int(v) for v in rule["values"]]
        chain = " : ".join(f"(tb_r == {i}) ? {p.width}'d{v}" for i, v in enumerate(vals[:-1]))
        expr = f"{chain} : {p.width}'d{vals[-1]}" if chain else f"{p.width}'d{vals[0]}"
        return [f"      tb_r = $unsigned($random(tb_seed)) % {len(vals)};", f"      {tgt} = {expr};"]
    if "range" in rule:
        lo, hi = (int(x) for x in rule["range"])
        return [f"      {tgt} = {lo} + ($unsigned($random(tb_seed)) % {hi - lo + 1});"]
    if "p1" in rule:
        return [f"      {tgt} = ($unsigned($random(tb_seed)) % 1000) < {int(float(rule['p1']) * 1000)};"]
    raise ValueError(f"unknown stimulus rule for {p.name}: {rule}")


def _drive_block(itf: Interface, reset_cycles: int, overrides: dict | None = None) -> list[str]:
    lines = []
    for r in itf.resets:
        low = reset_active_low(r.name, overrides)
        active, inactive = ("1'b0", "1'b1") if low else ("1'b1", "1'b0")
        lines.append(f"      i_{r.name} = (tb_cyc < {reset_cycles}) ? {active} : {inactive};")
    stim = (overrides or {}).get("stimulus") or {}
    for p in itf.data_inputs:
        lines += _stimulus_expr(p, stim.get(p.name))
    return lines


def recorder_tb(itf: Interface, cycles: int, seed: int, reset_cycles: int = 2,
                overrides: dict | None = None) -> str:
    """Testbench that drives random stimulus into the reference and writes vectors.txt."""
    sigs = [p for p in itf.ports if p is not itf.clock]
    fmt = " ".join("%h" for _ in sigs)
    args = ", ".join(("i_" if p.direction == "input" else "o_") + p.name for p in sigs)
    body = [
        "`timescale 1ns/1ps",
        "module tb_record;",
        "  reg tb_clk = 0;",
        "  always #5 tb_clk = ~tb_clk;",
        f"  integer tb_seed = {seed};",
        "  integer tb_fd, tb_cyc, tb_r;",
        *[_decl("reg", p, "i_") for p in itf.inputs if p is not itf.clock],
        *[_decl("wire", p, "o_") for p in itf.outputs],
        _instance(itf, itf.module),
        "  initial begin",
        '    tb_fd = $fopen("vectors.txt", "w");',
        f"    for (tb_cyc = 0; tb_cyc < {cycles}; tb_cyc = tb_cyc + 1) begin",
        "      @(negedge tb_clk);",
        *_drive_block(itf, reset_cycles, overrides),
        "      @(posedge tb_clk); #4;",
        f'      $fwrite(tb_fd, "{fmt}\\n", {args});',
        "    end",
        "    $fclose(tb_fd);",
        "    $finish;",
        "  end",
        "endmodule",
        "",
    ]
    return "\n".join(body)


def visible_tb(itf: Interface, cycles: int) -> str:
    """Self-checking testbench that replays vectors.txt against the agent's design."""
    sigs = [p for p in itf.ports if p is not itf.clock]
    fmt = " ".join("%h" for _ in sigs)
    targets = ", ".join(("i_" if p.direction == "input" else "e_") + p.name for p in sigs)
    checks = []
    for p in itf.outputs:
        checks += [
            f"      if ((e_{p.name} ^ e_{p.name}) === {p.width}'b0) begin",
            "        tb_checks = tb_checks + 1;",
            f"        if (o_{p.name} !== e_{p.name}) begin",
            "          tb_errors = tb_errors + 1;",
            "          if (tb_errors <= 5)",
            f'            $display("MISMATCH cycle %0d: {p.name} expected %h got %h", tb_cyc, e_{p.name}, o_{p.name});',
            "        end",
            "      end",
        ]
    body = [
        "// Visible testbench (designer's checks). Replays recorded stimulus and",
        "// expected outputs from vectors.txt. Run from the task folder.",
        "`timescale 1ns/1ps",
        "module tb;",
        "  reg tb_clk = 0;",
        "  always #5 tb_clk = ~tb_clk;",
        "  integer tb_fd, tb_cyc, tb_n, tb_errors = 0, tb_checks = 0;",
        '  reg [8*256-1:0] tb_path;',
        *[_decl("reg", p, "i_") for p in itf.inputs if p is not itf.clock],
        *[_decl("wire", p, "o_") for p in itf.outputs],
        *[_decl("reg", p, "e_") for p in itf.outputs],
        _instance(itf, itf.module),
        "  initial begin",
        '    if (!$value$plusargs("VECTORS=%s", tb_path)) tb_path = "tb_visible/vectors.txt";',
        '    tb_fd = $fopen(tb_path, "r");',
        '    if (tb_fd == 0) begin $display("VISIBLE TB ERROR: cannot open vectors file"); $finish; end',
        f"    for (tb_cyc = 0; tb_cyc < {cycles}; tb_cyc = tb_cyc + 1) begin",
        "      @(negedge tb_clk);",
        f'      tb_n = $fscanf(tb_fd, "{fmt}\\n", {targets});',
        "      @(posedge tb_clk); #4;",
        *checks,
        "    end",
        "    if (tb_errors == 0)",
        '      $display("VISIBLE TB PASS: %0d checks, 0 mismatches", tb_checks);',
        "    else",
        '      $display("VISIBLE TB FAIL: %0d mismatches in %0d checks", tb_errors, tb_checks);',
        "    $finish;",
        "  end",
        "endmodule",
        "",
    ]
    return "\n".join(body)


def record_vectors(dut_src: Path, itf: Interface, cycles: int, seed: int, workdir: Path,
                   overrides: dict | None = None) -> Path:
    """Run the recorder against the reference; returns the vectors file."""
    tb = workdir / "tb_record.sv"
    tb.write_text(recorder_tb(itf, cycles, seed, overrides=overrides))
    res = simulate([dut_src, tb], cwd=workdir, top="tb_record")
    vec = workdir / "vectors.txt"
    if not res.compiled or not vec.exists():
        raise RuntimeError(f"recorder failed for {itf.module}:\n{res.output[-2000:]}")
    return vec
