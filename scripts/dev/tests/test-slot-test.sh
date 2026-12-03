#!/usr/bin/env bash
# Tests scripts/dev/test-slot.sh against a lock in a temporary directory. Run: scripts/dev/tests/test-slot-test.sh
set -uo pipefail
S="$(cd "$(dirname "$0")/.." && pwd)/test-slot.sh"
B="${TMPDIR:-/tmp}"; T="$(mktemp -d "$B/slot-test.XXXXXX" 2>/dev/null || mktemp -d "$(dirname "$0")/../../../DerivedData/slot-test.XXXXXX")" || exit 1; export SLOT_LOCK_DIR="$T/slot"; fail=0
check() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; fail=1; fi; }

mkdir -p "$T/ro"; chmod 555 "$T/ro"
check "an unwritable lock dir fails fast instead of waiting" 'out=$(SLOT_LOCK_DIR="$T/ro/slot" SLOT_WAIT_MAX_MIN=0 "$S" acquire z 2>&1); [[ $out == *"cannot create"* ]]'
chmod 755 "$T/ro"
check "free at start" '[ "$("$S" status)" = free ]'
check "a acquires" '"$S" acquire a >/dev/null'
check "status names a" '"$S" status | grep -q "held by a"'
check "b cannot release a's slot" '! "$S" release b 2>/dev/null'
check "b waits then gives up while a holds it" 'SLOT_WAIT_MAX_MIN=0 SLOT_STALE_MIN=99 "$S" acquire b 2>/dev/null; [ $? -ne 0 ]'
check "a still holds after b gave up" '"$S" status | grep -q "held by a"'
touch -t 200001010000 "$SLOT_LOCK_DIR"
check "b takes over a stale slot" 'SLOT_STALE_MIN=30 "$S" acquire b >/dev/null 2>&1 && "$S" status | grep -q "held by b"'
check "b releases" '"$S" release b >/dev/null && [ "$("$S" status)" = free ]'
rm -rf "$T"; exit $fail
