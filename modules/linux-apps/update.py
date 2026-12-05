#!/usr/bin/env python3
"""Move the pins in files/apps.json to the newest .deb in each vendor apt repository.

Run: python3 modules/linux-apps/update.py [--check]
--check only reports what would change and exits 1 if anything is behind.
"""

from __future__ import annotations

import argparse
import json
import re
import sys
import urllib.request
from pathlib import Path

CATALOG = Path(__file__).resolve().parent / "files/apps.json"
# Both vendors publish one suite and component; nvidia-desktop is the only consumer.
INDEX = "dists/stable/main/binary-amd64/Packages"


def parse_packages(text: str) -> list[dict[str, str]]:
    stanzas = []
    for block in text.strip().split("\n\n"):
        fields = {}
        for line in block.splitlines():
            if line and not line[0].isspace() and ":" in line:
                key, value = line.split(":", 1)
                fields[key] = value.strip()
        if fields:
            stanzas.append(fields)
    return stanzas


def version_key(version: str) -> list[int]:
    # Both vendors use plain dotted numbers, so dpkg's full ordering is not needed.
    return [int(part) for part in re.findall(r"\d+", version)]


def newest(stanzas: list[dict[str, str]], package: str) -> dict[str, str]:
    matches = [s for s in stanzas if s.get("Package") == package]
    if not matches:
        raise SystemExit(f"{package}: not in the repository index")
    return max(matches, key=lambda s: version_key(s["Version"]))


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()

    apps = json.loads(CATALOG.read_text())
    behind = False
    for app in apps:
        # The OpenAI CDN refuses urllib's default User-Agent.
        request = urllib.request.Request(
            f"{app['repository']}/{INDEX}", headers={"User-Agent": "linux-apps-update"}
        )
        with urllib.request.urlopen(request) as response:
            latest = newest(parse_packages(response.read().decode()), app["package"])
        if latest["Version"] == app["version"]:
            print(f"{app['name']}: {app['version']} is current")
            continue
        behind = True
        print(f"{app['name']}: {app['version']} -> {latest['Version']}")
        app.update(version=latest["Version"], filename=latest["Filename"], sha256=latest["SHA256"])

    if args.check:
        return 1 if behind else 0
    if behind:
        CATALOG.write_text(json.dumps(apps, indent=2) + "\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
