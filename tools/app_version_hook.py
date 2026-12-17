"""Keep the Flutter version in the same commit as each application update."""
from difflib import unified_diff
import subprocess
import sys

from android_version import FIELD, ROOT, bump, check, read_version

SPEC = "app/pubspec.yaml"
APP_PATHS = (
    "app/lib/", "app/assets/", "app/branding/", "app/fonts/", "app/l10n/",
    "app/android/", "app/ios/", "app/web/", "app/pubspec.lock", SPEC,
    "tools/configure_brand.py", "tools/configure_location.py",
)


def git(*args):
    return subprocess.check_output(["git", *args], cwd=ROOT, encoding="utf-8")


def replace_version(source, old, new):
    return FIELD.sub(lambda match: match.group().replace(old, new), source)


def stage_version(source, old, new):
    # Apply only the version hunk to Git's active index, including temporary ones.
    updated = replace_version(source, old, new)
    patch = unified_diff(source.splitlines(True), updated.splitlines(True),
                         fromfile=f"a/{SPEC}", tofile=f"b/{SPEC}")
    subprocess.run(["git", "apply", "--cached", "-"], cwd=ROOT, check=True,
                   input="".join(patch), encoding="utf-8")


def update():
    paths = git("diff", "--cached", "--no-renames", "--name-only", "-z", "--",
                *APP_PATHS).split("\0")
    if not any(path and not path.lower().endswith(".md") for path in paths):
        return

    old = read_version(git("show", f"HEAD:{SPEC}"))
    staged = git("show", f":{SPEC}")
    version = read_version(staged)
    if version != old:
        # A deliberate minor/major bump or a retry after an interrupted commit.
        check(version, [old])
        return

    path = ROOT / SPEC
    version = bump(old, "patch")
    source = path.read_bytes().decode("utf-8")
    if path.is_symlink() or read_version(source) not in (old, version):
        raise ValueError(f"{SPEC} 版本存在冲突，请核对工作区和暂存区的版本。")
    stage_version(staged, old, version)
    path.write_bytes(replace_version(source, old, version).encode("utf-8"))
    print(f"衣序版本 {old} → {version}", file=sys.stderr)


def sync_partial_commit():
    # git commit -- <paths> uses a temporary index for the pre-commit hook.
    # Only sync the exact old version line. Never stage other pending edits.
    committed = git("show", f"HEAD:{SPEC}")
    staged = git("show", f":{SPEC}")
    old = read_version(staged)
    new = read_version(committed)
    if old == new or old != read_version(git("show", f"HEAD^:{SPEC}")):
        return
    if new == bump(old, "patch") and new == read_version((ROOT / SPEC).read_text(encoding="utf-8")):
        stage_version(staged, old, new)


if __name__ == "__main__":
    try:
        if sys.argv[1] == "pre-commit":
            update()
        elif sys.argv[1] == "post-commit":
            sync_partial_commit()
        else:
            sys.exit("Unknown Git hook")
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        sys.exit(str(error))
