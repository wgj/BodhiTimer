#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
operation="${1:-run}"
simulator="${BODHI_SIMULATOR_ID:-}"
if [[ -z "$simulator" ]]; then
  simulator="$(xcrun simctl list devices available -j | /usr/bin/python3 -c '
import json, sys
devices = [d for group in json.load(sys.stdin)["devices"].values() for d in group if d["name"].startswith("iPhone")]
devices.sort(key=lambda d: (d["state"] != "Booted", d["name"] != "iPhone 17 Pro"))
if not devices:
    sys.exit("Install an iPhone simulator runtime in Xcode first.")
print(devices[0]["udid"])
')"
fi
derived="$PWD/build/DerivedData"
if command -v xcodegen >/dev/null; then xcodegen generate; fi
case "$operation" in
  build|test|run) ;;
  *) echo "Usage: $0 [build|test|run]" >&2; exit 2 ;;
esac
action="$operation"
if [[ "$operation" == "run" ]]; then action=build; fi
xcodebuild -project BodhiTimer.xcodeproj -scheme BodhiTimer \
  -configuration Debug -destination "id=$simulator" \
  -derivedDataPath "$derived" -parallel-testing-enabled NO \
  CODE_SIGNING_ALLOWED=NO "$action"
if [[ "$operation" == "run" ]]; then
  state="$(xcrun simctl list devices booted)"
  if [[ "$state" != *"$simulator"* ]]; then xcrun simctl boot "$simulator"; fi
  xcrun simctl bootstatus "$simulator" -b
  app_bundle="$derived/Build/Products/Debug-iphonesimulator/BodhiTimer.app"
  bundle_identifier="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$app_bundle/Info.plist")"
  xcrun simctl install "$simulator" "$app_bundle"
  xcrun simctl launch "$simulator" "$bundle_identifier"
  open -a Simulator --args -CurrentDeviceUDID "$simulator"
fi
