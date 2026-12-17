from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

from tools import android_version as versions


class AndroidVersionTests(unittest.TestCase):
    def test_bump_resets_lower_parts_and_always_increments_code(self):
        self.assertEqual(versions.bump("0.1.0+4", "major"), "1.0.0+5")
        self.assertEqual(versions.bump("1.9.6+9", "minor"), "1.10.0+10")
        self.assertEqual(versions.bump("1.9.6+9", "patch"), "1.9.7+10")
        with self.assertRaises(ValueError):
            versions.bump("1.0.0+2100000000", "major")

    def test_invalid_or_ambiguous_fields(self):
        for value in ("01.0.0+5", "1.0.0", "1.0+5", "1.0.0+0", "1.0.0+2100000001",
                      "1.0.0+05", "1.0.0+5\nversion: 1.0.1+6"):
            with self.subTest(value=value), self.assertRaises(ValueError):
                versions.read_version(f"version: {value}\n")
        with self.assertRaises(ValueError):
            versions.read_version("name: app\n")

    def test_requires_both_versions_to_increase_numerically(self):
        versions.check("1.10.0+10", ["1.9.0+9"])
        for candidate in ("1.0.0+5", "1.0.0+6", "0.9.9+6", "1.1.0+5", "1.1.0+4"):
            with self.subTest(candidate=candidate), self.assertRaises(ValueError):
                versions.check(candidate, ["1.0.0+5"])

    def test_packaged_versions_include_legacy_and_archived_apks(self):
        with tempfile.TemporaryDirectory() as directory:
            folder = Path(directory)
            (folder / "archive").mkdir()
            for name in ("ai-closet-0.1.0-usb-test.apk", "archive/ai-closet-0.1.0+4-server.apk",
                         "archive/yixu-1.0.0+5.apk", "yixu-1.0.1+6.apk", "unrelated.apk"):
                (folder / name).touch()
            self.assertCountEqual(versions.packaged_versions(folder),
                                  ["0.1.0+1", "0.1.0+4", "1.0.0+5", "1.0.1+6"])

    @patch("tools.android_version.subprocess.check_output")
    def test_tags_guard_against_reuse_after_cleaning_build(self, git):
        git.side_effect = ["v1.0.0\nv2-beta\n", "version: 1.0.0+5\n"]
        with self.assertRaisesRegex(ValueError, "高于"):
            versions.check("1.0.1+5", versions.tagged_versions(Path(".")))
        self.assertEqual(git.call_args.args[0], ["git", "show", "v1.0.0:app/pubspec.yaml"])

    @patch("tools.android_version.subprocess.check_output")
    def test_tag_must_match_tagged_pubspec(self, git):
        git.side_effect = ["v1.0.0\n", "version: 0.1.0+4\n"]
        with self.assertRaisesRegex(ValueError, "不一致"):
            list(versions.tagged_versions(Path(".")))
