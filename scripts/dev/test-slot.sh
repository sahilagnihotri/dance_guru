#!/usr/bin/env bash
# One app test run at a time (DG-93). Two xcodebuild runs that launch DanceGuruTests on the same
# destination at once fail with "Could not launch DanceGuruTests" because the bundle id is in use.
#
# Usage:
#   scripts/dev/test-slot.sh acquire <label>   waits until the slot is free, then takes it
#   scripts/dev/test-slot.sh release <label>   gives it back (only the holder's label releases it)
#   scripts/dev/test-slot.sh status            prints the holder, if any
#
# Inside the Claude Code sandbox xcodebuild must run bare, so this cannot wrap the run. Call
# acquire, then the bare xcodebuild command, then release, as three separate commands.
# A slot older than SLOT_STALE_MIN minutes (default 30) is treated as abandoned and taken over,
# because a killed agent never releases. The sandbox hides other agents' processes, so age is the
# only liveness signal that works for every caller.
set -euo pipefail
R="$(cd "$(dirname "$0")/../.." && pwd)"
LOCK="${SLOT_LOCK_DIR:-$R/DerivedData/.test-slot}"
STALE_MIN="${SLOT_STALE_MIN:-30}"
WAIT_MAX_MIN="${SLOT_WAIT_MAX_MIN:-60}"
cmd="${1:-status}"; label="${2:-}"

holder() { cat "$LOCK/holder" 2>/dev/null || echo "?"; }
age_min() {
  local now mtime
  now=$(date +%s); mtime=$(stat -f %m "$LOCK" 2>/dev/null || stat -c %Y "$LOCK" 2>/dev/null || echo "$now")
  echo $(( (now - mtime) / 60 ))
}

case "$cmd" in
  acquire)
    [ -n "$label" ] || { echo "usage: $0 acquire <label>" >&2; exit 2; }
    mkdir -p "$(dirname "$LOCK")"
    waited=0
    until mkdir "$LOCK" 2>/dev/null; do
      if [ ! -d "$LOCK" ]; then
        echo "test-slot: cannot create $LOCK (not writable?)" >&2; exit 1
      fi
      if [ "$(age_min)" -ge "$STALE_MIN" ]; then
        echo "test-slot: taking over a stale slot held by $(holder) for $(age_min) min" >&2
        rm -rf "$LOCK"; continue
      fi
      if [ "$waited" -ge $(( WAIT_MAX_MIN * 60 )) ]; then
        echo "test-slot: still held by $(holder) after ${WAIT_MAX_MIN} min, giving up" >&2; exit 1
      fi
      [ $(( waited % 60 )) -eq 0 ] && echo "test-slot: waiting for $(holder)" >&2
      sleep 5; waited=$(( waited + 5 ))
    done
    echo "$label" > "$LOCK/holder"
    echo "test-slot: acquired by $label"
    ;;
  release)
    [ -n "$label" ] || { echo "usage: $0 release <label>" >&2; exit 2; }
    if [ ! -d "$LOCK" ]; then echo "test-slot: not held"; exit 0; fi
    if [ "$(holder)" != "$label" ]; then
      echo "test-slot: held by $(holder), not $label; leaving it" >&2; exit 1
    fi
    rm -rf "$LOCK"; echo "test-slot: released by $label"
    ;;
  status)
    if [ -d "$LOCK" ]; then echo "held by $(holder) for $(age_min) min"; else echo "free"; fi
    ;;
  *) echo "usage: $0 acquire|release <label> | status" >&2; exit 2 ;;
esac
