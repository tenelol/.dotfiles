import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tarfile
import tempfile
from urllib.parse import urlsplit


# This is the release manifest used by Google's official Antigravity CLI installer.
MANIFESTS = "https://antigravity-cli-auto-updater-974169037036.us-central1.run.app/manifests"


def download(curl, url, target, timeout):
    subprocess.run(
        [
            curl, "--disable",
            "--fail", "--silent", "--show-error", "--location",
            "--proto", "=https", "--proto-redir", "=https",
            "--max-time", str(timeout), "--output", str(target),
            "--", url,
        ],
        check=True,
    )


def bootstrap(curl, platform, destination):
    if os.path.lexists(destination):
        return

    destination.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix=".agy-", dir=destination.parent) as tmp:
        stage = Path(tmp)
        manifest = stage / "manifest.json"
        download(curl, f"{MANIFESTS}/{platform}.json", manifest, timeout=15)
        release = json.loads(manifest.read_text())

        payload = stage / "release"
        download(curl, release["url"], payload, timeout=180)
        with payload.open("rb") as stream:
            digest = hashlib.file_digest(stream, "sha512").hexdigest()
        if digest != release["sha512"]:
            raise SystemExit("agy: release checksum does not match the manifest")

        binary = payload
        if urlsplit(release["url"]).path.endswith(".tar.gz"):
            binary = stage / "agy"
            with tarfile.open(payload, "r:gz") as archive:
                member = archive.getmember("antigravity")
                if not member.isfile():
                    raise SystemExit("agy: expected a regular antigravity executable")
                with archive.extractfile(member) as source, binary.open("wb") as target:
                    shutil.copyfileobj(source, target)
        binary.chmod(0o755)

        # Publish only the complete executable, leaving any concurrent install intact.
        try:
            os.link(binary, destination)
        except FileExistsError:
            pass


if __name__ == "__main__":
    curl, platform, destination = sys.argv[1:]
    bootstrap(curl, platform, Path(destination))
