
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
