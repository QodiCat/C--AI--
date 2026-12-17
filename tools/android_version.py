"""Manage the Android release version in app/pubspec.yaml."""
import argparse
from pathlib import Path
import re
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
PUBSPEC = ROOT / "app/pubspec.yaml"
INSTALLERS = ROOT / "app/build/installers"
NUMBER = r"(?:0|[1-9][0-9]*)"
NAME = rf"{NUMBER}\.{NUMBER}\.{NUMBER}"
VERSION = rf"{NAME}\+[1-9][0-9]{{0,9}}"
FIELD = re.compile(r"^version:[ \t]*(.*)$", re.MULTILINE)
APK = re.compile(rf"(?:yixu-({VERSION})|ai-closet-({VERSION})-server)\.apk")


def parse(value):
    if not re.fullmatch(VERSION, value):
        raise ValueError(f"版本应为 MAJOR.MINOR.PATCH+BUILD，收到 {value!r}")
    name, code = value.split("+")
    if int(code) > 2100000000:
        raise ValueError("Android 构建号不能超过 2100000000")
    return tuple(map(int, name.split("."))), int(code)


def read_version(source):
    fields = FIELD.findall(source)
    if len(fields) != 1:
        raise ValueError("app/pubspec.yaml 必须有且仅有一个顶层 version 字段")
    value = fields[0].strip()
    parse(value)
    return value


def bump(value, level):
    name, code = parse(value)
    index = ("major", "minor", "patch").index(level)
    updated = (*name[:index], name[index] + 1, *([0] * (2 - index)))
    result = ".".join(map(str, updated)) + f"+{code + 1}"
    parse(result)
    return result


def packaged_versions(directory):
    for folder in (directory, directory / "archive"):
        for path in folder.glob("*.apk"):
            match = APK.fullmatch(path.name)
            if match:
                yield match[1] or match[2]
            elif path.name in ("ai-closet-0.1.0-server.apk", "ai-closet-0.1.0-usb-test.apk"):
                yield "0.1.0+1"


def tagged_versions(root):
    def git(*args):
        return subprocess.check_output(["git", *args], cwd=root, text=True)

    for tag in git("tag", "--list", "v[0-9]*").splitlines():
        if re.fullmatch(NAME, tag[1:]):
            version = read_version(git("show", f"{tag}:app/pubspec.yaml"))
            if version.split("+")[0] != tag[1:]:
                raise ValueError(f"标签 {tag} 与该提交的版本 {version} 不一致")
            yield version


def check(value, previous):
    name, code = parse(value)
    for other in previous:
        old_name, old_code = parse(other)
        if name <= old_name or code <= old_code:
            raise ValueError(f"{value} 无法发布，显示版本和构建号都必须高于 {other}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=("check", "major", "minor", "patch"))
    args = parser.parse_args()
    source = PUBSPEC.read_text(encoding="utf-8")
    version = read_version(source)
    if args.action != "check":
        version = bump(version, args.action)
    check(version, packaged_versions(INSTALLERS))
    check(version, tagged_versions(ROOT))
    if args.action != "check":
        PUBSPEC.write_text(FIELD.sub(f"version: {version}", source), encoding="utf-8")
    print(version)


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        sys.exit(str(error))
