#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/../app"
installers=build/installers
mkdir -p "$installers/archive"
exec 9>"$installers/.build.lock"
flock 9

version=$(python3 ../tools/android_version.py check)
filename="yixu-$version.apk"
shopt -s nullglob
previous=("$installers"/ai-closet-0.1.0{,+[0-9]*}-server.apk
          "$installers"/ai-closet-0.1.0-usb-test.apk
          "$installers"/yixu-*+*.apk{,.sha256})
for file in "${previous[@]}"; do
    if [[ -f $file && -e "$installers/archive/${file##*/}" ]]; then
        echo "归档目录已有同名文件，请核对 $file" >&2
        exit 1
    fi
done

python3 ../tools/configure_brand.py android
flutter build apk --release --no-pub
apk=build/app/outputs/flutter-apk/app-release.apk
sdk=$(sed -n 's/^sdk.dir=//p' android/local.properties)
build_tools=$(find "${sdk:?Missing Android SDK}/build-tools" -mindepth 1 -maxdepth 1 -type d | sort -V | tail -1)
"$build_tools/apksigner" verify "$apk"
package=$("$build_tools/aapt" dump badging "$apk" | sed -n '1p')
if [[ $package != *"versionCode='${version#*+}' versionName='${version%+*}'"* ]]; then
    echo "APK 版本不匹配，期望 $version，实际 $package" >&2
    exit 1
fi

temporary=$(mktemp "$installers/.apk.XXXXXX")
trap 'rm -f -- "$temporary"' EXIT
cp "$apk" "$temporary"
chmod 644 "$temporary"
ln -- "$temporary" "$installers/$filename"
(cd "$installers" && sha256sum "$filename" > "$filename.sha256")
for file in "${previous[@]}"; do
    if [[ -f $file ]]; then
        mv -- "$file" "$installers/archive/"
    fi
done
printf 'APK: app/%s/%s\n' "$installers" "$filename"
