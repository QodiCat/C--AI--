import json
from pathlib import Path
import plistlib
import struct
import tempfile
import unittest
from xml.etree import ElementTree

from tools import configure_brand as brand


class BrandTests(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.app = Path(folder.name)
        (self.app / "branding").symlink_to(brand.APP / "branding", target_is_directory=True)

    def check_icon(self, path, size):
        header = path.read_bytes()[:26]
        self.assertEqual(header[:8], b"\x89PNG\r\n\x1a\n")
        self.assertEqual(struct.unpack(">II", header[16:24]), (size, size))
        self.assertEqual(header[25], 2)  # RGB without alpha

    def test_android_keeps_permissions_and_other_labels(self):
        main = self.app / "android/app/src/main"
        main.mkdir(parents=True)
        manifest = main / "AndroidManifest.xml"
        manifest.write_text('''<manifest xmlns:android="http://schemas.android.com/apk/res/android">
        <uses-permission android:name="android.permission.INTERNET"/>
        <application android:label="old" android:icon="@mipmap/ic_launcher">
          <activity android:label="secondary"/>
        </application></manifest>''')
        brand.android(self.app)
        first = manifest.read_text()
        brand.android(self.app)
        self.assertEqual(manifest.read_text(), first)
        for value in ["衣序", "@mipmap/yixu", "android.permission.INTERNET", "secondary"]:
            self.assertIn(value, first)
        self.check_icon(main / "res/mipmap-mdpi/yixu.png", 48)
        self.check_icon(main / "res/mipmap-xxxhdpi/yixu.png", 192)
        adaptive = ElementTree.parse(main / "res/mipmap-anydpi-v26/yixu.xml")
        self.assertIsNotNone(adaptive.find("foreground/inset"))
        self.check_icon(main / "res/drawable-nodpi/yixu_art.png", 432)

    def test_ios_uses_asset_catalog_sizes_and_preserves_identifier(self):
        runner = self.app / "ios/Runner"
        icons = runner / "Assets.xcassets/AppIcon.appiconset"
        icons.mkdir(parents=True)
        info = runner / "Info.plist"
        info.write_bytes(plistlib.dumps({"CFBundleIdentifier": "fixture"}))
        catalog = icons / "Contents.json"
        catalog.write_text(json.dumps({"images": [
            {"size": "83.5x83.5", "scale": "2x"},
            {"size": "1024x1024", "scale": "1x"},
        ]}))
        brand.ios(self.app)
        data = plistlib.loads(info.read_bytes())
        self.assertEqual(data["CFBundleIdentifier"], "fixture")
        self.assertEqual(data["CFBundleDisplayName"], "衣序")
        for record, size in zip(json.loads(catalog.read_text())["images"], [167, 1024]):
            self.check_icon(icons / record["filename"], size)

    def test_home_screen_and_web_title(self):
        root = self.app / "web"
        root.mkdir()
        (root / "manifest.json").write_text('{"start_url":"."}')
        index = root / "index.html"
        index.write_text('''<title>old</title><meta name="apple-mobile-web-app-title" content="old">
            <link rel="apple-touch-icon" href="old"><link rel="icon" href="old">''')
        brand.web(self.app)
        brand.web(self.app)
        data = json.loads((root / "manifest.json").read_text())
        self.assertEqual(data["start_url"], ".")
        self.assertEqual(data["short_name"], "衣序")
        self.assertIn("<title>衣序</title>", index.read_text())
        for record in data["icons"]:
            self.check_icon(root / record["src"], int(record["sizes"].split("x")[0]))

    def test_unrecognized_layout_fails_before_overwriting_manifest(self):
        main = self.app / "android/app/src/main"
        main.mkdir(parents=True)
        manifest = main / "AndroidManifest.xml"
        manifest.write_text("<manifest/>")
        with self.assertRaises(ValueError):
            brand.android(self.app)
        self.assertEqual(manifest.read_text(), "<manifest/>")
