#!/usr/bin/env python3
"""Point a project's `context` link at its folder in dev-context."""

from __future__ import annotations

import argparse
import os
import re
import subprocess
import sys
from pathlib import Path

class InitError(Exception):
    pass


def git(*args: str, cwd: Path | None = None, check: bool = True) -> subprocess.CompletedProcess[str]:
    return subprocess.run(["git", *args], cwd=cwd, check=check, capture_output=True, text=True)


def default_repo() -> Path:
    return Path(os.environ.get("DEV_CONTEXT_REPO", Path.home() / "projects" / "dev-context"))


def ensure_repo(repo: Path) -> None:
    if not (repo / ".git").exists():
        if repo.exists() and any(repo.iterdir()):
            raise InitError(f"{repo} exists but is not a git checkout")
        repo.parent.mkdir(parents=True, exist_ok=True)
        # Tests point this at a local remote; real hosts clone through gh's login.
        remote = os.environ.get("DEV_CONTEXT_REMOTE")
        command = ["git", "clone", "-q", remote, str(repo)] if remote else [
            "gh", "repo", "clone", "tenelol/dev-context", str(repo), "--", "-q"]
        result = subprocess.run(command, capture_output=True, text=True)
        if result.returncode != 0:
            raise InitError(f"clone failed: {result.stderr.strip()}")
    git("config", "core.hooksPath", ".githooks", cwd=repo)
    # Sessions share this working tree; another session's unsaved notes must not block a pull.
    git("config", "rebase.autoStash", "true", cwd=repo)
    if git("rev-parse", "-q", "--verify", "@{u}", cwd=repo, check=False).returncode == 0:
        result = git("pull", "--rebase", "--autostash", "-q", cwd=repo, check=False)
        if result.returncode != 0:
            raise InitError(f"pull --rebase --autostash failed in {repo}: {result.stderr.strip()}")


def git_common_dir(root: Path) -> Path | None:
    top = git("rev-parse", "--show-toplevel", cwd=root, check=False)
    if top.returncode != 0 or Path(top.stdout.strip()).resolve() != root.resolve():
        return None
    return Path(git("rev-parse", "--path-format=absolute", "--git-common-dir", cwd=root).stdout.strip())


def repo_name(url: str) -> str:
    # `.dotfiles` becomes `dotfiles`: case folders must not be hidden.
    return re.sub(r"\.git$", "", url.rstrip("/").rsplit("/", 1)[-1].rsplit(":", 1)[-1]).lstrip(".")


def case_name(root: Path, common: Path | None, repo: Path, explicit: str | None) -> str:
    if explicit:
        name = explicit
    else:
        link = root / "context"
        if link.is_symlink() and Path(os.readlink(link)).parent == repo:
            name = Path(os.readlink(link)).name
        elif common and (origin := git("remote", "get-url", "origin", cwd=root, check=False)).returncode == 0:
            name = repo_name(origin.stdout.strip())
        else:
            raise InitError("cannot derive the case name; pass --name")
    if not name or "/" in name or name.startswith("."):
        raise InitError(f"invalid case name: {name!r}")
    return name


def link_context(root: Path, target: Path) -> str:
    link = root / "context"
    if link.is_symlink():
        if Path(os.readlink(link)) == target:
            return "kept"
        link.unlink()  # only the link; whatever it pointed to stays
    elif link.exists():
        raise InitError(f"{link} exists and is not a symlink; move it yourself")
    link.symlink_to(target, target_is_directory=True)
    return "linked"


def exclude_context(common: Path) -> None:
    exclude = common / "info" / "exclude"
    exclude.parent.mkdir(parents=True, exist_ok=True)
    lines = exclude.read_text().splitlines() if exclude.exists() else []
    if "/context" not in lines:
        with exclude.open("a") as handle:
            if lines and lines[-1] != "":
                handle.write("\n")
            handle.write("/context\n")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path, help="business project root")
    parser.add_argument("--name", help="project folder name in dev-context")
    args = parser.parse_args()
    root = args.root.expanduser().resolve()
    repo = default_repo().expanduser()
    try:
        if not root.is_dir():
            raise InitError(f"{root} is not a directory")
        ensure_repo(repo)
        common = git_common_dir(root)
        name = case_name(root, common, repo, args.name)
        target = repo / name
        for sub in ("sources", "notes"):
            (target / sub).mkdir(parents=True, exist_ok=True)
        state = link_context(root, target)
        if common:
            exclude_context(common)
    except InitError as error:
        print(f"dev-context-init: {error}", file=sys.stderr)
        return 1
    print(f"{root / 'context'} -> {target} ({state})")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
