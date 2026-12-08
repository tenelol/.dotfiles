#!/usr/bin/env python3
"""Point a project's `context` link at its folder in dev-context."""

from __future__ import annotations

import argparse
import os
import re
import subprocess
import sys
from pathlib import Path

OLD_DIR_NAME = "context.old-v4"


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
    elif git("rev-parse", "-q", "--verify", "@{u}", cwd=repo, check=False).returncode == 0:
        result = git("pull", "--rebase", "-q", cwd=repo, check=False)
        if result.returncode != 0:
            raise InitError(f"pull --rebase failed in {repo}: {result.stderr.strip()}")
    git("config", "core.hooksPath", ".githooks", cwd=repo)


def git_common_dir(root: Path) -> Path | None:
    top = git("rev-parse", "--show-toplevel", cwd=root, check=False)
    if top.returncode != 0 or Path(top.stdout.strip()).resolve() != root.resolve():
        return None
    return Path(git("rev-parse", "--path-format=absolute", "--git-common-dir", cwd=root).stdout.strip())


def repo_name(url: str) -> str:
    # `.dotfiles` becomes `dotfiles`: case folders must not be hidden.
    return re.sub(r"\.git$", "", url.rstrip("/").rsplit("/", 1)[-1].rsplit(":", 1)[-1]).lstrip(".")


def old_store(root: Path, common: Path | None) -> Path | None:
    candidates = [common / "project-context"] if common else [root / "context", root / OLD_DIR_NAME]
    for path in candidates:
        if path.is_dir() and not path.is_symlink():
            return path
    return None


def case_name(root: Path, common: Path | None, repo: Path, explicit: str | None) -> str:
    if explicit:
        name = explicit
    else:
        link = root / "context"
        store = old_store(root, common)
        store_origin = git("remote", "get-url", "origin", cwd=store, check=False) if store and (store / ".git").exists() else None
        # Links made before the rename point into ~/projects/work-context.
        if link.is_symlink() and Path(os.readlink(link)).parent in (repo, repo.parent / "work-context"):
            name = Path(os.readlink(link)).name
        elif store_origin and store_origin.returncode == 0 and repo_name(store_origin.stdout.strip()).endswith("-context"):
            name = repo_name(store_origin.stdout.strip())[: -len("-context")]
        elif common and (origin := git("remote", "get-url", "origin", cwd=root, check=False)).returncode == 0:
            name = repo_name(origin.stdout.strip())
        else:
            raise InitError("cannot derive the case name; pass --name")
    if not name or "/" in name or name.startswith("."):
        raise InitError(f"invalid case name: {name!r}")
    return name


def link_context(root: Path, common: Path | None, target: Path) -> str:
    link = root / "context"
    if link.is_symlink():
        if Path(os.readlink(link)) == target:
            return "kept"
        link.unlink()  # only the link; the old store it pointed to stays
    elif link.exists():
        # A non-Git project kept its v4 store at context/; keep it beside the new link.
        looks_like_store = (link / "INDEX.md").exists() or (link / "canonical").is_dir()
        if common or not link.is_dir() or not looks_like_store:
            raise InitError(f"{link} is not a symlink or an old context store; move it yourself")
        if (root / OLD_DIR_NAME).exists():
            raise InitError(f"{root / OLD_DIR_NAME} already exists")
        link.rename(root / OLD_DIR_NAME)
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
        state = link_context(root, common, target)
        if common:
            exclude_context(common)
    except InitError as error:
        print(f"dev-context-init: {error}", file=sys.stderr)
        return 1
    print(f"{root / 'context'} -> {target} ({state})")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
