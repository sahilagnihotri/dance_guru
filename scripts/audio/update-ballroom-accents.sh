#!/usr/bin/env bash
# Refresh the committed per excerpt accent means (BallroomTangoMeasuredAccents.swift) from the last
# run of the Ballroom dataset evaluation. Run first:
#   scripts/audio/fetch-ballroom-dataset.sh
#   swift test --package-path Packages/DanceGuruAudio --filter BallroomDatasetEvaluation
# The evaluation writes DerivedData/ballroom-dataset/tango-accents.generated.txt; this script puts
# its rows between the BEGIN and END markers of the Swift file. Idempotent.
set -euo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
src="$root/DerivedData/ballroom-dataset/tango-accents.generated.txt"
dst="$root/Packages/DanceGuruAudio/Tests/DanceGuruAudioTests/BallroomTangoMeasuredAccents.swift"
[[ -f "$src" ]] || { echo "missing $src: run the evaluation first" >&2; exit 1; }
tmp="$dst.tmp"
awk -v src="$src" '
  /BEGIN measured rows/ { print; while ((getline line < src) > 0) print line; skip = 1; next }
  /END measured rows/ { skip = 0 }
  !skip { print }
' "$dst" > "$tmp"
mv "$tmp" "$dst"
echo "rows: $(grep -c '^        ("' "$dst")"
