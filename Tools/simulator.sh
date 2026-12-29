#!/bin/bash
set -euo pipefail
device=$(xcrun simctl list devices available -j | python3 -c '
import json,sys
phones = [d for k,ds in sorted(json.load(sys.stdin)["devices"].items()) if ".iOS-" in k for d in ds if d["name"].startswith("iPhone")]
print(next((d for d in phones if d["name"]=="iPhone 15 Pro"), phones[0])["udid"])')
xcodebuild -project IslandGarage.xcodeproj -scheme IslandGarage \
    -configuration Debug -sdk iphonesimulator -destination "id=$device" \
    -derivedDataPath "$PWD/build" CODE_SIGNING_ALLOWED=NO build
xcrun simctl bootstatus "$device" -b
app=com.islandgarage.app
xcrun simctl install "$device" build/Build/Products/Debug-iphonesimulator/IslandGarage.app
mkdir -p build/screens
folder="$(xcrun simctl get_app_container "$device" "$app" data)/Documents"
diagnose() {
    tail -80 "$PWD/build/app-errors.txt" || true
    find "$HOME/Library/Logs/DiagnosticReports" -name 'IslandGarage*.ips' -exec head -c 6500 {} \;
}
trap diagnose ERR
launch=$(xcrun simctl launch --stderr="$PWD/build/app-errors.txt" "$device" "$app" --capture-tabs)
pid=${launch##* }
echo "$launch"
for tab in garage fleet studio settings; do
    for i in {1..90}; do
        kill -0 "$pid"
        if test -f "$folder/$tab"; then break; fi
        sleep 1
    done
    test -f "$folder/$tab"
    sleep 2
    xcrun simctl io "$device" screenshot "build/screens/$tab.png"
    kill -0 "$pid"
    unlink "$folder/$tab"
done
