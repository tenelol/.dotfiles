import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

REPOSITORY = Path(os.environ.get("DOTFILES_REPOSITORY", Path(__file__).resolve().parents[3]))
SCRIPT = REPOSITORY / "modules/vault-context/files/dev-context-init.py"


def git(*args: str, cwd: Path) -> str:
    env = {**os.environ, "GIT_AUTHOR_NAME": "t", "GIT_AUTHOR_EMAIL": "t@example.com",
           "GIT_COMMITTER_NAME": "t", "GIT_COMMITTER_EMAIL": "t@example.com"}
    return subprocess.run(["git", *args], cwd=cwd, env=env, check=True, capture_output=True, text=True).stdout


class DevContextInitTest(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp = Path(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, self.tmp)
        self.remote = self.tmp / "remote.git"
        git("init", "-q", "--bare", "-b", "main", str(self.remote), cwd=self.tmp)
        seed = self.tmp / "seed"
        git("clone", "-q", str(self.remote), str(seed), cwd=self.tmp)
        (seed / "README.md").write_text("dev-context\n")
        git("add", "-A", cwd=seed)
        git("commit", "-q", "-m", "seed", cwd=seed)
        git("push", "-q", "origin", "HEAD:main", cwd=seed)
        self.seed = seed
        self.repo = self.tmp / "home/projects/dev-context"
        self.env = {**os.environ, "DEV_CONTEXT_REPO": str(self.repo), "DEV_CONTEXT_REMOTE": str(self.remote)}

    def run_init(self, root: Path, *args: str) -> subprocess.CompletedProcess[str]:
        return subprocess.run([sys.executable, str(SCRIPT), str(root), *args],
                              env=self.env, capture_output=True, text=True)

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
        (self.seed / "new.md").write_text("x\n")
        git("add", "-A", cwd=self.seed)
        git("commit", "-q", "-m", "more", cwd=self.seed)
        git("push", "-q", "origin", "HEAD:main", cwd=self.seed)
        result = self.run_init(root)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("(kept)", result.stdout)
        self.assertTrue((self.repo / "new.md").exists())
        self.assertEqual((root / ".git/info/exclude").read_text().count("/context"), 1)

    def test_relinks_old_store_and_names_case_after_backup(self) -> None:
        root = self.git_project("proj", "git@github.com:acme/shop-app.git")
        store = root / ".git/project-context"
        store.mkdir()
        (store / "INDEX.md").write_text("old\n")
        git("init", "-q", cwd=store)
        git("remote", "add", "origin", "git@github.com:tenelol/shop-context.git", cwd=store)
        (root / "context").symlink_to(store)
        result = self.run_init(root)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(Path(os.readlink(root / "context")), self.repo / "shop")
        self.assertTrue((store / "INDEX.md").exists())

    def test_moves_non_git_store_aside(self) -> None:
        root = self.tmp / "client"
        store = root / "context"
        (store / "canonical").mkdir(parents=True)
        git("init", "-q", cwd=store)
        git("remote", "add", "origin", "git@github.com:tenelol/client-work-context.git", cwd=store)
        result = self.run_init(root)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertTrue((root / "context.old-v4/canonical").is_dir())
        self.assertEqual(Path(os.readlink(root / "context")), self.repo / "client-work")
        self.assertEqual(self.run_init(root).returncode, 0)

    def test_relinks_pre_rename_link_and_strips_leading_dot(self) -> None:
        root = self.git_project("dots", "git@github.com:me/.dotfiles.git")
        (root / "context").symlink_to(self.tmp / "home/projects/work-context/old-name")
        result = self.run_init(root)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(Path(os.readlink(root / "context")), self.repo / "old-name")
        other = self.git_project("dots2", "git@github.com:me/.dotfiles.git")
        self.assertEqual(self.run_init(other).returncode, 0)
        self.assertEqual(Path(os.readlink(other / "context")), self.repo / "dotfiles")

    def test_non_git_project_needs_a_name(self) -> None:
        root = self.tmp / "loose"
        root.mkdir()
        self.assertEqual(self.run_init(root).returncode, 1)
        result = self.run_init(root, "--name", "loose-job")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(Path(os.readlink(root / "context")), self.repo / "loose-job")

    def test_refuses_unknown_context_directory(self) -> None:
        root = self.git_project("proj", "git@github.com:acme/shop-app.git")
        (root / "context").mkdir()
        (root / "context/mine.txt").write_text("keep\n")
        result = self.run_init(root)
        self.assertEqual(result.returncode, 1)
        self.assertTrue((root / "context/mine.txt").exists())

    def test_refuses_existing_old_store_name(self) -> None:
        root = self.tmp / "client"
        (root / "context/canonical").mkdir(parents=True)
        (root / "context.old-v4").mkdir()
        result = self.run_init(root, "--name", "client")
        self.assertEqual(result.returncode, 1)
        self.assertTrue((root / "context/canonical").is_dir())

    def test_refuses_foreign_checkout_at_repo_path(self) -> None:
        root = self.git_project("proj", "git@github.com:acme/shop-app.git")
        self.repo.mkdir(parents=True)
        (self.repo / "stray.txt").write_text("x\n")
        self.assertEqual(self.run_init(root).returncode, 1)


if __name__ == "__main__":
    unittest.main()
