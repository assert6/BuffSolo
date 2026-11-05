"""Exercise publication against isolated local bare repositories, never GitHub."""
import contextlib
import io
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import deploy_github_pages as deploy


class PagesPublishTests(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.addCleanup(self.temporary.cleanup)
        self.root = Path(self.temporary.name)
        self.remote = self.root / "remote.git"
        deploy.git(self.root, "init", "--bare", "--quiet", str(self.remote))
        deploy.git(self.remote, "config", "user.name", "Test")
        deploy.git(self.remote, "config", "user.email", "test@example.invalid")
        self.site = self.root / "site"
        self.site.mkdir()
        (self.site / "buffsolo-build.json").write_text('{"mode":"release"}')
        (self.site / "index.html").write_text("version 1")
        (self.site / ".nojekyll").touch()

    def publish(self):
        with contextlib.redirect_stdout(io.StringIO()):
            deploy.publish_site(self.site, str(self.remote), "Test", "test@example.invalid")

    def remote_git(self, *args):
        return deploy.git(self.remote, *args)

    def test_repeated_publish_has_one_commit_and_replaces_files(self):
        (self.site / "index.old.js").write_text("old asset")
        self.publish()
        self.assertEqual(self.remote_git("rev-list", "--count", "gh-pages"), "1")
        (self.site / "index.old.js").unlink()
        (self.site / "index.html").write_text("version 2")
        self.publish()
        self.assertEqual(self.remote_git("rev-list", "--count", "gh-pages"), "1")
        self.assertEqual(self.remote_git("show", "gh-pages:index.html"), "version 2")
        self.assertNotIn("index.old.js", self.remote_git("ls-tree", "--name-only", "gh-pages"))

    def test_existing_history_collapses_even_when_build_is_unchanged(self):
        self.publish()
        checkout = self.root / "checkout"
        deploy.git(self.root, "clone", "--quiet", "--branch", "gh-pages", str(self.remote), str(checkout))
        deploy.git(checkout, "config", "user.name", "Test")
        deploy.git(checkout, "config", "user.email", "test@example.invalid")
        (checkout / "CNAME").write_text("play.example.invalid\n")
        deploy.git(checkout, "add", "CNAME")
        deploy.git(checkout, "commit", "--quiet", "-m", "Previous deployment")
        deploy.git(checkout, "push", "origin", "gh-pages")
        old_head = self.remote_git("rev-parse", "gh-pages")
        self.remote_git("update-ref", "refs/heads/main", old_head)
        self.assertEqual(self.remote_git("rev-list", "--count", "gh-pages"), "2")
        self.publish()
        self.assertEqual(self.remote_git("rev-list", "--count", "gh-pages"), "1")
        self.assertEqual(self.remote_git("show", "gh-pages:CNAME"), "play.example.invalid")
        self.assertEqual(self.remote_git("rev-parse", "main"), old_head)

    def test_concurrent_deployment_is_not_overwritten(self):
        self.publish()
        original_git = deploy.git
        newer_head = []

        def concurrent_git(directory, *args, **kwargs):
            if args and args[0] == "push":
                old = original_git(self.remote, "rev-parse", "gh-pages")
                tree = original_git(self.remote, "rev-parse", "gh-pages^{tree}")
                newer = original_git(self.remote, "commit-tree", tree, "-p", old, "-m", "Concurrent publish")
                original_git(self.remote, "update-ref", "refs/heads/gh-pages", newer, old)
                newer_head.append(newer)
            return original_git(directory, *args, **kwargs)

        (self.site / "index.html").write_text("our pending update")
        with patch.object(deploy, "git", side_effect=concurrent_git):
            with self.assertRaises(RuntimeError):
                self.publish()
        self.assertEqual(self.remote_git("rev-parse", "gh-pages"), newer_head[0])
        self.assertEqual(self.remote_git("show", "gh-pages:index.html"), "version 1")


if __name__ == "__main__":
    unittest.main()
