#!/usr/bin/env bash
set -euo pipefail
app=$1
arch=$2
lib="$app/Contents/Frameworks/HapiLogin.dylib"
extension="$app/Contents/PlugIns/HapiNotificationService.appex"
mkdir -p "$app/Contents/Frameworks"
xcrun --sdk macosx clang -target "$arch-apple-macos14.0" -dynamiclib \
  -Wall -Werror -Wno-deprecated-declarations -framework Security -framework CoreFoundation \
  -install_name @rpath/HapiLogin.dylib macos/LoginKeychain.c -o "$lib"

# A single-architecture app must also ship matching nested binaries.
for binary in "$app/Contents/MacOS/Hapi" "$extension/Contents/MacOS/HapiNotificationService" "$lib"; do
  actual=$(xcrun lipo -archs "$binary")
  echo "$binary: $actual"
  [[ "$actual" == "$arch" ]]
done
[[ "$(plutil -extract CFBundleIdentifier raw "$app/Contents/Info.plist")" == com.farfarfun.agent.hapi.mac ]]
for code in "$lib" "$extension" "$app"; do
  codesign --force --sign - --timestamp=none "$code"
done
codesign --verify --deep --strict --verbose=2 "$app"

# Exercise the actual adapter and packaged dylib across process restarts.
# The Xcode runner is arm64. Intel execution requires an Intel host or Rosetta.
if [[ "$(uname -m)" == "$arch" ]] || /usr/bin/arch "-$arch" /usr/bin/true 2>/dev/null; then
  testapp="$RUNNER_TEMP/Check.app"
  mkdir -p "$testapp/Contents/"{MacOS,Frameworks}
  cp "$lib" "$testapp/Contents/Frameworks/"
  cp "$app/Contents/Info.plist" "$testapp/Contents/Info.plist"
  plutil -replace CFBundleExecutable -string Check "$testapp/Contents/Info.plist"
  plutil -replace CFBundleIdentifier -string com.farfarfun.agent.hapi.test "$testapp/Contents/Info.plist"
  xcrun swiftc -swift-version 6 -sdk "$(xcrun --sdk macosx --show-sdk-path)" \
    -target "$arch-apple-ios17.0-macabi" -parse-as-library \
    upstream/ios/Packages/HapiKit/Sources/HapiClient/Auth/KeychainStore.swift macos/check.swift \
    -o "$testapp/Contents/MacOS/Check"
  codesign --force --sign - "$testapp"
  account=$(uuidgen)
  "$testapp/Contents/MacOS/Check" write "$account"
  "$testapp/Contents/MacOS/Check" read "$account"
  echo "Keychain restart test passed ($arch)"
else
  echo "::warning::No $arch runtime on this host. Verified architecture and signature only."
fi
