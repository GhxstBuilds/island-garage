#!/bin/bash
set -euo pipefail
device=$(xcrun simctl list devices available -j | python3 -c '
import json,sys
phones = [d for k,ds in json.load(sys.stdin)["devices"].items() if ".iOS-" in k for d in ds if d["name"].startswith("iPhone")]
print(next((d for d in phones if d["name"]=="iPhone 16 Pro"), phones[0])["udid"])')
xcrun simctl boot "$device"
xcodebuild -project IslandGarage.xcodeproj -scheme IslandGarage \
    -configuration Debug -sdk iphonesimulator -destination "id=$device" \
    -derivedDataPath "$PWD/build" CODE_SIGNING_ALLOWED=NO build
xcrun simctl bootstatus "$device" -b
xcrun simctl install "$device" build/Build/Products/Debug-iphonesimulator/IslandGarage.app
mkdir -p build/screens
for tab in garage fleet studio settings; do
    xcrun simctl launch --terminate-running-process "$device" com.islandgarage.app --preview-tab "$tab"
    sleep 5
    xcrun simctl io "$device" screenshot "build/screens/$tab.png"
done
