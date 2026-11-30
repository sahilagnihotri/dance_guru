#!/usr/bin/env bash
# Compiles App/Sources and runs App/UnitTests on macOS through a throwaway Swift package, without Xcode or
# xcodegen. A fast check, not a replacement for the iOS build: iOS-only APIs still need xcodebuild.
# Usage: scripts/dev/app-check.sh [dir]   (dir defaults to $TMPDIR/appcheck)
# Inside the Claude Code sandbox, run this once to lay out the package, then run bare:
#   swift test --package-path <dir>
set -euo pipefail
R="$(cd "$(dirname "$0")/../.." && pwd)"
D="${1:-${TMPDIR:-/tmp}/appcheck}"
rm -rf "$D"
mkdir -p "$D/Sources" "$D/Tests"
ln -s "$R/App/Sources" "$D/Sources/DanceGuru"
ln -s "$R/App/UnitTests" "$D/Tests/DanceGuruTests"
cat > "$D/Package.swift" <<SPEC
// swift-tools-version: 6.2
import PackageDescription
let package = Package(
    name: "AppCheck",
    platforms: [.macOS("26.0"), .iOS("26.0")],
    dependencies: [.package(path: "$R/Packages/DanceGuruKit"), .package(path: "$R/Packages/DanceGuruAudio"),
                   .package(path: "$R/Packages/DanceGuruStore")],
    targets: [
        .executableTarget(name: "DanceGuru", dependencies: ["DanceGuruKit", "DanceGuruAudio", "DanceGuruStore"],
                          path: "Sources/DanceGuru"),
        .testTarget(name: "DanceGuruTests", dependencies: ["DanceGuru"], path: "Tests/DanceGuruTests"),
    ]
)
SPEC
swift build --disable-sandbox --package-path "$D"
swift test --disable-sandbox --package-path "$D"
