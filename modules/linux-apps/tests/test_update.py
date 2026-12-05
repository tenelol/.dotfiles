#!/usr/bin/env python3
"""Run: python3 modules/linux-apps/tests/test_update.py"""

from __future__ import annotations

import importlib.util
import json
import unittest
from pathlib import Path

MODULE = Path(__file__).resolve().parent.parent
spec = importlib.util.spec_from_file_location("update", MODULE / "update.py")
update = importlib.util.module_from_spec(spec)
spec.loader.exec_module(update)

INDEX = """\
Package: claude-desktop
Version: 18.9999.1
Depends: libgtk-3-0,
 libnss3
Filename: pool/main/c/claude-desktop/claude-desktop_18.9999.1_amd64.deb
SHA256: aaaa

Package: claude-desktop
Version: 18.35363.2
Filename: pool/main/c/claude-desktop/claude-desktop_18.35363.2_amd64.deb
SHA256: bbbb

Package: other
Version: 99.0
Filename: pool/main/o/other/other_99.0_amd64.deb
SHA256: cccc
"""


class UpdateTest(unittest.TestCase):
    def test_picks_the_newest_version_of_the_package(self) -> None:
        latest = update.newest(update.parse_packages(INDEX), "claude-desktop")
        # 35363 > 9999 numerically, though not as text.
        self.assertEqual(latest["Version"], "18.35363.2")
        self.assertEqual(latest["SHA256"], "bbbb")

    def test_continuation_lines_do_not_become_fields(self) -> None:
        first = update.parse_packages(INDEX)[0]
        self.assertEqual(first["Depends"], "libgtk-3-0,")
        self.assertNotIn("libnss3", first)

    def test_catalog_pins_match_their_filenames(self) -> None:
        for app in json.loads((MODULE / "files/apps.json").read_text()):
            with self.subTest(app=app["name"]):
                self.assertIn(f"_{app['version']}_amd64.deb", app["filename"])
                self.assertRegex(app["sha256"], r"^[0-9a-f]{64}$")


if __name__ == "__main__":
    unittest.main()
