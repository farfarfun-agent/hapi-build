#!/usr/bin/env bash
set -euo pipefail
app=$1
arch=$2
output=$3
case "$arch" in
  arm64) chip='Apple Silicon' ;;
  x86_64) chip='Intel' ;;
  *) exit 1 ;;
esac

work=$(mktemp -d "${RUNNER_TEMP:-$TMPDIR}/hapi-dmg.XXXXXXXX")
python3 -m venv "$work/venv"
"$work/venv/bin/python" -m pip install --quiet --disable-pip-version-check \
  dmgbuild==2.0.0 ds-store==1.3.4 mac-alias==2.2.4
xcrun swift macos/background.swift "$work" "$chip"
"$work/venv/bin/dmgbuild" -s macos/dmg.py -D "app=$app" \
  -D "background=$work/install.png" "Hapi - $chip" "$output"

# Simulate dragging Hapi from the mounted disk into an empty folder.
hdiutil verify "$output"
mount="$work/mounted"
mkdir "$mount"
diskutil image attach --readOnly --nobrowse --mountPoint "$mount" "$output"
trap 'diskutil eject "$mount"' EXIT
[[ "$(readlink "$mount/Applications")" == /Applications ]]
test -s "$mount/.DS_Store"
ditto "$mount/Hapi.app" "$work/Hapi.app"
codesign --verify --deep --strict "$work/Hapi.app"
[[ "$(xcrun lipo -archs "$work/Hapi.app/Contents/MacOS/Hapi")" == "$arch" ]]
echo "DMG install check passed ($arch)"
