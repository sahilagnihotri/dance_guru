#!/usr/bin/env bash
# Runs every Swift package's tests, then generates the Xcode project if needed and builds the app.
# Usage: scripts/dev/test.sh [--release]   (--release also runs the packages in release mode)
set -euo pipefail
# Run it from a normal terminal. Inside the Claude Code sandbox the Swift build service cannot write
# its own files, so there run the bare excluded command instead: swift test --package-path Packages/<name>
cd "$(dirname "$0")/../.."

status=0
for pkg in Packages/*/; do
  [ -f "$pkg/Package.swift" ] || continue
  echo "== swift test: $pkg"
  swift test --disable-sandbox --package-path "$pkg" || status=1
  if [ "${1:-}" = "--release" ]; then
    echo "== swift test -c release: $pkg"
    swift test -c release --disable-sandbox --package-path "$pkg" || status=1
  fi
done

# The project is generated, not tracked: rebuild it when missing or older than its spec.
if [ ! -d DanceGuru.xcodeproj ] || [ project.yml -nt DanceGuru.xcodeproj/project.pbxproj ]; then
  echo "== generating DanceGuru.xcodeproj"
  scripts/dev/gen-project.sh || status=1
fi
if [ -d DanceGuru.xcodeproj ]; then
  echo "== xcodebuild build"
  xcodebuild -project DanceGuru.xcodeproj -scheme DanceGuru \
    -destination 'generic/platform=iOS Simulator' build -quiet || status=1
fi

exit $status
