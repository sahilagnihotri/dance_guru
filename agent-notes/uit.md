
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

## 2026-12-03 uit-c: lost takeover race no longer yields two holders (round 3)

Reproduced first. A copy of the round 2 script with one pause seam added between the takeover `mv` and the put back, run with the old directory lock format (`LOCK_FORMAT=dir SCRIPT=<copy>`), failed the new three waiter test: runs sequence `start start end start end end` (two runs at once), and `notholder end` for three runs (the first run's exit trap deleted the third run's live lock, which had the first's lock nested inside it).

Fix in `scripts/dev/ui-test.sh`, reasoning in its header:
1. The lock is now a symlink whose target is a unique token `<pid>.<time>.<random>`. `ln -sn` creates it with its content in one atomic step, so the old "pid file not written yet" window is gone.
2. Exit releases the lock only if it still names the run's own token.
3. Takeover of stale token T: claim `<lock>.reap.T` with `ln -sn` (one winner per T), then remove the lock only if it still names T, then drop the claim. While the claim is held the lock cannot stop naming T (owner dead, other takeovers need the claim, ln cannot overwrite). Nothing is renamed or put back.
4. A real directory at the lock path (old format) is refused with a message and left untouched. If one appears between the check and `ln`, `ln` nests the link inside it; the post check sees that, removes only the run's own uniquely named link, and refuses.
5. New seam `DG_UI_CLAIM_PAUSE` (between winning the claim and the removal). The cannot create message now reads "cannot create the lock <path>".
Residual (not fixed, deferral for a TODO id): a run SIGKILLed between winning a claim and dropping it leaves the claim, and waiters wait for ever on that stale lock. They print the two paths to remove. INT and TERM drop the claim via the exit trap.

Tests, `scripts/dev/tests/test-ui-test.sh`: 20 checks, 20 pass, 0 skipped, three clean runs in a row. Fake xcodebuild now logs `notholder` when its parent does not hold the lock at start or end. Lock setup goes through `make_lock` (symlink by default, `LOCK_FORMAT=dir` for the old script). New: test 11 three waiters (W1 takes over at 0 s and runs 3 s, W2 acts on its stale judgment at 1 s and pauses 1 s inside the takeover, W3 arrives at 1.5 s): asserts strictly serial runs, no notholder, no lock or claim left. Test 12: old format directory refused untouched. Test 9 now also pauses inside the claim.
Falsification, each run on a mutated copy via `SCRIPT=`:
- round 2 put back design (plus pause seam): test 11 fails twice as above.
- claim kept but the lock removed without the "still names T" check: test 11 fails (`start start end end start end`, notholder).
- claim made non exclusive (`ln -sfn`): test 9 fails (takeovers=2). It passed before test 9 gained the claim pause, so that pause was added.
- directory check and nested link check both removed: test 12 fails (rc 0, run went ahead).
Not falsified separately: the token check on release is defence in depth; no reachable order in the new design replaces a live owner's lock, so no test can make it matter. Still not covered: real simctl and xcodebuild, INT and TERM traps, the SIGKILL residual.
Everything ran on fakes in mktemp dirs under $TMPDIR; the repo DerivedData was not touched.
