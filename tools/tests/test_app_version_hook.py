"""Exercise both hooks with real commits and an isolated Git index."""
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

from tools import android_version as versions


class AppVersionHookTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.env = {k: v for k, v in os.environ.items() if not k.startswith("GIT_")}
        self.env.update(HOME=temp.name, GIT_CONFIG_NOSYSTEM="1")
        self.git("init", "-q")
        self.git("config", "user.name", "Hook test")
        self.git("config", "user.email", "hook@example.invalid")
        self.spec = self.root / "app/pubspec.yaml"
        self.code = self.root / "app/lib/main.dart"
        self.code.parent.mkdir(parents=True)
        self.code.write_text("initial\n")
        self.spec.write_text("name: test\nversion: 1.0.0+5\n")
        self.git("add", "app")
        self.git("commit", "-qm", "initial")
        (self.root / "tools").mkdir()
        for tool in ("app_version_hook.py", "android_version.py"):
            shutil.copy(versions.ROOT / "tools" / tool, self.root / "tools")
        shutil.copytree(versions.ROOT / ".githooks", self.root / ".githooks")
        self.git("config", "core.hooksPath", ".githooks")

    def git(self, *args, success=True):
        result = subprocess.run(["git", *args], cwd=self.root, env=self.env,
                                capture_output=True, text=True)
        self.assertEqual(result.returncode == 0, success, result.stderr)
        return result.stdout

    def assert_version(self, expected):
        for source in ("HEAD:app/pubspec.yaml", ":app/pubspec.yaml"):
            self.assertEqual(versions.read_version(self.git("show", source)), expected)
        self.assertEqual(versions.read_version(self.spec.read_text()), expected)

    def test_consecutive_commits_and_multiple_files(self):
        self.code.write_text("first")
        (self.root / "app/pubspec.lock").write_text("dependencies")
        self.git("add", "app")
        self.git("commit", "-qm", "first")
        self.assert_version("1.0.1+6")
        self.code.write_text("second")
        self.git("commit", "-qam", "second")
        self.assert_version("1.0.2+7")

    def test_path_limited_commit_preserves_other_staged_files(self):
        self.code.write_text("update")
        (self.root / "other").write_text("unrelated")
        self.git("add", "other")
        self.git("commit", "-qm", "partial", "--", "app/lib/main.dart")
        self.assert_version("1.0.1+6")
        self.assertEqual(self.git("diff", "--cached", "--name-only"), "other\n")
        self.assertEqual(self.git("diff", "--name-only"), "")

    def test_skips_tests_docs_and_unstaged_code(self):
        self.code.write_text("unstaged")
        for path in ("app/test/example.dart", "app/branding/README.md", "TODO.md"):
            file = self.root / path
            file.parent.mkdir(exist_ok=True)
            file.write_text("test")
            self.git("add", path)
        self.git("commit", "-qm", "documentation and tests")
        self.assert_version("1.0.0+5")

    def test_explicit_minor_bump_is_not_doubled(self):
        self.code.write_text("new feature")
        self.spec.write_text("name: test\nversion: 1.1.0+6\n")
        self.git("commit", "-qam", "feature")
        self.assert_version("1.1.0+6")

    def test_rejects_manual_rollback(self):
        self.spec.write_text("version: 0.9.0+7\n")
        self.git("commit", "-qam", "rollback", success=False)
        self.assertEqual(versions.read_version(self.git("show", "HEAD:app/pubspec.yaml")),
                         "1.0.0+5")

    def test_unstaged_pubspec_is_preserved(self):
        self.code.write_text("update")
        self.git("add", "app/lib")
        source = self.spec.read_text() + "description: pending\n"
        self.spec.write_text(source)
        self.git("commit", "-qm", "partial")
        self.assert_version("1.0.1+6")
        self.assertIn("description: pending", self.spec.read_text())
        self.assertNotIn("pending", self.git("show", ":app/pubspec.yaml"))

    def test_partial_commit_preserves_staged_dependency_change(self):
        self.code.write_text("update")
        self.spec.write_text(self.spec.read_text() + "description: pending\n")
        self.git("add", "app/pubspec.yaml")
        self.git("commit", "-qm", "partial", "--", "app/lib/main.dart")
        self.assert_version("1.0.1+6")
        self.assertIn("pending", self.git("show", ":app/pubspec.yaml"))
        self.assertNotIn("pending", self.git("show", "HEAD:app/pubspec.yaml"))

    def test_conflicting_unstaged_version_is_not_overwritten(self):
        self.code.write_text("update")
        self.git("add", "app/lib")
        self.spec.write_text("version: 2.0.0+6\n")
        self.git("commit", "-qm", "conflict", success=False)
        self.assertEqual(self.spec.read_text(), "version: 2.0.0+6\n")
        self.assertEqual(versions.read_version(self.git("show", ":app/pubspec.yaml")), "1.0.0+5")

    def test_retry_after_cancelled_commit(self):
        self.code.write_text("update")
        self.git("add", "app/lib")
        self.git("commit", "-qm", "", success=False)
        self.git("commit", "-qm", "retry")
        self.assert_version("1.0.1+6")
