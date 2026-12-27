#!/usr/bin/env bash
set -euo pipefail

if [[ -d /Applications/Xcode_27.1.app ]]; then
  export DEVELOPER_DIR=/Applications/Xcode_27.1.app/Contents/Developer
fi
xcodebuild -version
case "$TARGET" in
  ios)
    destination='generic/platform=iOS'
    products=Release-iphoneos
    binary=Hapi
    arches=arm64
    ;;
  macos)
    destination='generic/platform=macOS,variant=Mac Catalyst'
    products=Release-maccatalyst
    binary=Contents/MacOS/Hapi
    arches='arm64 x86_64'
    ;;
  *) exit 1 ;;
esac
derived="$RUNNER_TEMP/DerivedData"
xcodebuild build -quiet -project upstream/ios/Hapi.xcodeproj -scheme Hapi \
  -configuration Release -destination "$destination" -derivedDataPath "$derived" \
  -onlyUsePackageVersionsFromResolvedFile \
  CODE_SIGNING_ALLOWED=NO ONLY_ACTIVE_ARCH=NO ARCHS="$arches"
app="$derived/Build/Products/$products/Hapi.app"
test -x "$app/$binary"
for arch in $arches; do
  xcrun lipo "$app/$binary" -verify_arch "$arch"
done
xcrun lipo -info "$app/$binary"
mkdir -p dist
if [[ "$TARGET" == ios ]]; then
  file="HAPI-$TAG-ios-unsigned.ipa"
  test -d "$app/PlugIns/HapiNotificationService.appex"
  mkdir Payload
  ditto "$app" Payload/Hapi.app
  ditto -c -k --keepParent --norsrc Payload "dist/$file"
else
  file="HAPI-$TAG-macos-unsigned.app.zip"
  test -d "$app/Contents/PlugIns/HapiNotificationService.appex"
  ditto -c -k --keepParent --norsrc "$app" "dist/$file"
fi
unzip -tq "dist/$file"
bash scripts/metadata.sh "$file"
