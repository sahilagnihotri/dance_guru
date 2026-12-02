#!/usr/bin/env bash
# Runs the app's UI tests (DanceGuruUITests) one run at a time per machine, on a simulator of its own.
# Two xcodebuild test sessions sharing one simulator and one DerivedData flake badly (runner killed before
# connecting, taps timing out, DG-45), so every run takes a lock, clones a fresh simulator and removes it again.
#
# Usage: scripts/dev/ui-test.sh [-only-testing:DanceGuruUITests/<Suite>[/<test>] ...]
#   No arguments runs every UI test. The exit code is xcodebuild's.
# Environment (all optional):
#   DG_UI_LOCK_DIR     lock directory, default /tmp/dance-guru-ui-test.lock (same on every checkout, so the
#                      lock is per machine)
#   DG_UI_DEVICE_TYPE  default com.apple.CoreSimulator.SimDeviceType.iPhone-17
#   DG_UI_RUNTIME      default com.apple.CoreSimulator.SimRuntime.iOS-27-0
#   DG_UI_DERIVED      derived data path, default DerivedData/ui-test-<pid> inside the repo
#   DG_UI_POLL         seconds between lock checks, default 5
#
# Inside the Claude Code sandbox this script must be listed in sandbox.excludedCommands (REQUIREMENT for Sahil:
# add scripts/dev/ui-test.sh there) and run bare, with no pipe, redirect or env prefix, or simctl and
# xcodebuild cannot reach the simulator service.
#
# Idempotent: a lock left by a dead process is taken over, and the simulator is deleted by a trap on exit,
# on failure and on Ctrl-C.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
LOCK="${DG_UI_LOCK_DIR:-/tmp/dance-guru-ui-test.lock}"
DEVICE_TYPE="${DG_UI_DEVICE_TYPE:-com.apple.CoreSimulator.SimDeviceType.iPhone-17}"
RUNTIME="${DG_UI_RUNTIME:-com.apple.CoreSimulator.SimRuntime.iOS-27-0}"
DERIVED="${DG_UI_DERIVED:-$ROOT/DerivedData/ui-test-$$}"
POLL="${DG_UI_POLL:-5}"

HAVE_LOCK=0
UDID=""

cleanup() {
  if [ -n "$UDID" ]; then
    xcrun simctl shutdown "$UDID" >/dev/null 2>&1 || true
    xcrun simctl delete "$UDID" >/dev/null 2>&1 || true
    UDID=""
  fi
  if [ "$HAVE_LOCK" = 1 ]; then
    rm -rf "$LOCK"
    HAVE_LOCK=0
  fi
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

acquire_lock() {
  local announced=0 holder
  while :; do
    if mkdir "$LOCK" 2>/dev/null; then
      echo "$$" > "$LOCK/pid"
      HAVE_LOCK=1
      return 0
    fi
    holder="$(cat "$LOCK/pid" 2>/dev/null || true)"
    # A lock with no readable pid is either mid-creation or abandoned; give a creator a moment first.
    if [ -z "$holder" ]; then
      sleep 1
      holder="$(cat "$LOCK/pid" 2>/dev/null || true)"
    fi
    if [ -z "$holder" ] || ! kill -0 "$holder" 2>/dev/null; then
      echo "ui-test: taking over stale lock (holder pid ${holder:-unknown} is gone)"
      rm -rf "$LOCK"
      continue
    fi
    if [ "$announced" = 0 ]; then
      echo "ui-test: waiting for another UI test run (pid $holder) to finish, lock $LOCK"
      announced=1
    fi
    sleep "$POLL"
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
  -destination "id=$UDID" -derivedDataPath "$DERIVED" test "${ARGS[@]}"
rc=$?
echo "ui-test: xcodebuild exited $rc"
exit $rc
