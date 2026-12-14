# SPDX-License-Identifier: MPL-2.0
import contextlib
import io
import json
import tempfile
import unittest
import zipfile
from pathlib import Path

from scripts.mod_overlap import LIMIT, declarations, main, scan

SOURCE = 'extends "res://shop.gd" # base\nfunc show_item():\n    pass\n'


class TestOverlap(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.a = self.mod("A")
        self.b = self.mod("B")

    def mod(self, name):
        folder = self.root / name
        folder.mkdir()
        (folder / "manifest.json").write_text("{}")
        (folder / "shop.gd").write_text(SOURCE, encoding="utf-8-sig")
        return folder

    def test_locations_and_order(self):
        report = scan([self.a, self.b])
        self.assertEqual(report, scan([self.b, self.a]))
        self.assertEqual(report, scan([self.root]))
        (target,) = report["overlaps"]
        self.assertEqual(target["shared"], ["show_item"])
        self.assertEqual(target["scripts"][0]["methods"], {"show_item": 2})

    def test_distinct_methods(self):
        (self.b / "shop.gd").write_text(SOURCE.replace("show_item", "buy"))
        self.assertEqual(scan([self.root])["overlaps"][0]["shared"], [])
        with contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(main([str(self.root), "--fail-on-shared"]), 0)

    def test_single_owner(self):
        (self.a / "other.gd").write_text(SOURCE)
        (self.b / "shop.gd").write_text(SOURCE.replace("shop", "other"))
        self.assertFalse(scan([self.root])["overlaps"])

    def test_nested_mod(self):
        self.b.rename(self.a / "B")
        self.assertEqual(scan([self.a])["overlaps"][0]["shared"], ["show_item"])

    def test_comments_strings_inner_class(self):
        source = """extends 'res://base.gd'
# func nope():
var label = "#"
var text = '''
func fake():
extends "res://wrong.gd"
'''
class Nested:
    func inside():
        pass
static func visible ():
    pass"""
        self.assertEqual(declarations(source), ("res://base.gd", {"visible": 11}))

    def test_zip_parity(self):
        archive = self.root / "mods.zip"
        with zipfile.ZipFile(archive, "w", zipfile.ZIP_DEFLATED) as out:
            for mod in (self.a, self.b):
                for file in mod.iterdir():
                    out.write(
                        file, "mods-unpacked/" + file.relative_to(self.root).as_posix()
                    )
        self.assertEqual(scan([archive]), scan([self.a, self.b]))
        self.assertFalse((self.root / "mods-unpacked").exists())

    def test_cli(self):
        with contextlib.redirect_stdout(io.StringIO()) as out:
            self.assertEqual(main([str(self.root), "--json", "--fail-on-shared"]), 1)
        self.assertEqual(json.loads(out.getvalue()), scan([self.root]))

    def test_bad_zip(self):
        archive = self.root / "bad.zip"
        with zipfile.ZipFile(archive, "w") as out:
            out.writestr("../mod/manifest.json", "{}")
        with self.assertRaises(ValueError):
            scan([archive])

    def test_duplicate(self):
        with self.assertRaisesRegex(ValueError, "duplicate"):
            scan([self.a, self.a])

    def test_missing_manifest(self):
        (self.a / "manifest.json").unlink()
        with self.assertRaisesRegex(ValueError, "manifest"):
            scan([self.a])

    def test_size_limit(self):
        (self.a / "shop.gd").write_bytes(b"x" * (LIMIT + 1))
        with self.assertRaisesRegex(ValueError, "4 MiB"):
            scan([self.root])

    def test_invalid_input_status(self):
        with (
            contextlib.redirect_stderr(io.StringIO()),
            self.assertRaises(SystemExit) as exc,
        ):
            main([str(self.root / "missing.zip")])
        self.assertEqual(exc.exception.code, 2)
