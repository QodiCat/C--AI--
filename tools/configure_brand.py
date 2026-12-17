"""Install the 衣序 name and pre-exported icons into generated Flutter targets."""
import argparse
import json
import plistlib
import re
from pathlib import Path
from shutil import copyfile

APP = Path(__file__).resolve().parents[1] / "app"
NAME = "衣序"


def install_icon(app, size, target):
    target.parent.mkdir(parents=True, exist_ok=True)
    copyfile(app / f"branding/icons/{size}.png", target)


def replace_once(text, pattern, replacement):
    result, count = re.subn(pattern, replacement, text)
    if count != 1:
        raise ValueError(f"Expected one match for {pattern}, found {count}")
    return result


def android(app):
    main = app / "android/app/src/main"
    manifest = main / "AndroidManifest.xml"
    text = manifest.read_text(encoding="utf-8")
    for field, value in [("label", NAME), ("icon", "@mipmap/yixu")]:
        text = replace_once(text, rf'(<application\b[^>]*?android:{field}=")[^"]*"',
                            rf'\g<1>{value}"')
    res = main / "res"
    for density, size in zip(("mdpi", "hdpi", "xhdpi", "xxhdpi", "xxxhdpi"),
                             (48, 72, 96, 144, 192)):
        install_icon(app, size, res / f"mipmap-{density}/yixu.png")
    install_icon(app, 432, res / "drawable-nodpi/yixu_art.png")
    adaptive = res / "mipmap-anydpi-v26/yixu.xml"
    adaptive.parent.mkdir(parents=True, exist_ok=True)
    adaptive.write_text('''<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background>
        <shape android:shape="rectangle"><solid android:color="#191C21"/></shape>
    </background>
    <foreground>
        <inset android:drawable="@drawable/yixu_art" android:inset="15%"/>
    </foreground>
</adaptive-icon>
''', encoding="utf-8")
    manifest.write_text(text, encoding="utf-8")


def ios(app):
    runner = app / "ios/Runner"
    icons = runner / "Assets.xcassets/AppIcon.appiconset"
    info = runner / "Info.plist"
    data = plistlib.loads(info.read_bytes())
    data["CFBundleDisplayName"] = data["CFBundleName"] = NAME
    contents = icons / "Contents.json"
    catalog = json.loads(contents.read_text(encoding="utf-8"))
    for icon in catalog["images"]:
        points = float(icon["size"].split("x")[0])
        size = int(points * int(icon["scale"].rstrip("x")))
        icon["filename"] = f"yixu-{size}.png"
        install_icon(app, size, icons / icon["filename"])
    write_json(contents, catalog)
    info.write_bytes(plistlib.dumps(data, sort_keys=False))


def write_json(path, data):
    path.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def web(app):
    root = app / "web"
    index = root / "index.html"
    manifest = root / "manifest.json"
    text = index.read_text(encoding="utf-8")
    text = replace_once(text, r'<title>[^<]*</title>', f'<title>{NAME}</title>')
    text = replace_once(text, r'(name="apple-mobile-web-app-title" content=")[^"]*"', rf'\g<1>{NAME}"')
    text = replace_once(text, r'(rel="apple-touch-icon" href=")[^"]*"', r'\g<1>icons/yixu-180.png"')
    text = replace_once(text, r'(<link rel="icon" [^>]*href=")[^"]*"', r'\g<1>icons/yixu-32.png"')
    data = json.loads(manifest.read_text(encoding="utf-8"))
    data.update(name=NAME, short_name=NAME, theme_color="#191C21", background_color="#FFFFFF",
                description="整理衣物，发现每天的搭配")
    for size in (32, 180, 192, 512):
        install_icon(app, size, root / f"icons/yixu-{size}.png")
    data["icons"] = [
        {"src": f"icons/yixu-{size}.png", "type": "image/png",
         "sizes": f"{size}x{size}", "purpose": "any maskable"}
        for size in (192, 512)
    ]
    write_json(manifest, data)
    index.write_text(text.replace("A new Flutter project.", data["description"]), encoding="utf-8")


if __name__ == "__main__":
    targets = {"android": android, "ios": ios, "web": web}
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("platform", nargs="?", choices=targets)
    args = parser.parse_args()
    for platform, configure in targets.items():
        if args.platform and args.platform != platform:
            continue
        if not args.platform and not (APP / platform).is_dir():
            print(f"{platform}: platform not generated; skipping")
            continue
        configure(APP)
        print(f"{platform}: {NAME} installed")
