#!/usr/bin/env bash
set -euo pipefail
build=${1:?Expected build commit}
[[ "$build" =~ ^[0-9a-f]{40}$ ]]
files=(clients/HAPI-*-android/SOURCE.txt)
[[ ${#files[@]} == 1 && -f "${files[0]}" ]]
source_file=${files[0]}
tag=$(sed -n '1s/^HAPI //p' "$source_file")
sha=$(sed -n '2s|^https://github.com/tiann/hapi/tree/||p' "$source_file")
[[ "$tag" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ && "$sha" =~ ^[0-9a-f]{40}$ ]]
grep -Fxq "Build: https://github.com/$GITHUB_REPOSITORY/commit/$build" "$source_file"

mkdir release
for pair in android:apk ios-unsigned:ipa macos-arm64:app.zip macos-x86_64:app.zip; do
  name="HAPI-$tag-${pair%:*}"
  dir="clients/$name"
  file="$name.${pair#*:}"
  cmp "$source_file" "$dir/SOURCE.txt"
  test -s "$dir/$file"
  (cd "$dir" && shasum -a 256 "$file") | diff - "$dir/SHA256SUMS"
  cp "$dir/$file" release/
done
git show "$build:scripts/android-id.patch" | cmp - "clients/HAPI-$tag-android/android-id.patch"
printf 'TAG=%s\nUPSTREAM=%s\n' "$tag" "$sha" >> "$GITHUB_ENV"

# The original universal v0.37.4 stays available as a historical release.
revision="$tag"
if [[ "$tag" == v0.37.4 ]]; then revision="$tag-r2"; fi
printf 'RELEASE_TAG=%s\n' "$revision" >> "$GITHUB_ENV"
