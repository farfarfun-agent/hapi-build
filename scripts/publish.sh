#!/usr/bin/env bash
set -euo pipefail
repo="$GITHUB_REPOSITORY"
url="$GITHUB_SERVER_URL/$repo"
download="$url/releases/download/$TAG"
[[ "$(gh api "repos/tiann/hapi/commits/$TAG" --jq .sha)" == "$UPSTREAM" ]]

# Never replace published binaries when the same version is built again.
if gh release view "$TAG" --json url,isDraft > existing.json; then
  jq -e '.isDraft == false' existing.json >/dev/null || {
    echo "::error::An unpublished draft already exists for $TAG"
    exit 1
  }
  echo "保留已有版本 [$TAG]($url/releases/tag/$TAG)" >> "$GITHUB_STEP_SUMMARY"
  exit 0
fi

# Bundle both source trees at the exact commits used to build these clients.
src="HAPI-$TAG-source"
mkdir -p "$src/upstream" "$src/hapi-build"
curl -fsSL --retry 3 "https://codeload.github.com/tiann/hapi/tar.gz/$UPSTREAM" \
  | tar -xz --strip-components=1 -C "$src/upstream"
test -s "$src/upstream/LICENSE"
git archive "$BUILD" | tar -x -C "$src/hapi-build"
cp "clients/HAPI-$TAG-android/SOURCE.txt" "$src/"
cat > "$src/BUILD.txt" <<EOF
Upstream HAPI $TAG ($UPSTREAM), licensed under AGPL-3.0-only.
See upstream/LICENSE. This is an unofficial build by $repo.
Build definitions and scripts are in hapi-build/ at $BUILD.
Place upstream/ inside hapi-build/ as upstream/ and use .github/workflows/build.yml.
The Android build changes only the application ID via scripts/android-id.patch
and uses its own signing key. Apple builds use the unmodified upstream tree.
Build run: $url/actions/runs/$BUILD_RUN
EOF
tar -czf "release/$src.tar.gz" "$src"
(cd release && sha256sum HAPI-* > SHA256SUMS && sha256sum -c SHA256SUMS)

cat > notes.md <<EOF
基于 [tiann/hapi $TAG](https://github.com/tiann/hapi/tree/$UPSTREAM) 的社区构建，请按平台下载。

| 平台 | 直接下载 | 安装说明 |
| --- | --- | --- |
| Android | [APK]($download/HAPI-$TAG-android.apk) | 已独立签名，包名为 com.farfarfun.agent.hapi，可与官方版共存 |
| iPhone / iPad | [IPA]($download/HAPI-$TAG-ios-unsigned.ipa) | 未签名，安装前需要证书和描述文件 |
| macOS | [Mac 应用 ZIP]($download/HAPI-$TAG-macos-unsigned.app.zip) | Mac Catalyst，含 Apple 芯片和 Intel 架构，未签名、未公证，配对需要钥匙串权限 |

自建版未配置官方推送。安装后使用自己的 Hub 地址和令牌配对。

[校验清单]($download/SHA256SUMS) · [完整对应源码及构建脚本（AGPL-3.0-only）]($download/$src.tar.gz) · [构建记录]($url/actions/runs/$BUILD_RUN)
EOF
# Backfilling an older version must not change the latest download.
latest=$(gh api "repos/$repo/releases" --jq '[.[] | select(.draft == false and .prerelease == false)][0].tag_name // empty')
promote=true
if [[ -n "$latest" && "$(printf '%s\n' "$latest" "$TAG" | sort -V | tail -1)" != "$TAG" ]]; then
  promote=false
fi
# An explicit historical target can require workflow privileges even for an existing tag.
if git show-ref --verify --quiet "refs/tags/$TAG"; then
  [[ "$(git rev-parse "refs/tags/$TAG^{commit}")" == "$BUILD" ]]
  target=(--verify-tag)
else
  target=(--target "$BUILD")
fi
gh release create "$TAG" release/* "${target[@]}" --title "HAPI $TAG" \
  --latest="$promote" --notes-file notes.md
echo "已发布 [$TAG]($url/releases/tag/$TAG)" >> "$GITHUB_STEP_SUMMARY"
