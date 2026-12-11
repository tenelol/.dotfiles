import json
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
import unittest


def layer_names(config):
    return re.findall(r"^\((?:deflayer\s+(\S+)|deflayermap\s+\((\S+)\))", config, re.M)


class LinuxTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        fixture = Path(__file__).with_name("linux.nix-test")
        cls.config = json.loads(subprocess.check_output(
            ["nix-instantiate", "--eval", "--strict", "--json", str(fixture)], text=True
        ))
        cls.layers = [a or b for a, b in layer_names(cls.config["config"])]

    def test_native_falls_through_to_base(self):
        self.assertEqual(self.layers[0], "base")
        self.assertIn("delegate-to-first-layer yes", self.config["extraDefCfg"])
        self.assertIn("process-unmapped-keys yes", self.config["extraDefCfg"])

    def test_switcher_layers_exist(self):
        rules = self.config["switcher"]["settings"]
        self.assertEqual(rules[0], {"default": "base"})
        for rule in rules[1:]:
            self.assertIn(rule["layer"], self.layers)

    def test_ghostty_rule_matches_quake_terminal(self):
        pattern = re.compile(self.config["switcher"]["settings"][1]["class"])
        self.assertTrue(pattern.search("com.mitchellh.ghostty"))
        self.assertTrue(pattern.search("com.mitchellh.ghostty.quake"))
        self.assertFalse(pattern.search("zen-beta"))

    def test_rex_client_gets_the_terminal_layer(self):
        rule = self.config["switcher"]["settings"][1]
        self.assertEqual(rule["layer"], "native")
        self.assertTrue(re.search(rule["class"], "rex-community"))

    def test_switcher_reaches_kanata(self):
        self.assertEqual(self.config["switcher"]["kanataPort"], self.config["port"])
        self.assertEqual(self.config["sharedModules"], ["kanata-switcher-home-module"])
        unit = self.config["switcherUnit"]
        self.assertEqual(unit["Install"]["WantedBy"], ["graphical-session.target"])

    def test_layer_name_does_not_shadow_mission_control(self):
        self.assertNotIn("mctl", self.layers)

    @unittest.skipUnless(shutil.which("kanata"), "kanata is not on PATH")
    def test_kanata_accepts_config(self):
        with tempfile.NamedTemporaryFile("w", suffix=".kbd") as cfg:
            cfg.write(f"(defcfg\n{self.config['extraDefCfg']}\nlinux-continue-if-no-devs-found yes)\n")
            cfg.write(self.config["config"])
            cfg.flush()
            subprocess.run(["kanata", "--cfg", cfg.name, "--check"], check=True, capture_output=True)


if __name__ == "__main__":
    unittest.main()
