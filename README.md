# HAPI 客户端构建

从 [tiann/hapi](https://github.com/tiann/hapi) 的正式版本编译原生 Android、iOS 和 macOS 客户端。手动触发，默认在三端成功后发布到 GitHub Releases。工作流不会连接你的 Hub，也不需要 Hub 令牌、模型密钥或服务器地址。

## 下载安装包

打开 [最新 Release](https://github.com/farfarfun-agent/hapi-build/releases/latest)，在平台表格中直接下载 APK、IPA 或 Mac 应用 ZIP，无需登录。历史版本见 [Releases](https://github.com/farfarfun-agent/hapi-build/releases)。这是社区自建版，Android 已独立签名，两个 Apple 包需要自行签名。

下载同一版本的 `SHA256SUMS` 和所需安装包，在下载目录执行 `shasum -a 256 --ignore-missing -c SHA256SUMS`。如当前系统不支持 `--ignore-missing`，可执行 `shasum -a 256 文件名` 并与清单中的对应行比对。

## 官方端型

[上游 v0.37.4 的商店版](https://github.com/tiann/hapi/blob/v0.37.4/docs/guide/native-apps.md) 支持 Android 8+、iOS/iPadOS 17+ 和 macOS 14+（Apple 芯片）。这些应用共用同一个 Hub。Mac 端来自 iOS 工程的 Mac Catalyst 目标，本仓库同时编译 Intel 架构，构建检查只验证二进制中包含对应架构。

Windows、Linux 和其他有浏览器的设备可用 Web/PWA。上游还提供 Telegram Mini App。上述网页入口，以及用于运行 Hub、Runner 的命令行工具均不在本工作流的打包范围内。

## 开始构建

1. 打开 [Actions → Build HAPI](https://github.com/farfarfun-agent/hapi-build/actions/workflows/build.yml)，点击 **Run workflow**，选择 `main`。
2. `version` 默认 `latest`，也可以填写 `v0.37.4` 或 `0.37.4`。`platform` 选择 `all`、`android`、`ios` 或 `macos`。
3. 保持 `publish` 勾选且选择 `all`，三端通过校验后自动发布与上游同名的版本。仅编译单端或取消勾选时，可在运行详情底部的 **Artifacts** 下载以 `HAPI-` 开头的压缩包，保留 30 天。

同一版本已发布时会保留原有附件。补发未发布的完整构建时，打开 [Publish HAPI](https://github.com/farfarfun-agent/hapi-build/actions/workflows/release.yml)，选择 `main` 并填写成功的三端构建运行 ID（运行链接里 `/runs/` 后面的数字）。无需重新编译，原始 Artifacts 须仍在保留期内。

用 GitHub CLI 单独构建 Mac 客户端时，可以执行以下命令。

```sh
gh workflow run build.yml -R farfarfun-agent/hapi-build --ref main -f version=v0.37.4 -f platform=macos
```

## 产物与安装

| 平台 | 产物 | 使用条件 |
| --- | --- | --- |
| Android | `HAPI-版本-android.apk` | 已用内部测试证书签名。Android 8 及以上，允许安装该来源的应用后可安装 |
| iOS / iPadOS | `HAPI-版本-ios-unsigned.ipa` | 真机 arm64 包，需签名和匹配的描述文件，不能直接安装 |
| macOS | `HAPI-版本-macos-unsigned.app.zip` | Mac Catalyst 通用包，包含 arm64 和 x86_64，需正式签名才能可靠使用钥匙串配对 |

安装后使用客户端的手动配对或扫码功能连接 Hub。自建版未配置官方推送和 Passkey 接入。

### Android 签名

使用 JDK 21 和上游 Gradle Wrapper。保留完整提交历史以计算版本号，通过 [补丁](scripts/android-id.patch) 将应用 ID 改为 `com.farfarfun.agent.hapi`，可与官方版共存。中间产物 `unsigned-android-*` 只保留一天，不能直接安装。

签名在独立的 Ubuntu 任务中完成，只在 `main` 上执行。该任务使用仓库 Actions Secrets 中的 `ANDROID_P12_BASE64`（PKCS#12 的 Base64，别名 `hapi`）和 `ANDROID_P12_PASSWORD`（密钥及容器共用密码）。签名后验证 APK 签名、对齐和应用 ID。保管好证书备份，换签名后旧安装无法直接覆盖升级。

### Apple 签名

使用 GitHub 的 `xcode-27` 环境及上游 `Hapi` scheme 构建 Release。保留原生通知扩展，未上传 Apple 证书，未公证，也不会提交到应用商店。

要在设备上使用，按 [上游 Apple 开发说明](https://github.com/tiann/hapi/blob/v0.37.4/ios/README.md) 为 `Hapi` 和 `HapiNotificationService` 配置自己的 Team、Bundle ID、匹配的描述文件和共享 Keychain 访问组，再签名。Mac 端仅用临时签名可能导致配对时报 `Could not save`。上游 v0.37.4 要求 iOS 17 或 macOS 14 及以上。

## 来源与复核

每次运行将版本解析为同一个上游提交，各平台共用这个 SHA。每个 Actions 成品附带 `SOURCE.txt`、构建仓库提交链接和 `SHA256SUMS`。Android 另附包名补丁。Release 包含三个独立安装包、完整源码包和校验清单。请选择名称以 `-source.tar.gz` 结尾的附件获取上游源码及构建脚本，GitHub 自动生成的 Source code 只包含构建仓库。上游采用 [AGPL-3.0-only](https://github.com/tiann/hapi/blob/main/LICENSE)，对外分发时请同时履行许可证及对应源码提供义务。
