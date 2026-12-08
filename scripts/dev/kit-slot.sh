#!/usr/bin/env bash
# At most KIT_SLOTS kit test runs (swift test on DanceGuruKit) at once. Six workers each starting
# a kit run whenever the load dips drove the 1 minute load to 123 on 18 cores (round 14).
#
# Usage:
#   scripts/dev/kit-slot.sh acquire <label>   waits for a free slot, then takes it
#   scripts/dev/kit-slot.sh release <label>   gives back the slot this label holds
#   scripts/dev/kit-slot.sh status            prints the holders
#
# Inside the Claude Code sandbox swift test must run bare, so this cannot wrap the run. Call
# acquire, then the bare swift test command, then release, as three separate commands.
# A slot older than SLOT_STALE_MIN minutes (default 20) is treated as abandoned and taken over,
# because a killed agent never releases. The sandbox hides other agents' processes, so age is the
# only liveness signal that works for every caller.
set -euo pipefail
R="$(cd "$(dirname "$0")/../.." && pwd)"
DIR="${KIT_SLOT_DIR:-$R/DerivedData/.kit-slots}"
SLOTS="${KIT_SLOTS:-2}"
STALE_MIN="${SLOT_STALE_MIN:-20}"
WAIT_MAX_MIN="${SLOT_WAIT_MAX_MIN:-90}"
cmd="${1:-status}"; label="${2:-}"

age_min() {
  local now mtime
  now=$(date +%s); mtime=$(stat -f %m "$1" 2>/dev/null || stat -c %Y "$1" 2>/dev/null || echo "$now")
  echo $(( (now - mtime) / 60 ))
}

case "$cmd" in
  acquire)
    [ -n "$label" ] || { echo "usage: $0 acquire <label>" >&2; exit 2; }
    mkdir -p "$DIR"
    waited=0
    while :; do
      for i in $(seq 1 "$SLOTS"); do
        s="$DIR/slot-$i"
        if [ -d "$s" ] && [ "$(age_min "$s")" -ge "$STALE_MIN" ]; then
          echo "kit-slot: taking over stale slot $i held by $(cat "$s/holder" 2>/dev/null || echo ?)" >&2
          rm -rf "$s"
        fi
        if mkdir "$s" 2>/dev/null; then
          echo "$label" > "$s/holder"
          echo "kit-slot: slot $i acquired by $label"
          exit 0
        fi
      done
      if [ "$waited" -ge $(( WAIT_MAX_MIN * 60 )) ]; then
        echo "kit-slot: no slot free after ${WAIT_MAX_MIN} min, giving up" >&2; exit 1
      fi
      [ $(( waited % 60 )) -eq 0 ] && echo "kit-slot: waiting ($(cat "$DIR"/slot-*/holder 2>/dev/null | tr '\n' ' '))" >&2
      sleep 5; waited=$(( waited + 5 ))
    done
    ;;
  release)
    [ -n "$label" ] || { echo "usage: $0 release <label>" >&2; exit 2; }
    for s in "$DIR"/slot-*; do
      [ -d "$s" ] || continue
      if [ "$(cat "$s/holder" 2>/dev/null)" = "$label" ]; then
        rm -rf "$s"; echo "kit-slot: released by $label"; exit 0
      fi
    done
    echo "kit-slot: $label holds no slot"
    ;;
  status)
    found=0
    for s in "$DIR"/slot-*; do
      [ -d "$s" ] || continue
      found=1; echo "$(basename "$s") held by $(cat "$s/holder" 2>/dev/null || echo ?) for $(age_min "$s") min"
    done
    [ "$found" -eq 1 ] || echo "all $SLOTS free"
    ;;
  *) echo "usage: $0 acquire|release <label> | status" >&2; exit 2 ;;
esac
