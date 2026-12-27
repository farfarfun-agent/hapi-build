#!/usr/bin/env bash
set -euo pipefail

tools=$(find "$ANDROID_HOME/build-tools" -maxdepth 1 -mindepth 1 -type d | sort -V | tail -1)
apk="HAPI-$TAG-android.apk"
mkdir -p dist
umask 077
store=$(mktemp "$RUNNER_TEMP/hapi.XXXXXXXX")
trap 'rm -f "$store"' EXIT
printf '%s' "${P12:?Missing ANDROID_P12_BASE64}" | base64 --decode > "$store"
unset P12
: "${PASSWORD:?Missing ANDROID_P12_PASSWORD}"
"$tools/apksigner" sign --ks "$store" --ks-type PKCS12 --ks-key-alias hapi \
  --ks-pass env:PASSWORD --out "dist/$apk" input/unsigned.apk
unset PASSWORD
"$tools/apksigner" verify --verbose --print-certs "dist/$apk"
"$tools/zipalign" -c 4 "dist/$apk"
package=$("$tools/aapt" dump badging "dist/$apk" | sed -n '1p')
echo "$package"
[[ "$package" == "package: name='com.farfarfun.agent.hapi' "* ]]
cp scripts/android-id.patch dist/
bash scripts/metadata.sh "$apk"
