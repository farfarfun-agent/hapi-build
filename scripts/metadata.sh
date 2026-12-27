#!/usr/bin/env bash
set -euo pipefail
cd dist
printf 'HAPI %s\nhttps://github.com/tiann/hapi/tree/%s\nBuild: %s/%s/commit/%s\nLicense: AGPL-3.0-only\n' \
  "$TAG" "$SHA" "$GITHUB_SERVER_URL" "$GITHUB_REPOSITORY" "$GITHUB_SHA" > SOURCE.txt
shasum -a 256 "$1" > SHA256SUMS
cat SHA256SUMS >> "$GITHUB_STEP_SUMMARY"
