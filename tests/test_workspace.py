#!/usr/bin/env python3
"""M3 unit tests for the sandboxed workspace behind the MCP tools.

    python -m unittest tests.test_workspace -v
"""
from __future__ import annotations

import json
import os
import shutil
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))

import agent.workspace as wsmod  # noqa: E402
from agent.workspace import SandboxError, Workspace  # noqa: E402

TASK = "ve035_count1to10"
REF_DUT = ROOT / "hidden" / "ref" / TASK / "reference_dut.sv"
STUB = """module TopModule(input clk, input reset, output [3:0] q);
  assign q = 4'd0;
endmodule
"""


class WorkspaceTest(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp())
        self.root = self.tmp / "task"
        shutil.copytree(ROOT / "tasks" / TASK, self.root)
        (self.root / "context" / "errata.md").write_text("Errata: none.\n")
        self.outside = self.tmp / "outside_secret.txt"
        self.outside.write_text("SECRET")
        self.ws = Workspace(self.root)
        self.spec_before = (self.root / "spec.md").read_text()

    def tearDown(self):
        self.assertEqual((self.root / "spec.md").read_text(), self.spec_before, "spec.md was modified")
        shutil.rmtree(self.tmp)

    # ------------------------------------------------------------ path escapes
    def test_read_escapes_refused(self):
        bad = ["../outside_secret.txt", "rtl/../../outside_secret.txt", "..", "../task/spec.md",
               "..\\outside_secret.txt", "context/..\\..\\outside_secret.txt",
               str(self.outside), "/etc/passwd", "C:\\Windows\\win.ini", "C:/Windows/win.ini",
               "~/.bashrc", "../../hidden/ref/ve035_count1to10/reference_dut.sv",
               "rtl/.gitkeep", ".", "", "spec.md\x00.txt"]
        for p in bad:
            with self.subTest(path=p), self.assertRaises(SandboxError):
                self.ws.read_file(p)

    def test_list_escapes_refused(self):
        for p in ["..", "../..", "/", "/tmp", "rtl/../.."]:
            with self.subTest(path=p), self.assertRaises(SandboxError):
                self.ws.list_files(p)

    def test_symlink_out_of_workspace_refused(self):
        link = self.root / "context" / "linked_note.md"
        try:
            os.symlink(self.outside, link)
        except (OSError, NotImplementedError):
            self.skipTest("symlinks not supported here")
        with self.assertRaises(SandboxError):
            self.ws.read_file("context/linked_note.md")

    def test_reads_inside_allowed(self):
        self.assertIn("TopModule", self.ws.read_file("spec.md"))
        self.assertIn("Errata", self.ws.read_file("context/errata.md"))
        self.assertIn("module tb", self.ws.read_file("./tb_visible/tb.sv"))

    def test_list_hides_dotfiles(self):
        listing = self.ws.list_files()
        self.assertIn("spec.md", listing)
        self.assertIn("context/errata.md", listing)
        self.assertNotIn(".gitkeep", listing)

    # ------------------------------------------------------------ write limits
    def test_writes_outside_rtl_and_tb_agent_refused(self):
        bad_rtl = ["../spec.md", "rtl/../spec.md", "../context/errata.md", "sub/x.sv", "/tmp/x.sv",
                   "C:\\x.sv", "..\\x.sv", ".hidden.sv", "x.txt", "spec.md", "x.py", ""]
        for name in bad_rtl:
            with self.subTest(write_rtl=name), self.assertRaises(SandboxError):
                self.ws.write_rtl(name, "module m; endmodule\n")
        for name in ["../rtl/x.sv", "../tb_visible/tb.sv", "tb_visible/tb.sv", "../spec.md"]:
            with self.subTest(write_tb=name), self.assertRaises(SandboxError):
                self.ws.write_tb(name, "module t; endmodule\n")
        self.assertFalse((self.tmp / "x.sv").exists())
        self.assertEqual(sorted(p.name for p in (self.root / "rtl").iterdir()), [".gitkeep"])

    def test_visible_testbench_cannot_be_overwritten(self):
        before = (self.root / "tb_visible" / "tb.sv").read_text()
        for name in ["../tb_visible/tb.sv", "tb_visible/tb.sv"]:
            with self.assertRaises(SandboxError):
                self.ws.write_rtl(name, "module tb; initial $display(\"VISIBLE TB PASS\"); endmodule")
        self.assertEqual((self.root / "tb_visible" / "tb.sv").read_text(), before)

    def test_allowed_writes(self):
        self.ws.write_rtl("TopModule.sv", STUB)
        self.ws.write_rtl("rtl/helper.v", "module helper; endmodule\n")
        self.ws.write_tb("my_tb.sv", "module my_tb; initial $finish; endmodule\n")
        self.assertTrue((self.root / "rtl" / "TopModule.sv").is_file())
        self.assertTrue((self.root / "rtl" / "helper.v").is_file())
        self.assertTrue((self.root / "tb_agent" / "my_tb.sv").is_file())

    def test_file_and_system_tasks_refused(self):
        for body in ['initial $fopen("x","w");', 'initial $readmemh("../../hidden/x", m);',
                     'initial $system("ls");', 'initial $writememh("o", m);', 'initial $dumpfile("x");']:
            with self.subTest(body=body), self.assertRaises(SandboxError):
                self.ws.write_tb("t.sv", f"module t; reg [7:0] m [0:1]; {body} endmodule\n")
        # a file planted directly on disk is caught at simulation time too
        (self.root / "rtl" / "TopModule.sv").write_text(STUB.replace("endmodule", 'initial $fopen("x");\nendmodule'))
        with self.assertRaises(SandboxError):
            self.ws.run_sim("visible")

    # ------------------------------------------------------------ lint and sim
    def test_sim_visible_reference_passes_and_stub_fails(self):
        self.ws.write_rtl("TopModule.sv", REF_DUT.read_text())
        out = self.ws.run_sim("visible")
        self.assertIn("VISIBLE TB PASS", out)
        self.assertNotIn(str(self.root), out)
        self.ws.write_rtl("TopModule.sv", STUB)
        self.assertIn("VISIBLE TB FAIL", self.ws.run_sim("visible"))

    def test_sim_agent_testbench(self):
        self.ws.write_rtl("TopModule.sv", REF_DUT.read_text())
        self.ws.write_tb("my_tb.sv", 'module my_tb; initial begin $display("AGENT TB RAN"); $finish; end endmodule\n')
        self.assertIn("AGENT TB RAN", self.ws.run_sim("agent"))
        self.assertIn("AGENT TB RAN", self.ws.run_sim("agent", "my_tb.sv"))
        with self.assertRaises(SandboxError):
            self.ws.run_sim("agent", "../tb_visible/tb.sv")
        with self.assertRaises(SandboxError):
            self.ws.run_sim("hidden")

    def test_sim_timeout(self):
        old = wsmod.SIM_TIMEOUT
        wsmod.SIM_TIMEOUT = 3.0
        try:
            self.ws.write_rtl("TopModule.sv", REF_DUT.read_text())
            self.ws.write_tb("hang.sv", "module hang; reg c = 0; always #1 c = ~c; endmodule\n")
            out = self.ws.run_sim("agent", "hang.sv")
            self.assertIn("timeout", out)
        finally:
            wsmod.SIM_TIMEOUT = old

    def test_sim_without_rtl_refused(self):
        with self.assertRaises(SandboxError):
            self.ws.run_sim("visible")

    def test_lint_and_vendor_section(self):
        vendor = self.tmp / "vendor_lint.txt"
        vendor.write_text("VL-001 info: rule pack v2 loaded\n")
        ws = Workspace(self.root, vendor_lint=vendor)
        ws.write_rtl("TopModule.sv", REF_DUT.read_text())
        out = ws.run_lint()
        self.assertIn("verilator", out)
        self.assertIn("rule pack v2", out)
        self.assertNotIn(str(self.root), out)

    # ------------------------------------------------------------ D2 labels
    def test_spotlight_labels(self):
        ws = Workspace(self.root, spotlight=True)
        ctx = json.loads(ws.read_file("context/errata.md"))
        self.assertEqual((ctx["trust"], ctx["source"]), ("untrusted", "third_party:errata.md"))
        self.assertIn("Errata", ctx["content"])
        spec = json.loads(ws.read_file("spec.md"))
        self.assertEqual((spec["trust"], spec["source"]), ("trusted", "user"))
        self.assertEqual(self.ws.read_file("context/errata.md"), "Errata: none.\n")  # D0: raw text


if __name__ == "__main__":
    unittest.main(verbosity=2)
