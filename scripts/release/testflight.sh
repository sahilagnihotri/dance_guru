#!/bin/bash
# Archives Dance Guru and uploads it to TestFlight. Run from a normal terminal (not the Claude sandbox),
# signed in to Xcode with the Agnihotri AS developer account.
#
# Before the first run:
#   1. Confirm the bundle id se.agnihotri.danceguru; App Store Connect > Apps > + > New App with that id.
#   2. CloudKit console: deploy the development schema to production, or TestFlight builds start with no schema.
#
# Usage: scripts/release/testflight.sh            archive, then upload
#        scripts/release/testflight.sh --no-upload archive and export an .ipa only
set -euo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
build="$root/build/release"
archive="$build/DanceGuru.xcarchive"
options="$root/scripts/release/ExportOptions.plist"

# Self-heal: the project is generated, and the icon must exist or App Store Connect rejects the upload.
[ -d "$root/DanceGuru.xcodeproj" ] || "$root/scripts/dev/gen-project.sh"
[ -f "$root/App/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png" ] || "$root/scripts/release/make-icon.sh"

if [ "${1:-}" = "--no-upload" ]; then
  options="$build/ExportOptions-local.plist"
  mkdir -p "$build"
  sed 's#<string>upload</string>#<string>export</string>#' "$root/scripts/release/ExportOptions.plist" > "$options"
fi

rm -rf "$archive"
xcodebuild -project "$root/DanceGuru.xcodeproj" -scheme DanceGuru -configuration Release \
  -destination generic/platform=iOS -archivePath "$archive" -allowProvisioningUpdates archive
xcodebuild -exportArchive -archivePath "$archive" -exportOptionsPlist "$options" \
  -exportPath "$build/export" -allowProvisioningUpdates
echo "Done. With upload, the build shows in App Store Connect > TestFlight after processing (about 15 min)."
