#!/usr/bin/env bash
# Generates DanceGuru.xcodeproj from project.yml. Idempotent; the project is not tracked in git.
# Usage: scripts/dev/gen-project.sh
set -euo pipefail
cd "$(dirname "$0")/../.."
if ! command -v xcodegen >/dev/null; then
  echo "xcodegen is missing: brew install xcodegen" >&2
  exit 1
fi
xcodegen generate --spec project.yml --quiet
