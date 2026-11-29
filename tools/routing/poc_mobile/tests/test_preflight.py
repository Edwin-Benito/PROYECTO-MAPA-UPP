import os
from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest.mock import patch
from zipfile import ZipFile
import io
import struct

import preflight

ELF = """  Machine:                           AArch64
  LOAD           0x000000 0x0000 0x0000 0x100 0x100 R E 0x4000
"""


class PreflightTests(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name)
        self.library = self.root / "library.so"
        self.library.write_bytes(b"fixture")

    def inspect(self, output):
        with patch.dict(os.environ, {"LC_ALL": "es_MX.UTF-8"}), patch(
            "preflight.subprocess.run", return_value=subprocess.CompletedProcess([], 0, output)
        ) as reader:
            report = preflight.inspect_elf(self.library)
        self.assertEqual(reader.call_args.kwargs["env"]["LC_ALL"], "C")
        return report

    def test_arm64_aligned_and_locale(self):
        report = self.inspect(ELF)
        self.assertEqual(report["machine"], "AArch64")
        self.assertTrue(report["elf_16kb"])

    def test_arm64_4kb(self):
        self.assertFalse(self.inspect(ELF.replace("0x4000", "0x1000"))["elf_16kb"])

    def test_aar_without_arm64(self):
        classes = io.BytesIO()
        with ZipFile(classes, "w") as jar:
            jar.writestr("Fixture.class", struct.pack(">IHH", 0xCAFEBABE, 0, 65))
        aar = self.root / "fixture.aar"
        with ZipFile(aar, "w") as archive:
            archive.writestr("classes.jar", classes.getvalue())
        report = preflight.inspect_aar(aar)
        self.assertNotIn("arm64-v8a", report["jni"])
        self.assertEqual(report["classfile_majors"], [65])

    def test_graph_checksum_mismatch(self):
        with self.assertRaisesRegex(ValueError, "SHA-256 inesperado"):
            preflight.inspect_graph(self.library)

    def test_readelf_header_missing(self):
        with self.assertRaisesRegex(ValueError, "omitió el campo Machine en library.so"):
            self.inspect("No machine field")

    def test_exception_reports_readelf_stderr(self):
        with patch("sys.argv", ["preflight.py", "--aar", "fixture", "--pom", "fixture"]), patch(
            "preflight.inspect_graph", return_value={}
        ), patch("preflight.inspect_pom", return_value={}), patch(
            "preflight.inspect_aar",
            side_effect=subprocess.CalledProcessError(1, ["readelf"], stderr="truncated ELF"),
        ), patch("sys.stderr", new_callable=io.StringIO) as stderr:
            with self.assertRaises(SystemExit):
                preflight.main()
        self.assertIn("CalledProcessError", stderr.getvalue())
        self.assertIn("readelf stderr: truncated ELF", stderr.getvalue())
