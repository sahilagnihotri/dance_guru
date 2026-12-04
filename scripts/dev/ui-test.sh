#!/usr/bin/env bash
# Runs the app's UI tests (DanceGuruUITests) one run at a time per machine, on a simulator of its own.
# Two xcodebuild test sessions sharing one simulator and one DerivedData flake badly (runner killed before
# connecting, taps timing out, DG-45), so every run takes a lock, clones a fresh simulator and removes it again.
#
# Usage: scripts/dev/ui-test.sh [-only-testing:DanceGuruUITests/<Suite>[/<test>] ...]
#   No arguments runs every UI test. The exit code is xcodebuild's.
# Environment (all optional):
#   DG_UI_LOCK_DIR     lock path, default DerivedData/.ui-test.lock inside the repo (git ignored, writable
#                      from the Claude Code sandbox and from a normal shell, unlike /tmp)
#   DG_UI_DEVICE_TYPE  default com.apple.CoreSimulator.SimDeviceType.iPhone-17
#   DG_UI_RUNTIME      default com.apple.CoreSimulator.SimRuntime.iOS-27-0
#   DG_UI_DERIVED      derived data path, default DerivedData/ui-test inside the repo (one fixed path, the lock
#                      serialises runs, so builds are incremental and nothing piles up)
#   DG_UI_KILL_BIN     test seam only: command used instead of the kill builtin for the liveness probe
#   DG_UI_TAKEOVER_PAUSE  test seam only: seconds to pause between the dead check and the takeover claim
#   DG_UI_CLAIM_PAUSE  test seam only: seconds to pause between winning the takeover claim and the removal
#   DG_UI_POLL         seconds between lock checks, default 5
#   DG_UI_STOP_GRACE   seconds cleanup waits for xcodebuild to stop after TERM before KILL, default 10
#
# Inside the Claude Code sandbox this script must be listed in sandbox.excludedCommands (REQUIREMENT for Sahil:
# add scripts/dev/ui-test.sh there) and run bare, with no pipe, redirect or env prefix, or simctl and
# xcodebuild cannot reach the simulator service.
#
# Idempotent: a lock left by a dead process is taken over, and the simulator is deleted by a trap on exit,
# on failure and on Ctrl-C.
#
# Lock design, and why it is correct:
# - The lock is a symlink at $LOCK whose target is this run's token "<pid>.<time>.<random>". symlink(2)
#   creates it with its content in one atomic step and fails if anything is already there, so a lock never
#   exists without its owner written in it, and a token is never reused.
# - A run removes $LOCK on exit only if it still names its own token. Nobody else removes a lock whose
#   owner is alive (next point), so between that check and the removal the lock cannot change.
# - Taking over a stale lock with token T: first claim the path $LOCK.reap.T, again a symlink, so exactly
#   one waiter wins the claim for T. The winner then removes $LOCK only if it still names T. While the
#   claim is held $LOCK cannot stop naming T: T's owner is dead so it will not release, any other takeover
#   of T needs the same claim, and nobody can create a lock where one exists. Then the claim is removed.
#   A waiter acting on an old judgment that wins the claim after T has gone finds $LOCK naming another
#   token and leaves it alone. Tokens never repeat, so that comparison is exact.
# - Nothing is ever renamed or put back. The round 2 design renamed $LOCK away and put it back when it
#   turned out to be a live lock; a third run could create a new lock in between, the put back then nested
#   the live lock inside it (BSD mv into a directory), two runs held the lock at once, and the first run's
#   exit trap deleted the second's lock. Test 11 in tests/test-ui-test.sh forces that order.
# - A run killed with SIGKILL between winning a claim and removing it leaves the claim behind. Waiters see
#   that the claim's owner pid is dead and remove it (reap_stale_claim, guarded by a claim on that claim in
#   the same way) and then take over the lock. A SIGKILL inside that step leaves the claim on the claim, and
#   the next waiter reaps that one the same way, one level deeper, up to 8 levels (DG-136); only past that
#   do waiters print the paths to remove by hand. INT and TERM remove claims via the exit trap.
#
# Signals (DG-136, measured with /bin/bash 3.2.57 on macOS):
# - xcodebuild runs as a background child that the script waits for. Bash runs a trap only after its
#   foreground child ends, so with xcodebuild in the foreground an INT sent to the script alone waited for
#   the whole test run. The wait builtin returns at once on a trapped signal. The exit trap stops
#   xcodebuild (TERM, then KILL after DG_UI_STOP_GRACE seconds) before deleting its simulator.
# - TERM has no trap of its own: with none, bash dies at once on TERM and still runs the EXIT trap, exit
#   code 143. The old 'exit 143' TERM trap only made TERM wait for the foreground child.
# - Limit that a script cannot lift: started as a background job of a non interactive shell (cmd & in a
#   script, without set -m), bash ignores INT from the start and a trap cannot undo that, so INT does
#   nothing there. Send TERM instead, which works in every case.
# - A real directory at $LOCK (the lock format before round 3) is refused with a message, never touched.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
LOCK="${DG_UI_LOCK_DIR:-$ROOT/DerivedData/.ui-test.lock}"
DEVICE_TYPE="${DG_UI_DEVICE_TYPE:-com.apple.CoreSimulator.SimDeviceType.iPhone-17}"
RUNTIME="${DG_UI_RUNTIME:-com.apple.CoreSimulator.SimRuntime.iOS-27-0}"
DERIVED="${DG_UI_DERIVED:-$ROOT/DerivedData/ui-test}"
POLL="${DG_UI_POLL:-5}"

TOKEN="$$.$(date +%s).$RANDOM"
HAVE_LOCK=0
CLAIM=""
CLAIM2=""
HINTED=0
UDID=""
XPID=""

# Stops the running xcodebuild, if any: TERM, then KILL if it is still there after DG_UI_STOP_GRACE seconds.
stop_xcodebuild() {
  local tries
  [ -n "$XPID" ] || return 0
  if kill -TERM "$XPID" 2>/dev/null; then
    tries=$(( ${DG_UI_STOP_GRACE:-10} * 10 ))
    while [ "$tries" -gt 0 ] && kill -0 "$XPID" 2>/dev/null; do sleep 0.1; tries=$((tries - 1)); done
    kill -KILL "$XPID" 2>/dev/null || true
    echo "ui-test: stopped xcodebuild (pid $XPID)" >&2
  fi
  wait "$XPID" 2>/dev/null
  XPID=""
}

cleanup() {
  stop_xcodebuild
  if [ -n "$UDID" ]; then
    xcrun simctl shutdown "$UDID" >/dev/null 2>&1 || true
    xcrun simctl delete "$UDID" >/dev/null 2>&1 || true
    UDID=""
  fi
  if [ -n "$CLAIM" ] && [ "$(readlink "$CLAIM" 2>/dev/null)" = "$TOKEN" ]; then
    rm -f "$CLAIM"
  fi
  CLAIM=""
  if [ -n "$CLAIM2" ] && [ "$(readlink "$CLAIM2" 2>/dev/null)" = "$TOKEN" ]; then
    rm -f "$CLAIM2"
  fi
  CLAIM2=""
  if [ "$HAVE_LOCK" = 1 ] && [ "$(readlink "$LOCK" 2>/dev/null)" = "$TOKEN" ]; then
    rm -f "$LOCK"
  fi
  HAVE_LOCK=0
}
trap cleanup EXIT
trap 'exit 130' INT

# A sleep the INT trap can cut short (a foreground sleep would hold the trap back until it ends).
pause() {
  sleep "$1" &
  wait $!
}

# Is the pid alive? Returns 0 alive, 1 dead. Only ESRCH ("No such process") counts as dead. EPERM (the process
# exists but is not visible or owned, as in the sandbox) and anything unrecognised count as alive.
pid_alive() {
  local out
  if [ -n "${DG_UI_KILL_BIN:-}" ]; then
    out="$("$DG_UI_KILL_BIN" -0 "$1" 2>&1)" && return 0
  else
    out="$(LC_ALL=C kill -0 "$1" 2>&1)" && return 0
  fi
  case "$out" in
    *"No such process"*) return 1 ;;
    *) return 0 ;;
  esac
}

refuse_directory() {
  echo "ui-test: $LOCK is a directory, a lock from an older ui-test.sh." >&2
  echo "ui-test: if no UI test run is going, remove it (rm -r \"$LOCK\") and run again." >&2
  exit 1
}

# Something other than a lock link or an old lock directory sits at the lock path (a plain file, a fifo).
# Without this, ln fails with "File exists", readlink is empty and the loop retries at full speed for ever.
refuse_not_a_lock() {
  echo "ui-test: $LOCK exists but is not a ui-test lock." >&2
  echo "ui-test: look at it, remove it if nothing needs it, and run again." >&2
  exit 1
}

# Removes the lock if it still names $1, a dead owner's token, and this run wins the takeover claim for
# that token. Returns 0 when it held the claim (whether or not the lock still named $1), 1 when it lost.
take_over() {
  local stale="$1" claim="$LOCK.reap.$1" claimant
  if ln -sn "$TOKEN" "$claim" 2>/dev/null; then
    CLAIM="$claim"
    sleep "${DG_UI_CLAIM_PAUSE:-0}"
    if [ "$(readlink "$LOCK" 2>/dev/null)" = "$stale" ]; then
      echo "ui-test: taking over stale lock (holder pid ${stale%%.*} is gone)"
      rm -f "$LOCK"
    fi
    rm -f "$claim"
    CLAIM=""
    return 0
  fi
  claimant="$(readlink "$claim" 2>/dev/null || true)"
  if [ -n "$claimant" ] && ! pid_alive "${claimant%%.*}"; then
    reap_stale_claim "$claim" "$claimant"
  fi
  return 1
}

# The claim $1 names a dead claimant $2 (SIGKILL between winning the claim and dropping it). Remove it so the
# next pass can take over the stale lock. Removing a claim needs its own claim ($1.reap.$2, again a symlink,
# so one waiter wins) and the claim is removed only if it still names $2, so a live claim is never removed.
# A SIGKILL inside this few line window leaves the claim on the claim; the next waiter finds its claimant
# dead too and reaps it by the same steps one level down ($3 is the depth). Past 8 levels the hint names the
# paths to remove by hand.
reap_stale_claim() {
  local claim="$1" dead="$2" depth="${3:-1}" claim2="$1.reap.$2" c2
  if ln -sn "$TOKEN" "$claim2" 2>/dev/null; then
    CLAIM2="$claim2"
    if [ "$(readlink "$claim" 2>/dev/null)" = "$dead" ]; then
      echo "ui-test: removing a takeover claim left by a dead run (pid ${dead%%.*})"
      rm -f "$claim"
    fi
    rm -f "$claim2"
    CLAIM2=""
    return 0
  fi
  c2="$(readlink "$claim2" 2>/dev/null || true)"
  if [ -n "$c2" ] && [ "$depth" -lt 8 ] && ! pid_alive "${c2%%.*}"; then
    reap_stale_claim "$claim2" "$c2" $((depth + 1))
    return 1
  fi
  if [ "$HINTED" = 0 ] && [ -n "$c2" ] && ! pid_alive "${c2%%.*}"; then
    echo "ui-test: a takeover was interrupted twice. If no UI test run is going, remove" >&2
    echo "ui-test: \"$LOCK\", \"$claim\" and \"$claim2\", then run again." >&2
    HINTED=1
  fi
  return 1
}

acquire_lock() {
  local announced=0 holder err
  mkdir -p "$(dirname "$LOCK")" 2>/dev/null || true
  while :; do
    if [ -d "$LOCK" ] && [ ! -L "$LOCK" ]; then refuse_directory; fi
    if [ -e "$LOCK" ] && [ ! -L "$LOCK" ] && [ ! -d "$LOCK" ]; then refuse_not_a_lock; fi
    if err="$(LC_ALL=C ln -sn "$TOKEN" "$LOCK" 2>&1)"; then
      if [ "$(readlink "$LOCK" 2>/dev/null)" = "$TOKEN" ]; then
        HAVE_LOCK=1
        return 0
      fi
      # A directory appeared at $LOCK between the check and ln, so ln put the link inside it. Remove only
      # that link, ours by its unique name, and refuse.
      rm -f "$LOCK/$TOKEN"
      refuse_directory
    fi
    case "$err" in
      *"File exists"*) ;;
      *)
        echo "ui-test: cannot create the lock $LOCK: $err" >&2
        echo "ui-test: set DG_UI_LOCK_DIR to a writable path" >&2
        exit 1 ;;
    esac
    holder="$(readlink "$LOCK" 2>/dev/null || true)"
    # Empty: released between our ln and readlink (retry at once), or a directory (the loop top refuses it).
    [ -n "$holder" ] || continue
    if ! pid_alive "${holder%%.*}"; then
      sleep "${DG_UI_TAKEOVER_PAUSE:-0}"
      take_over "$holder" && continue
      pause "$POLL"
      continue
    fi
    if [ "$announced" = 0 ]; then
      echo "ui-test: waiting for another UI test run (pid ${holder%%.*}) to finish, lock $LOCK"
      announced=1
    fi
    pause "$POLL"
  done
}

acquire_lock

NAME="dg-ui-$$"
UDID="$(xcrun simctl create "$NAME" "$DEVICE_TYPE" "$RUNTIME")" || { echo "ui-test: could not create a simulator" >&2; UDID=""; exit 1; }
echo "ui-test: simulator $NAME $UDID"
xcrun simctl boot "$UDID" || { echo "ui-test: could not boot the simulator" >&2; exit 1; }

ARGS=()
for a in "$@"; do ARGS+=("$a"); done
if [ "${#ARGS[@]}" -eq 0 ]; then ARGS=(-only-testing:DanceGuruUITests); fi

xcodebuild -project "$ROOT/DanceGuru.xcodeproj" -scheme DanceGuru \
  -destination "id=$UDID" -derivedDataPath "$DERIVED" test "${ARGS[@]}" &
XPID=$!
wait "$XPID"
rc=$?
XPID=""
echo "ui-test: xcodebuild exited $rc"
exit $rc
