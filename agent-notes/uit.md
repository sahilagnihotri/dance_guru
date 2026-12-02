
## 2026-12-02 uit: DG-45 one UI test run at a time

Added `scripts/dev/ui-test.sh`: mkdir lock at `/tmp/dance-guru-ui-test.lock` (override `DG_UI_LOCK_DIR`) holding the pid, stale lock takeover when `kill -0` fails, a waiting message naming the holder pid, then `xcrun simctl create` from device type iPhone-17 and runtime `com.apple.CoreSimulator.SimRuntime.iOS-27-0` (both overridable, runtime id NOT verified on this machine; check `xcrun simctl list runtimes` and set `DG_UI_RUNTIME` if it differs), boot, `xcodebuild test` with its own derived data (`DerivedData/ui-test-<pid>`), and a trap that shuts down and deletes the simulator and releases the lock on exit, failure, INT and TERM. Exit code is xcodebuild's. No arguments runs `-only-testing:DanceGuruUITests`.
`scripts/dev/test.sh` gained `--ui` (and keeps `--release`), calling the script. It still only builds by default.
Requirement for Sahil: list `scripts/dev/ui-test.sh` in `sandbox.excludedCommands` and run it bare. Never run for real by me (no simulators).

Test: `scripts/dev/tests/test-ui-test.sh` (fake xcrun/xcodebuild first on PATH, temp HOME and lock dir, fakes exit 99 on any unexpected call). 9 checks, 9 pass, 0 skipped.
Falsification (mutated copy via `SCRIPT=`), each run showed the named FAIL:
- lock disabled (`if true`): overlap, stale takeover and live-lock checks fail.
- stale detection off: stale takeover and live-lock checks fail (watchdog kills the hang, rc 137).
- simctl delete removed: "simulator deleted after failing run" fails.
- `exit $rc` replaced by `exit 0`: "exit code passed through" fails.
- waiting message changed: "live lock waited on" fails.
- EXIT trap removed: lock release and simulator delete checks fail.
Finding: the test's first draft ran with an empty temp dir when `mktemp` was refused by the sandbox; it now uses `$TMPDIR` and refuses to run without a dir.
Not covered: real simctl/xcodebuild behaviour, the runtime id, and the INT/TERM traps (not exercised).

## 2026-12-02 uit-b: ui-test.sh lock and derived data fixes (round 2)

Changes to `scripts/dev/ui-test.sh`:
1. Default lock is `DerivedData/.ui-test.lock` in the repo (git ignored; /tmp is not writable in the Claude Code sandbox). The parent is created with `mkdir -p`. If `mkdir` of the lock fails and no lock directory exists, it exits 1 with "cannot create the lock directory" instead of looping.
2. Stale takeover is atomic: the stale lock is renamed to `<lock>.stale.<pid>`; only one waiter wins the rename, the rest loop back to mkdir. The renamed dir's pid is compared with the pid judged dead; if it differs (another waiter already installed a fresh lock) it is put back. Residual race: if a third process takes the lock in the instant between that rename and the put-back, the put-back fails and the renamed dir is left on disk (no deletion of a live lock). Very narrow, accepted.
3. Liveness: `pid_alive` treats only "No such process" (ESRCH, LC_ALL=C) as dead. EPERM and unrecognised errors count as alive, so the waiter keeps waiting with the message.
4. Derived data default is the single path `DerivedData/ui-test` (override `DG_UI_DERIVED`).
Test seams (documented in the header, test use only): `DG_UI_KILL_BIN` (probe command instead of the kill builtin) and `DG_UI_TAKEOVER_PAUSE`.

Tests in `scripts/dev/tests/test-ui-test.sh`: now 17 checks, 17 pass, 0 skipped. New: default lock in repo (seen during run, released after), fixed derived path, DG_UI_DERIVED override, unwritable lock dir gives a clear error (DerivedData chmod 555 in a temp repo copy), two waiters on one stale lock (exactly one "taking over", no overlap), EPERM counts as alive (fake kill prints "Operation not permitted").
Falsification on mutated copies via `SCRIPT=`, each showed the named FAIL:
- default lock set to /tmp path: "default lock is DerivedData/.ui-test.lock in the repo" fails.
- error branch disabled: "unwritable lock dir exits with a clear error" fails (watchdog rc 137, the infinite loop).
- takeover replaced by plain rm -rf: "stale takeover is atomic" fails (takeovers=2).
- unknown kill errors treated as dead: "EPERM counts as alive" fails.
- derived path with $$ suffix: "derived data is the fixed DerivedData/ui-test" fails.
Not covered: real EPERM text from the sandbox's kill (the fake mimics the bash message format, not verified on the sandbox), real simctl/xcodebuild.
