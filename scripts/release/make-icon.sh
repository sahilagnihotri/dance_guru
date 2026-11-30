#!/bin/bash
# Regenerates the placeholder app icon into the asset catalog. Idempotent.
set -euo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
tmp="${TMPDIR:-/tmp}"
swiftc -module-cache-path "$tmp/make-icon-mc" -o "$tmp/make-icon" "$root/scripts/release/make-icon.swift"
"$tmp/make-icon" "$root/App/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png"
