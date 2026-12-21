#!/bin/bash
# Build, sign, install and open Greenlight Getaway on a physical iPhone.
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ $# -gt 1 || ${1:-} == -h || ${1:-} == --help ]]; then
  echo "Usage: [DEVELOPMENT_TEAM=TEAM_ID] $0 [iPhone-UDID]"
  exit 0
fi

team=${DEVELOPMENT_TEAM:-WXQR9NX4JT}
derived="$PWD/build/iphone"
mkdir -p "$derived"
xcrun devicectl list devices --json-output "$derived/devices.json"
device=$(python3 - "$derived/devices.json" "${1:-}" <<'PY'
import json, sys
phones = []
with open(sys.argv[1]) as source:
    for entry in json.load(source)["result"]["devices"]:
        props = entry.get("properties", {})
        hw = props.get("hardware", entry.get("hardwareProperties", {}))
        if hw.get("deviceType") != "iPhone" or hw.get("reality") != "physical":
            continue
        state = props.get("connection", {}).get("state") or entry.get("connectionProperties", {}).get("tunnelState")
        if (hw["udid"] == sys.argv[2] if sys.argv[2] else state == "connected"):
            phones.append(hw["udid"])
if len(phones) != 1:
    sys.exit("Connect and unlock one iPhone or pass its UDID from the list above.")
print(phones[0])
PY
)

echo "Building Greenlight Getaway for $device"
flutter pub get
# Flutter prepares the plugins. Xcode handles signing for the chosen device.
flutter build ios --release --config-only --no-codesign --no-pub \
  --dart-define="LEVEL_PREVIEW=${LEVEL_PREVIEW:-true}"
xcodebuild -quiet -workspace ios/Runner.xcworkspace -scheme Runner \
  -configuration Release -destination "id=$device" -derivedDataPath "$derived" \
  -allowProvisioningUpdates DEVELOPMENT_TEAM="$team" build

app="$derived/Build/Products/Release-iphoneos/Runner.app"
bundle=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$app/Info.plist")
xcrun devicectl device install app --device "$device" "$app"
echo "Installed Greenlight Getaway. Keep the phone unlocked to launch it."
xcrun devicectl device process launch --device "$device" --terminate-existing "$bundle"
