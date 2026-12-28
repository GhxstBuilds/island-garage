#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
if compgen -G 'NewSprites/*.png' >/dev/null; then
    python3 ./import_sprites.py
fi
xcodegen generate --spec project.yml
xcodebuild -project IslandGarage.xcodeproj -scheme IslandGarage \
    -configuration Release -sdk iphoneos -destination 'generic/platform=iOS' \
    -derivedDataPath "$PWD/build" CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO \
    CODE_SIGN_IDENTITY="" build

app=build/Build/Products/Release-iphoneos/IslandGarage.app
widget="$app/PlugIns/IslandGarageWidget.appex"
for bundle in "$app" "$widget"; do
    for resource in Assets.car IslandMotion.ttf MotionEven.ttf MotionOdd.ttf; do
        test -s "$bundle/$resource" || { echo "Missing $bundle/$resource" >&2; exit 1; }
    done
done
plist=/usr/libexec/PlistBuddy
test "$("$plist" -c 'Print :CFBundleIdentifier' "$app/Info.plist")" = com.islandgarage.app
test "$("$plist" -c 'Print :CFBundleIdentifier' "$widget/Info.plist")" = com.islandgarage.app.widget
test "$("$plist" -c 'Print :NSSupportsLiveActivities' "$app/Info.plist")" = true
stage="$(mktemp -d "$PWD/build/package.XXXXXX")"
trap 'rm -rf "$stage"' EXIT
mkdir "$stage/Payload"
ditto "$app" "$stage/Payload/IslandGarage.app"
(cd "$stage" && /usr/bin/zip -qry IslandGarage.ipa Payload)
mv "$stage/IslandGarage.ipa" IslandGarage.ipa
echo "Unsigned IPA ready at $PWD/IslandGarage.ipa"
