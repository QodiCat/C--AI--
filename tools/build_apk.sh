#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/../app"
version=$(sed -n 's/^version:[[:space:]]*//p' pubspec.yaml)
if [[ ! $version =~ ^[0-9]+\.[0-9]+\.[0-9]+\+([1-9][0-9]{0,9})$ ]]; then
    echo "Set version in app/pubspec.yaml to MAJOR.MINOR.PATCH+BUILD." >&2
    exit 1
fi
build_number=${BASH_REMATCH[1]}
if (( build_number > 2100000000 )); then
    echo "Android build number must be at most 2100000000." >&2
    exit 1
fi

installers=build/installers
mkdir -p "$installers"
exec 9>"$installers/.build.lock"
flock 9

for previous in "$installers"/ai-closet-*+*-server.apk; do
    if [[ ${previous##*/} =~ \+([1-9][0-9]{0,9})-server\.apk$ ]] &&
        (( BASH_REMATCH[1] >= build_number )); then
        echo "Increase the build number in app/pubspec.yaml. Existing APK: $previous" >&2
        exit 1
    fi
done

python3 ../tools/configure_brand.py android
flutter build apk --release --no-pub
artifact="$installers/ai-closet-$version-server.apk"
temporary=$(mktemp "$installers/.apk.XXXXXX")
trap 'rm -f -- "$temporary"' EXIT
cp build/app/outputs/flutter-apk/app-release.apk "$temporary"
chmod 644 "$temporary"
ln -- "$temporary" "$artifact"
printf 'APK: app/%s\n' "$artifact"
