#!/usr/bin/env bash
# Tests scripts/dev/ui-test.sh with fake xcrun and xcodebuild on PATH, a temporary HOME and a temporary
# lock directory. Nothing real is touched: the fakes directory comes first on PATH so the real xcrun and xcodebuild are never reached, and the fakes record
# every call. Usage: scripts/dev/tests/test-ui-test.sh   (SCRIPT=<path> tests a different copy, for falsifying)
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
SCRIPT="${SCRIPT:-$HERE/../ui-test.sh}"
T="$(mktemp -d "${TMPDIR:-/tmp}/uitest.XXXXXX")"
[ -n "$T" ] && [ -d "$T" ] || { echo "no temp dir, refusing to run" >&2; exit 2; }
trap 'rm -rf "$T"' EXIT
export HOME="$T/home"; mkdir -p "$HOME" "$T/fakes"
export LOG="$T/events.log"; : > "$LOG"
export DG_UI_LOCK_DIR="$T/lock" DG_UI_POLL=0.2 DG_UI_DERIVED="$T/derived"

cat > "$T/fakes/xcrun" <<'F'
#!/bin/bash
[ "$1" = simctl ] || { echo "FAKE xcrun: unexpected call $*" >&2; exit 99; }
case "$2" in
  create) echo "create $$" >> "$LOG"; echo "FAKE-UDID-$PPID" ;;
  boot|shutdown) ;;
  delete) echo "delete $3" >> "$LOG" ;;
  *) echo "FAKE xcrun: unexpected simctl $2" >&2; exit 99 ;;
esac
F
cat > "$T/fakes/xcodebuild" <<'F'
#!/bin/bash
case " $* " in *" test "*) ;; *) echo "FAKE xcodebuild: unexpected call $*" >&2; exit 99 ;; esac
echo "start $*" >> "$LOG"
sleep "${FAKE_SLEEP:-1}"
echo "end" >> "$LOG"
exit "${FAKE_RC:-0}"
F
chmod +x "$T/fakes/"*
export PATH="$T/fakes:/usr/bin:/bin"

fails=0
check() { if [ "$2" = ok ]; then echo "PASS $1"; else echo "FAIL $1: $2"; fails=$((fails+1)); fi; }
BASH_BIN=/bin/bash
# Runs the script under test with a 20 s watchdog so a broken lock cannot hang this test forever.
limited() {
  $BASH_BIN "$SCRIPT" "$@" & local pid=$!
  ( sleep 20; kill -9 $pid 2>/dev/null ) >/dev/null 2>&1 & local dog=$!
  wait $pid; local rc=$?
  kill $dog 2>/dev/null; wait $dog 2>/dev/null
  return $rc
}

# 1. two concurrent runs never overlap
: > "$LOG"
$BASH_BIN "$SCRIPT" -only-testing:A >/dev/null 2>&1 & p1=$!
$BASH_BIN "$SCRIPT" -only-testing:B >/dev/null 2>&1 & p2=$!
wait $p1 $p2
seq="$(grep -E '^(start|end)' "$LOG" | sed -E 's/^(start|end).*/\1/' | tr '\n' ' ')"
[ "$seq" = "start end start end " ] && check "concurrent runs do not overlap" ok || check "concurrent runs do not overlap" "sequence was: $seq"
[ ! -e "$DG_UI_LOCK_DIR" ] && check "lock released after runs" ok || check "lock released after runs" "lock still present"

# 2. stale lock from a dead pid is taken over
sleep 0.1 & dead=$!; wait $dead
rm -rf "$DG_UI_LOCK_DIR"; mkdir "$DG_UI_LOCK_DIR"; echo "$dead" > "$DG_UI_LOCK_DIR/pid"
: > "$LOG"
out="$(FAKE_SLEEP=0 limited 2>&1)"; rc=$?
{ [ $rc = 0 ] && grep -q '^end' "$LOG" && echo "$out" | grep -q 'stale lock'; } && check "stale lock taken over" ok || check "stale lock taken over" "rc=$rc out=$out"

# 3. live lock is waited on, with a message
rm -rf "$DG_UI_LOCK_DIR"; mkdir "$DG_UI_LOCK_DIR"; sleep 2 & holder=$!; echo "$holder" > "$DG_UI_LOCK_DIR/pid"
( sleep 1; kill $holder 2>/dev/null; ) & 
: > "$LOG"
out="$(FAKE_SLEEP=0 limited 2>&1)"; rc=$?
{ [ $rc = 0 ] && echo "$out" | grep -q "waiting for another UI test run (pid $holder)"; } && check "live lock waited on with message" ok || check "live lock waited on with message" "rc=$rc out=$out"
wait 2>/dev/null

rm -rf "$DG_UI_LOCK_DIR"
# 4. simulator deleted even when the test command fails; 5. exit code passed through
: > "$LOG"
FAKE_RC=7 FAKE_SLEEP=0 limited >/dev/null 2>&1; rc=$?
[ $rc = 7 ] && check "exit code passed through" ok || check "exit code passed through" "got $rc, wanted 7"
grep -q '^delete FAKE-UDID' "$LOG" && check "simulator deleted after failing run" ok || check "simulator deleted after failing run" "no delete in log"
[ ! -e "$DG_UI_LOCK_DIR" ] && check "lock released after failing run" ok || check "lock released after failing run" "lock still present"

# 6. default runs all UI tests, arguments pass through
: > "$LOG"; FAKE_SLEEP=0 limited >/dev/null 2>&1
grep -q 'only-testing:DanceGuruUITests' "$LOG" && check "default runs all UI tests" ok || check "default runs all UI tests" "$(cat "$LOG")"
: > "$LOG"; FAKE_SLEEP=0 limited -only-testing:DanceGuruUITests/X >/dev/null 2>&1
grep -q 'only-testing:DanceGuruUITests/X' "$LOG" && ! grep -q 'only-testing:DanceGuruUITests ' "$LOG" && check "arguments passed through" ok || check "arguments passed through" "$(cat "$LOG")"

[ $fails = 0 ] && echo "all passed" || echo "$fails failed"
exit $fails
