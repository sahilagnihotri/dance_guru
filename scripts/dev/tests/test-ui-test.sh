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
# Who holds the lock: a symlink naming "<pid>.<nonce>" (current format) or a directory with a pid file
# (the pre round 3 format, for falsifying against the old script). Logs "notholder" when it is not our parent.
holds() { local h; h="$(readlink "$DG_UI_LOCK_DIR" 2>/dev/null || cat "$DG_UI_LOCK_DIR/pid" 2>/dev/null)"; [ "${h%%.*}" = "$PPID" ] || echo "notholder $1 $PPID" >> "$LOG"; }
holds start
echo "start $*" >> "$LOG"
# Logs its pid, and a TERM it receives, so a test can tell that the script stopped it (DG-136).
echo "xpid $$" >> "$LOG"
trap 'echo "killed $$" >> "$LOG"; kill $! 2>/dev/null; exit 143' TERM
sleep "${FAKE_SLEEP:-1}" &
wait $!
holds end
echo "end" >> "$LOG"
exit "${FAKE_RC:-0}"
F
chmod +x "$T/fakes/"*
export PATH="$T/fakes:/usr/bin:/bin"

# Writes a lock held by pid $1 in the format the script under test uses. LOCK_FORMAT=dir gives the old
# directory format, used only when falsifying against a copy of the pre round 3 script.
make_lock() {
  rm -rf "$DG_UI_LOCK_DIR"
  if [ "${LOCK_FORMAT:-link}" = dir ]; then mkdir "$DG_UI_LOCK_DIR"; echo "$1" > "$DG_UI_LOCK_DIR/pid"
  else ln -s "$1.test" "$DG_UI_LOCK_DIR"; fi
}
lock_pid() { local h; h="$(readlink "$DG_UI_LOCK_DIR" 2>/dev/null || cat "$DG_UI_LOCK_DIR/pid" 2>/dev/null)"; echo "${h%%.*}"; }
lock_present() { [ -e "$DG_UI_LOCK_DIR" ] || [ -L "$DG_UI_LOCK_DIR" ]; }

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
! lock_present && check "lock released after runs" ok || check "lock released after runs" "lock still present"

# 2. stale lock from a dead pid is taken over
sleep 0.1 & dead=$!; wait $dead
make_lock "$dead"
: > "$LOG"
out="$(FAKE_SLEEP=0 limited 2>&1)"; rc=$?
{ [ $rc = 0 ] && grep -q '^end' "$LOG" && echo "$out" | grep -q 'stale lock'; } && check "stale lock taken over" ok || check "stale lock taken over" "rc=$rc out=$out"

# 3. live lock is waited on, with a message
sleep 2 & holder=$!; make_lock "$holder"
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
! lock_present && check "lock released after failing run" ok || check "lock released after failing run" "lock still present"

# 6. default runs all UI tests, arguments pass through
: > "$LOG"; FAKE_SLEEP=0 limited >/dev/null 2>&1
grep -q 'only-testing:DanceGuruUITests' "$LOG" && check "default runs all UI tests" ok || check "default runs all UI tests" "$(cat "$LOG")"
: > "$LOG"; FAKE_SLEEP=0 limited -only-testing:DanceGuruUITests/X >/dev/null 2>&1
grep -q 'only-testing:DanceGuruUITests/X' "$LOG" && ! grep -q 'only-testing:DanceGuruUITests ' "$LOG" && check "arguments passed through" ok || check "arguments passed through" "$(cat "$LOG")"

# 7. default lock and derived data live in the repo, derived data is one fixed path
R="$T/repo"; mkdir -p "$R/scripts/dev"; cp "$SCRIPT" "$R/scripts/dev/ui-test.sh"
( unset DG_UI_LOCK_DIR DG_UI_DERIVED
  : > "$LOG"; FAKE_SLEEP=2 $BASH_BIN "$R/scripts/dev/ui-test.sh" >/dev/null 2>&1 & rp=$!
  sleep 1; { [ -e "$R/DerivedData/.ui-test.lock" ] || [ -L "$R/DerivedData/.ui-test.lock" ]; } && echo present > "$T/lockseen"
  wait $rp )
[ -f "$T/lockseen" ] && check "default lock is DerivedData/.ui-test.lock in the repo" ok || check "default lock is DerivedData/.ui-test.lock in the repo" "not seen"
! [ -e "$R/DerivedData/.ui-test.lock" ] && ! [ -L "$R/DerivedData/.ui-test.lock" ] && check "default lock released" ok || check "default lock released" "still present"
grep -q -- "-derivedDataPath $R/DerivedData/ui-test " "$LOG" && check "derived data is the fixed DerivedData/ui-test" ok || check "derived data is the fixed DerivedData/ui-test" "$(cat "$LOG")"
: > "$LOG"; FAKE_SLEEP=0 limited >/dev/null 2>&1
grep -q -- "-derivedDataPath $T/derived " "$LOG" && check "DG_UI_DERIVED override honoured" ok || check "DG_UI_DERIVED override honoured" "$(cat "$LOG")"

# 8. unwritable lock location: clear error, no retry loop
rm -rf "$R/DerivedData"; mkdir "$R/DerivedData"; chmod 555 "$R/DerivedData"
$BASH_BIN -c 'unset DG_UI_LOCK_DIR; exec '"$BASH_BIN"' "$1"' _ "$R/scripts/dev/ui-test.sh" >"$T/unw.out" 2>&1 & up=$!
( sleep 8; kill -9 $up 2>/dev/null ) >/dev/null 2>&1 & udog=$!
wait $up; urc=$?; kill $udog 2>/dev/null; wait $udog 2>/dev/null
chmod 755 "$R/DerivedData"
{ grep -q 'cannot create the lock ' "$T/unw.out" && [ $urc = 1 ] && ! grep -q 'stale' "$T/unw.out"; } && check "unwritable lock dir exits with a clear error" ok || check "unwritable lock dir exits with a clear error" "rc=$urc $(cat "$T/unw.out")"

# 9. two waiters on one stale lock: exactly one takes over, runs do not overlap
sleep 0.1 & dead=$!; wait $dead
make_lock "$dead"
: > "$LOG"
( export DG_UI_TAKEOVER_PAUSE=0.5 DG_UI_CLAIM_PAUSE=0.5 FAKE_SLEEP=1
  $BASH_BIN "$SCRIPT" >"$T/w1.out" 2>&1 & w1=$!
  $BASH_BIN "$SCRIPT" >"$T/w2.out" 2>&1 & w2=$!
  wait $w1 $w2 )
seq="$(grep -E '^(start|end)' "$LOG" | sed -E 's/^(start|end).*/\1/' | tr '\n' ' ')"
n="$(cat "$T/w1.out" "$T/w2.out" | grep -c 'taking over stale lock')"
{ [ "$seq" = "start end start end " ] && [ "$n" = 1 ]; } && check "stale takeover is atomic" ok || check "stale takeover is atomic" "seq=$seq takeovers=$n"

# 10. EPERM from kill -0 means alive: wait, never take over. ESRCH still means dead (test 2).
cat > "$T/fakes/kill-eperm" <<'F'
#!/bin/bash
echo "kill: ($2) - Operation not permitted" >&2; exit 1
F
chmod +x "$T/fakes/kill-eperm"
make_lock 999999
: > "$LOG"
DG_UI_KILL_BIN="$T/fakes/kill-eperm" $BASH_BIN "$SCRIPT" >"$T/eperm.out" 2>&1 & ep=$!
sleep 1.5; kill $ep 2>/dev/null; wait $ep 2>/dev/null
{ grep -q 'waiting for another UI test run (pid 999999)' "$T/eperm.out" && ! grep -q 'stale' "$T/eperm.out" && [ "$(lock_pid)" = 999999 ] && ! grep -q '^start' "$LOG"; } && check "EPERM counts as alive" ok || check "EPERM counts as alive" "$(cat "$T/eperm.out")"
rm -rf "$DG_UI_LOCK_DIR"

# 11. three waiters, lost takeover race (round 2 review finding 2). Timeline, in seconds:
#   0    W1 and W2 both judge the stale lock dead. W1 (no pause) takes it over and runs for 3 s.
#   1    W2 (takeover pause 1) acts on its stale judgment against W1's live lock, then pauses 1 s more
#        (DG_UI_CLAIM_PAUSE) in the middle of its takeover.
#   1.5  W3 arrives.
#   2    W2 finishes its takeover step.
# The old put-back design moved W1's live lock away at 1, let W3 create a fresh lock at 1.5, then nested
# W1's lock inside W3's at 2: W1 and W3 both ran, and W1's exit trap deleted W3's live lock.
# Invariants: runs never overlap, each run holds the lock from its start to its end, all three run,
# no lock or takeover marker is left behind.
sleep 0.1 & dead=$!; wait $dead
make_lock "$dead"
: > "$LOG"
( export FAKE_SLEEP=3
  DG_UI_TAKEOVER_PAUSE=0 $BASH_BIN "$SCRIPT" >"$T/r1.out" 2>&1 & r1=$!
  DG_UI_TAKEOVER_PAUSE=1 DG_UI_CLAIM_PAUSE=1 $BASH_BIN "$SCRIPT" >"$T/r2.out" 2>&1 & r2=$!
  sleep 1.5
  $BASH_BIN "$SCRIPT" >"$T/r3.out" 2>&1 & r3=$!
  ( sleep 40; kill -9 $r1 $r2 $r3 2>/dev/null ) >/dev/null 2>&1 & dog=$!
  wait $r1 $r2 $r3; kill $dog 2>/dev/null; wait $dog 2>/dev/null )
seq="$(grep -E '^(start|end)' "$LOG" | sed -E 's/^(start|end).*/\1/' | tr '\n' ' ')"
[ "$seq" = "start end start end start end " ] && check "three waiters: at most one holder at a time" ok || check "three waiters: at most one holder at a time" "seq=$seq"
! grep -q '^notholder' "$LOG" && check "three waiters: no live lock taken or deleted" ok || check "three waiters: no live lock taken or deleted" "$(grep notholder "$LOG")"
left="$(ls -A "$T" | grep -E '^lock($|[.])' | tr '\n' ' ')"
[ -z "$left" ] && check "three waiters: no lock or marker left behind" ok || check "three waiters: no lock or marker left behind" "left: $left"
rm -rf "$DG_UI_LOCK_DIR" "$DG_UI_LOCK_DIR".*

# 12. a lock path that is a real directory (the old lock format) is refused, untouched, with a clear message
if [ "${LOCK_FORMAT:-link}" != dir ]; then
  mkdir "$DG_UI_LOCK_DIR"; echo 4242 > "$DG_UI_LOCK_DIR/pid"
  : > "$LOG"; out="$(FAKE_SLEEP=0 limited 2>&1)"; rc=$?
  { [ $rc = 1 ] && echo "$out" | grep -q 'is a directory' && [ "$(cat "$DG_UI_LOCK_DIR/pid")" = 4242 ] && [ "$(ls -A "$DG_UI_LOCK_DIR")" = pid ] && ! grep -q '^start' "$LOG"; } && check "old format lock directory refused untouched" ok || check "old format lock directory refused untouched" "rc=$rc out=$out"
  rm -rf "$DG_UI_LOCK_DIR"
fi

# 13. a plain file at the lock path is refused with a message, left alone, and does not spin
printf keep > "$DG_UI_LOCK_DIR"
: > "$LOG"; out="$(FAKE_SLEEP=0 limited 2>&1)"; rc=$?
{ [ $rc = 1 ] && echo "$out" | grep -q 'is not a ui-test lock' && [ "$(cat "$DG_UI_LOCK_DIR")" = keep ] && ! grep -q '^start' "$LOG"; } && check "plain file at the lock path refused untouched" ok || check "plain file at the lock path refused untouched" "rc=$rc out=$out"
rm -f "$DG_UI_LOCK_DIR"


# 14. unrecognised kill -0 text counts as alive (only "No such process" is dead). Also records what the real
# kill builtin says for a pid we do not own (pid 1) in this environment, so test 10's fake text is checked
# against reality: whatever it says, it must not contain "No such process".
kill_out="$(LC_ALL=C kill -0 1 2>&1)"; kill_rc=$?
if [ $kill_rc = 0 ]; then echo "NOTE kill -0 1 succeeded here (not sandboxed), EPERM text not observable"
else echo "NOTE real kill -0 1 says: $kill_out"; fi
case "$kill_out" in *"No such process"*) check "real EPERM text is not ESRCH text" "got: $kill_out" ;; *) check "real EPERM text is not ESRCH text" ok ;; esac
cat > "$T/fakes/kill-weird" <<'F'
#!/bin/bash
echo "something entirely unexpected" >&2; exit 1
F
chmod +x "$T/fakes/kill-weird"
make_lock 999999
: > "$LOG"
DG_UI_KILL_BIN="$T/fakes/kill-weird" $BASH_BIN "$SCRIPT" >"$T/weird.out" 2>&1 & wp=$!
sleep 1.5; kill $wp 2>/dev/null; wait $wp 2>/dev/null
{ grep -q 'waiting for another UI test run (pid 999999)' "$T/weird.out" && ! grep -q 'stale' "$T/weird.out" && [ "$(lock_pid)" = 999999 ] && ! grep -q '^start' "$LOG"; } && check "unrecognised kill -0 text counts as alive" ok || check "unrecognised kill -0 text counts as alive" "$(cat "$T/weird.out")"
rm -rf "$DG_UI_LOCK_DIR"

# 15. TERM and INT drop the lock and the simulator. Signals go only to the script run this test started.
# The script runs under set -m so INT is not ignored (a background job of a non interactive shell ignores INT
# from the start and a trap cannot undo that). The signal lands while the fake xcodebuild sleeps 2 s.
for sig in TERM INT; do
  want=143; [ $sig = INT ] && want=130
  rm -rf "$DG_UI_LOCK_DIR"; : > "$LOG"; rm -f "$T/sig.rc"
  ( set -m; FAKE_SLEEP=2 $BASH_BIN "$SCRIPT" >"$T/sig.out" 2>&1 & sp=$!
    for _ in $(seq 1 50); do grep -q '^start' "$LOG" && break; sleep 0.1; done
    kill -$sig $sp; wait $sp; echo $? > "$T/sig.rc" )
  { [ "$(cat "$T/sig.rc")" = $want ] && ! lock_present && grep -q '^delete FAKE-UDID' "$LOG"; } && check "$sig drops the lock and deletes the simulator" ok || check "$sig drops the lock and deletes the simulator" "rc=$(cat "$T/sig.rc") log=$(cat "$LOG")"
done
# TERM while holding a takeover claim (paused inside take_over) removes the claim as well
sleep 0.1 & dead=$!; wait $dead
make_lock "$dead"; : > "$LOG"; rm -f "$T/claimseen"
( DG_UI_CLAIM_PAUSE=2 $BASH_BIN "$SCRIPT" >"$T/sigc.out" 2>&1 & sp=$!
  for _ in $(seq 1 50); do ls "$DG_UI_LOCK_DIR".reap.* >/dev/null 2>&1 && break; sleep 0.1; done
  ls "$DG_UI_LOCK_DIR".reap.* >/dev/null 2>&1 && echo y > "$T/claimseen"
  kill -TERM $sp; wait $sp 2>/dev/null )
left="$(ls -A "$T" | grep -E '^lock[.]reap' | tr '\n' ' ')"
{ [ -f "$T/claimseen" ] && [ -z "$left" ]; } && check "TERM during takeover removes the claim" ok || check "TERM during takeover removes the claim" "claimseen=$([ -f "$T/claimseen" ] && echo y || echo n) left=$left"
rm -rf "$DG_UI_LOCK_DIR" "$DG_UI_LOCK_DIR".*

# 16. SIGKILL between winning a takeover claim and dropping it leaves a stale claim, and the next run still
# takes over (it must not wait for ever). Only the script this test started is killed.
sleep 0.1 & dead=$!; wait $dead
make_lock "$dead"; : > "$LOG"
DG_UI_CLAIM_PAUSE=30 $BASH_BIN "$SCRIPT" >"$T/k1.out" 2>&1 & k1=$!
for _ in $(seq 1 50); do ls "$DG_UI_LOCK_DIR".reap.* >/dev/null 2>&1 && break; sleep 0.1; done
pkill -9 -P $k1 2>/dev/null
kill -9 $k1 2>/dev/null; wait $k1 2>/dev/null
claims="$(ls "$DG_UI_LOCK_DIR".reap.* 2>/dev/null | wc -l | tr -d ' ')"
out="$(FAKE_SLEEP=0 limited 2>&1)"; rc=$?
{ [ "$claims" = 1 ] && [ $rc = 0 ] && grep -q '^end' "$LOG" && ! lock_present && [ -z "$(ls "$DG_UI_LOCK_DIR".reap.* 2>/dev/null)" ]; } && check "stale claim from a SIGKILLed takeover is reaped" ok || check "stale claim from a SIGKILLed takeover is reaped" "claims=$claims rc=$rc out=$out"
rm -rf "$DG_UI_LOCK_DIR" "$DG_UI_LOCK_DIR".*

# 17. A TERM or INT sent to the script alone, not its process group, while xcodebuild runs: the script
# stops at once instead of waiting for the run, stops xcodebuild, deletes the simulator and drops the lock
# (DG-136). TERM is sent to a plain background job, INT to one under set -m (a plain background job of a
# non interactive shell ignores INT, a limit no script can lift). Only the fake xcodebuild is ever reached.
for sig in TERM INT; do
  want=143; [ $sig = INT ] && want=130
  rm -rf "$DG_UI_LOCK_DIR"; : > "$LOG"; rm -f "$T/stop.rc" "$T/stop.secs"
  ( [ $sig = INT ] && set -m
    FAKE_SLEEP=30 $BASH_BIN "$SCRIPT" >"$T/stop.out" 2>&1 & sp=$!
    ( sleep 40; kill -9 $sp 2>/dev/null ) >/dev/null 2>&1 & dog=$!
    for _ in $(seq 1 50); do grep -q '^xpid' "$LOG" && break; sleep 0.1; done
    s0=$(date +%s); kill -$sig $sp; wait $sp; echo $? > "$T/stop.rc"; echo $(( $(date +%s) - s0 )) > "$T/stop.secs"
    kill $dog 2>/dev/null; wait $dog 2>/dev/null )
  xpid="$(sed -n 's/^xpid //p' "$LOG")"
  { [ "$(cat "$T/stop.rc")" = $want ] && [ "$(cat "$T/stop.secs")" -le 5 ] && grep -q "^killed $xpid" "$LOG" \
      && ! kill -0 "$xpid" 2>/dev/null && grep -q '^delete FAKE-UDID' "$LOG" && ! lock_present; } \
    && check "$sig to the script alone stops xcodebuild at once" ok \
    || check "$sig to the script alone stops xcodebuild at once" "rc=$(cat "$T/stop.rc") secs=$(cat "$T/stop.secs") log=$(cat "$LOG")"
  [ -n "$xpid" ] && kill -9 "$xpid" 2>/dev/null
done
rm -rf "$DG_UI_LOCK_DIR"

# 18. Claims on claims left by runs SIGKILLed while reaping (DG-136): the lock names dead D1, the takeover
# claim for D1 names dead D2, and the claim on that claim names dead D3. The next run reaps them level by
# level and takes over, rather than printing paths to remove by hand and waiting for ever.
dead_pid() { sleep 0.1 & local d=$!; wait $d; echo $d; }
d1=$(dead_pid); d2=$(dead_pid); d3=$(dead_pid)
make_lock "$d1"; : > "$LOG"
ln -s "$d2.test" "$DG_UI_LOCK_DIR.reap.$d1.test"
ln -s "$d3.test" "$DG_UI_LOCK_DIR.reap.$d1.test.reap.$d2.test"
out="$(FAKE_SLEEP=0 limited 2>&1)"; rc=$?
left="$(ls -A "$T" | grep -E '^lock($|[.])' | tr '\n' ' ')"
{ [ $rc = 0 ] && grep -q '^end' "$LOG" && [ -z "$left" ] && ! echo "$out" | grep -q 'remove "'; } \
  && check "claims on claims from SIGKILLed reaps are reaped" ok \
  || check "claims on claims from SIGKILLed reaps are reaped" "rc=$rc left=$left out=$out"
rm -rf "$DG_UI_LOCK_DIR" "$DG_UI_LOCK_DIR".*

[ $fails = 0 ] && echo "all passed" || echo "$fails failed"
exit $fails
