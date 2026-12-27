#!/usr/bin/env bash
set -euo pipefail
repo="$GITHUB_REPOSITORY"
url="$GITHUB_SERVER_URL/$repo"
download="$url/releases/download/$RELEASE_TAG"
[[ "$(gh api "repos/tiann/hapi/commits/$TAG" --jq .sha)" == "$UPSTREAM" ]]

# Never replace published binaries when the same version is built again.
if gh release view "$RELEASE_TAG" --json url,isDraft > existing.json; then
  jq -e '.isDraft == false' existing.json >/dev/null || {
    echo "::error::An unpublished draft already exists for $TAG"
    exit 1
  }
  echo "保留已有版本 [$RELEASE_TAG]($url/releases/tag/$RELEASE_TAG)" >> "$GITHUB_STEP_SUMMARY"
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
and uses its own signing key. The iOS build uses the unmodified upstream tree.
macOS builds use macos/prepare.py and macos/finish.sh to set an independent
bundle ID and store credentials in the user's default macOS keychain.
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
| Mac · Apple 芯片 | [ARM64 DMG]($download/HAPI-$TAG-macos-arm64.dmg) | M 系列芯片 |
| Mac · Intel | [x86_64 DMG]($download/HAPI-$TAG-macos-x86_64.dmg) | Intel 处理器 |

Mac 版使用独立应用 ID 和 macOS 登录钥匙串。请退出旧版，打开对应的 DMG，将 Hapi 拖入右侧「应用程序」。从通用包升级后请重新配对。若系统询问钥匙串权限，请核对应用后再授权。Mac 包采用本地签名，未通过 Apple 开发者签名和公证，系统可能阻止首次打开。

自建版未配置官方推送。安装后使用自己的 Hub 地址和令牌配对。

[校验清单]($download/SHA256SUMS) · [完整对应源码及构建脚本（AGPL-3.0-only）]($download/$src.tar.gz) · [构建记录]($url/actions/runs/$BUILD_RUN)
EOF
# Backfilling an older version must not change the latest download.
latest=$(gh api "repos/$repo/releases" --jq '[.[] | select(.draft == false and .prerelease == false)][0].tag_name // empty')
promote=true
if [[ -n "$latest" && "$(printf '%s\n' "$latest" "$RELEASE_TAG" | sort -V | tail -1)" != "$RELEASE_TAG" ]]; then
  promote=false
fi
# An explicit historical target can require workflow privileges even for an existing tag.
if git show-ref --verify --quiet "refs/tags/$RELEASE_TAG"; then
  [[ "$(git rev-parse "refs/tags/$RELEASE_TAG^{commit}")" == "$BUILD" ]]
  target=(--verify-tag)
else
  target=(--target "$BUILD")
fi
gh release create "$RELEASE_TAG" release/* "${target[@]}" --title "HAPI $RELEASE_TAG" \
  --latest="$promote" --notes-file notes.md
echo "已发布 [$RELEASE_TAG]($url/releases/tag/$RELEASE_TAG)" >> "$GITHUB_STEP_SUMMARY"
