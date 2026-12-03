#!/usr/bin/env bash
# Prints a short summary of the newest xcodebuild run under a derived data folder: compiler errors from
# the build log, then the failed tests and the totals from the test result bundle. For when the full
# xcodebuild output is too long to read, and xcresulttool cannot run (it needs the system temp folder).
# Usage: scripts/dev/last-test-summary.sh [derived-data-folder]   (default DerivedData/main)
set -uo pipefail
cd "$(dirname "$0")/../.."
data="${1:-DerivedData/main}"
export LC_ALL=C
build=$(ls -t "$data"/Logs/Build/*.xcactivitylog 2>/dev/null | head -1)
if [ -n "$build" ]; then
  echo "== build log $(basename "$build")"
  gunzip -c "$build" 2>/dev/null | tr '\r' '\n' | grep -a "error:" | cut -c1-300 | sort -u | head -30
fi
result=$(ls -dt "$data"/Logs/Test/*.xcresult 2>/dev/null | head -1)
if [ -n "$result" ]; then
  echo "== test result $(basename "$result")"
  for f in "$result"/Data/data.*; do
    zstd -dc "$f" 2>/dev/null | tr '\r' '\n' 2>/dev/null | grep -a -E "^[^ ]+ (Test|Suite) .*(failed after|recorded an issue|skipped)|^[^ ]+ Test run with" 2>/dev/null
  done | cut -c1-400 | sort -u | head -60
fi
exit 0
