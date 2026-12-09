from __future__ import annotations

import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

REPOSITORY = Path(os.environ.get("DOTFILES_REPOSITORY", Path(__file__).resolve().parents[3]))
SCRIPT = REPOSITORY / "modules/vault-context/files/dev-context-init.py"
# Autostash and rebase need an identity; the host's git config must not leak in.
GIT_ENV = {**os.environ, "GIT_CONFIG_GLOBAL": "/dev/null", "GIT_CONFIG_SYSTEM": "/dev/null",
           "GIT_AUTHOR_NAME": "t", "GIT_AUTHOR_EMAIL": "t@example.com",
           "GIT_COMMITTER_NAME": "t", "GIT_COMMITTER_EMAIL": "t@example.com"}


def git(*args: str, cwd: Path, check: bool = True) -> str:
    return subprocess.run(["git", *args], cwd=cwd, env=GIT_ENV, check=check, capture_output=True, text=True).stdout


class DevContextInitTest(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp = Path(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, self.tmp)
        self.remote = self.tmp / "remote.git"
        git("init", "-q", "--bare", "-b", "main", str(self.remote), cwd=self.tmp)
        self.seed = self.tmp / "seed"
        git("clone", "-q", str(self.remote), str(self.seed), cwd=self.tmp)
        self.push_seed({"README.md": "dev-context\n"}, "seed")
        self.repo = self.tmp / "home/projects/dev-context"
        self.env = {**GIT_ENV, "DEV_CONTEXT_REPO": str(self.repo), "DEV_CONTEXT_REMOTE": str(self.remote)}

    def run_init(self, root: Path, *args: str, cwd: Path | None = None) -> subprocess.CompletedProcess[str]:
        return subprocess.run([sys.executable, str(SCRIPT), str(root), *args],
                              cwd=cwd, env=self.env, capture_output=True, text=True)

    def push_seed(self, files: dict[str, str], message: str) -> None:
        """Push a commit from another host."""
        for name, text in files.items():
            (self.seed / name).parent.mkdir(parents=True, exist_ok=True)
            (self.seed / name).write_text(text)
        git("add", "-A", cwd=self.seed)
        git("commit", "-q", "-m", message, cwd=self.seed)
        git("push", "-q", "origin", "HEAD:main", cwd=self.seed)

    def git_project(self, name: str, origin: str) -> Path:
        root = self.tmp / name
        root.mkdir()
        git("init", "-q", cwd=root)
        git("remote", "add", "origin", origin, cwd=root)
        return root

    def test_clones_links_and_excludes_by_origin_name(self) -> None:
        root = self.git_project("proj", "git@github.com:acme/shop-app.git")
        result = self.run_init(root)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(git("config", "core.hooksPath", cwd=self.repo).strip(), ".githooks")
        target = self.repo / "shop-app"
        self.assertEqual(Path(os.readlink(root / "context")), target)
        self.assertTrue((target / "sources").is_dir() and (target / "notes").is_dir())
        self.assertIn("/context", (root / ".git/info/exclude").read_text().splitlines())
        self.assertEqual(git("status", "--porcelain", cwd=root), "")

    def test_second_run_pulls_and_keeps_link(self) -> None:
        root = self.git_project("proj", "https://github.com/acme/shop-app")
        self.assertEqual(self.run_init(root).returncode, 0)
        self.push_seed({"new.md": "x\n"}, "more")
        result = self.run_init(root)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("(kept)", result.stdout)
        self.assertTrue((self.repo / "new.md").exists())
        exclude = (root / ".git/info/exclude").read_text()
        self.assertEqual(exclude.count("/context"), 1)
        self.assertNotIn("\n\n/context", exclude)

    def test_pull_keeps_other_projects_unsaved_changes(self) -> None:
        self.push_seed({"other/notes/a.md": "committed\n"}, "other")
        root = self.git_project("proj", "git@github.com:acme/shop-app.git")
        self.assertEqual(self.run_init(root).returncode, 0)
        self.assertEqual(git("config", "rebase.autoStash", cwd=self.repo).strip(), "true")
        # Another session is midway through editing a note of a different project.
        (self.repo / "other/notes/a.md").write_text("unsaved edit\n")
        (self.repo / "other/notes/b.md").write_text("new note\n")
        self.push_seed({"new.md": "x\n"}, "more")
        result = self.run_init(root)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertTrue((self.repo / "new.md").exists())
        self.assertEqual((self.repo / "other/notes/a.md").read_text(), "unsaved edit\n")
        self.assertEqual((self.repo / "other/notes/b.md").read_text(), "new note\n")
        self.assertEqual(git("stash", "list", cwd=self.repo), "")

    def test_stops_when_autostash_conflicts(self) -> None:
        self.push_seed({"other/meeting notes.md": "base\n"}, "base")
        root = self.git_project("proj", "git@github.com:acme/shop-app.git")
        self.assertEqual(self.run_init(root).returncode, 0)
        (self.repo / "other/meeting notes.md").write_text("unsaved edit\n")
        self.push_seed({"other/meeting notes.md": "pushed edit\n"}, "edit")
        result = self.run_init(root)
        self.assertEqual(result.returncode, 1)
        self.assertIn("autostash conflicted", result.stderr)
        self.assertIn("other/meeting notes.md", result.stderr)
        self.assertIn("autostash", git("stash", "list", cwd=self.repo))

    def commit_conflicting_with_upstream(self, root: Path) -> None:
        """Leave an unpushed local commit that conflicts with a pushed one."""
        self.assertEqual(self.run_init(root).returncode, 0)
        (self.repo / "README.md").write_text("local commit\n")
        git("commit", "-q", "-am", "local", cwd=self.repo)
        self.push_seed({"README.md": "pushed edit\n"}, "edit")

    def test_aborts_its_own_conflicted_rebase(self) -> None:
        self.push_seed({"note.md": "base\n"}, "note")
        root = self.git_project("proj", "git@github.com:acme/shop-app.git")
        self.commit_conflicting_with_upstream(root)
        # Another session has an unsaved edit that gets autostashed.
        (self.repo / "note.md").write_text("another session's edit\n")
        result = self.run_init(root)
        self.assertEqual(result.returncode, 1)
        self.assertIn("CONFLICT", result.stderr)
        self.assertFalse((self.repo / ".git/rebase-merge").exists())
        self.assertEqual(git("log", "-1", "--format=%s", cwd=self.repo).strip(), "local")
        self.assertEqual((self.repo / "note.md").read_text(), "another session's edit\n")
        self.assertEqual(git("stash", "list", cwd=self.repo), "")

    def test_refuses_rebase_left_by_another_session(self) -> None:
        root = self.git_project("proj", "git@github.com:acme/shop-app.git")
        self.commit_conflicting_with_upstream(root)
        git("fetch", "-q", cwd=self.repo)
        git("rebase", "@{u}", cwd=self.repo, check=False)
        self.assertTrue((self.repo / ".git/rebase-merge").exists())
        result = self.run_init(root)
        self.assertEqual(result.returncode, 1)
        self.assertIn("rebase is in progress", result.stderr)
        self.assertTrue((self.repo / ".git/rebase-merge").exists())

    def test_replaces_stale_link_and_strips_leading_dot(self) -> None:
        root = self.git_project("dots", "git@github.com:me/.dotfiles.git")
        (root / "context").symlink_to(self.tmp / "gone")
        result = self.run_init(root)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(Path(os.readlink(root / "context")), self.repo / "dotfiles")

    def test_non_git_project_needs_a_name(self) -> None:
        root = self.tmp / "loose"
        root.mkdir()
        self.assertEqual(self.run_init(root).returncode, 1)
        self.assertFalse(self.repo.exists())  # refused before cloning
        result = self.run_init(root, "--name", "loose-job")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(Path(os.readlink(root / "context")), self.repo / "loose-job")
        # Later runs reuse the name the existing link points at.
        result = self.run_init(root)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("(kept)", result.stdout)

    def test_refuses_invalid_names(self) -> None:
        root = self.git_project("proj", "git@github.com:acme/shop-app.git")
        self.assertEqual(self.run_init(root).returncode, 0)
        (self.repo / "dangling").symlink_to(self.tmp / "gone")
        (root / "context").unlink()
        for name in ("", ".hidden", "a/b", "README.md", "dangling"):
            with self.subTest(name=name):
                result = self.run_init(root, "--name", name)
                self.assertEqual(result.returncode, 1, result.stdout)
                self.assertFalse((root / "context").is_symlink())

    def test_refuses_unknown_context_directory(self) -> None:
        root = self.git_project("proj", "git@github.com:acme/shop-app.git")
        (root / "context").mkdir()
        (root / "context/mine.txt").write_text("keep\n")
        result = self.run_init(root)
        self.assertEqual(result.returncode, 1)
        self.assertTrue((root / "context/mine.txt").exists())
        self.assertFalse((self.repo / "shop-app").exists())

    def test_refuses_dev_context_itself(self) -> None:
        root = self.git_project("proj", "git@github.com:acme/shop-app.git")
        self.assertEqual(self.run_init(root).returncode, 0)
        for target in (self.repo, self.repo / "shop-app"):
            with self.subTest(target=target):
                self.assertEqual(self.run_init(target, "--name", "x").returncode, 1)
        self.assertFalse((self.repo / "context").exists())
        self.assertFalse((self.repo / "x").exists())

    def test_refuses_non_git_directory_at_repo_path(self) -> None:
        root = self.git_project("proj", "git@github.com:acme/shop-app.git")
        self.repo.mkdir(parents=True)
        (self.repo / "stray.txt").write_text("x\n")
        self.assertEqual(self.run_init(root).returncode, 1)

    def test_refuses_file_at_repo_path(self) -> None:
        root = self.git_project("proj", "git@github.com:acme/shop-app.git")
        self.repo.parent.mkdir(parents=True)
        self.repo.write_text("x\n")
        result = self.run_init(root)
        self.assertEqual(result.returncode, 1)
        self.assertIn("not a git checkout", result.stderr)

    def test_relative_repo_path_links_absolutely(self) -> None:
        root = self.git_project("proj", "git@github.com:acme/shop-app.git")
        self.env["DEV_CONTEXT_REPO"] = "home/projects/dev-context"
        result = self.run_init(root, cwd=self.tmp)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertTrue((root / "context/notes").is_dir())


if __name__ == "__main__":
    unittest.main()
