# verify-b notes

## 2026-12-04: independent check of round 4 b fixes (workflow wf_8bca9c48-290)

Everything below was run, not read. Mutations were made only in a clean export of HEAD
(DerivedData/verify-b-mut), never in the live tree, and each was restored from HEAD afterwards. The
mutated export was compared to HEAD after the last restore: no source differences.

### Gates at HEAD (4dda6f9 tree)

| suite | passed | failed | skipped | note |
|---|---|---|---|---|
| DanceGuruAudio (debug, dataset present) | 69 | 0 | 0 | dataset evaluation ran, 86 excerpts |
| DanceGuruStore | 18 | 0 | 0 | |
| DanceGuruKit StepValidator filter | 30 | 0 | 0 | BundledSteps 5 of 5 as well |
| scripts/dev/ui-test.sh self tests | 27 | 0 | 0 | exit 0 |
| scripts/figures/check-paint-clothes.sh | 19 | 0 | 0 | exit 0 |
| App DanceGuruTests (iPhone 17 simulator) | 273 | 1 | 0 | 274 tests in 40 suites |

The one app failure is `MusicCaptureThreadTests.theLiveNamerIsFedAndAnswersOnTheAudioThread`: at line
107 `m.isRecording` is false, so the model's start failed, and the log shows the simulator audio device
"Abandoning I/O cycle because reconfig pending". It failed again run alone. A first full run hung in
the same test for over 20 minutes and was stopped. No file under App/Sources/Music or the capture
tests changed since 91af9de, where the main session had 270 of 270, so this reads as the simulator
audio device (other workers' simulators were running), not a round 4 regression. Not proven: it was
not rerun at 91af9de on this machine state.

### Falsified (mutant applied in the export, test seen failing, restored, seen passing)

- DG-114, full turn pivot ignored (`options = [shortest]`): `singleMovementTurnBeyondHalfLeftIsRead`
  and `singleMovementTurnBeyondHalfRightIsRead` fail, 6 issues.
- DG-114, half turn pivot ignored (`options = [180, -180]`): `halfTurnDirectionComesFromPivotOrDeclared`
  fails.
- DG-54 store, keep the newest record (sort flipped): all 3 merge tests fail.
- DG-54 store, order by the mutable title: `mergeKeepsTheSameRecordOnEveryDevice` fails (kept ids
  differ); the other two pass, as they should.
- DG-54 app, Settings `.task` merge body emptied: `settingsMergesTheOldRecordWhenItArrives` fails.
- DG-75, migration ignores an already synced dress (`isEmpty` guard removed):
  `migrationKeepsASyncedChoiceAndDropsUnknownValues` fails.
- DG-56, old hint only branch put back in place of `reap_stale_claim`: "stale claim from a SIGKILLed
  takeover is reaped" fails (claims=1 rc=137).
- DG-39, court mask bit 32 changed to 64 in paint_clothes.swift: "follower foot mask is
  body+sandal+court" fails (got 81, wanted 49).
- DG-124, harmonic weight 0: dataset pins fail (downbeat F 0.673, 64 of 86, even 28, odd 36) and
  `chordChangesOverruleALouderBeatThree` fails.
- DG-76 is a README only; nothing to falsify.

### DG-124: is the held out gain real?

Reproduced audio-b's table exactly: all 86 beat F 0.892, downbeat F 0.756, 73 of 86; even 32 of 43;
odd 41 of 43; without the vote 64, 28, 36.

My own release sweep of the weight (probe file deleted after) on the two halves:

| weight | 0 | 1 | 2 | 4 | 8 | 16 | 32 | 64 |
|---|---|---|---|---|---|---|---|---|
| odd (held out) | 36 | 39 | 38 | 39 | 41 | 38 | 38 | 37 |
| even (tuned) | 28 | 30 | 29 | 30 | 32 | 30 | 29 | 30 |

At weight 8 the vote fixes 13 excerpts and breaks 4 across all 86 (odd 6 fixed, 1 broken; even 7
fixed, 3 broken), a one sided sign test p of about 0.025. Verdict: the gain is real, since every
weight helps the held out half. But 8 is a spike on both halves, so 41 is the top of a noisy curve:
the robust held out gain is about 2 to 3 of 43, not 5. The odd pin at 40 sits on that peak and
will trip on small unrelated changes. The halves interleave sorted names, so one album
(StrictlyDancing_Tango 01, 02, 03 and others) sits in both halves: they are not independent by album,
and the held out read is weaker than it looks.

### DG-110: the quotes

All confirmed from the pages themselves: the CPJKU README citation wish and "It does not include the
audio files"; GitHub license API 404 for the repo; the Marchand and Peeters PDF ("extracted from the
website www.ballroomdancers.com", the 30 second preview footnote, "we can't distribute the raw audio
... copyright reasons"); mirdata ballroom.py LICENSE_INFO CC BY NC SA 4.0 against the CC0 badge on the
quick reference page. The MTG node5 page did load from here (audio-b could not reach it): it states no
licence or terms and names BallroomDancers.com as the source. The local nada/Tango.log lists
ballroomdancers.com .ram URLs. No .wav or .beats file is tracked in git.

### DG-56: fakes and temporary folders only

Confirmed by reading and by running. The test makes `T` with mktemp under TMPDIR and refuses to run
without it, sets HOME to a temporary folder, puts fake xcrun and xcodebuild first on PATH, keeps the
lock and derived data under `$T`, works on a copy of the repo in `$T/repo`, and removes `$T` on exit.
Signals go only to processes the test started. The one real `kill -0 1` sends no signal.

### Issues

- App suite: `theLiveNamerIsFedAndAnswersOnTheAudioThread` fails and once hung on this machine;
  environmental by the evidence above, but a test that can hang for 20 minutes needs a timeout.
- DG-124: the odd pin (40) sits on a peak; the half split is not by album.
- check-paint-clothes.sh header is stale: says 64x64 uniform grey and a bare hand of 128 128 128,
  while the script uses 80 and expects 200 150 120.
- DG-75: migration runs per device; two old devices with different defaults can each fill the empty
  synced fields, last writer wins.
- DG-114: a pivotless half turn takes the option nearest the declared turn, so a wrong 180 direction
  there cannot be caught (by design); the totals combination grows 2^n with many such moves.
- DG-57 not done, as appdata-b reported (needs a folder seam in UnlistedRecordingsView.swift).
- scripts-b did not run the app or UI tests.
