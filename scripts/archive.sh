#!/bin/bash
set -euo pipefail

if [[ $# -gt 1 ]]; then
  echo "Usage: $0 [archive-path]" >&2
  exit 2
fi

cd "$(dirname "$0")/.."
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
if [[ ! -d "$DEVELOPER_DIR/Platforms/iPhoneOS.platform" ]]; then
  echo "Set DEVELOPER_DIR to a full Xcode installation with the iOS SDK." >&2
  exit 1
fi

archive_path="${1:-$PWD/build/archives/BodhiTimer-$(date +%Y%m%d-%H%M%S).xcarchive}"
if [[ -e "$archive_path" ]]; then
  echo "Archive already exists: $archive_path" >&2
  echo "Choose a new archive path." >&2
  exit 1
fi
mkdir -p "$(dirname "$archive_path")"

# Keep the project's signing settings. Do not regenerate the project or request
# account, certificate, device, or provisioning profile changes from Apple.
/usr/bin/xcodebuild \
  -project BodhiTimer.xcodeproj \
  -scheme BodhiTimer \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  -sdk iphoneos \
  -derivedDataPath "$PWD/build/DerivedData-AppStore" \
  -archivePath "$archive_path" \
  archive

echo "Archive created: $archive_path"
echo "Open this archive in Xcode Organizer to validate and distribute it."
