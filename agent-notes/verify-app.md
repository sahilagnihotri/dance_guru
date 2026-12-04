
---- 2026-12-03 verify-app ----

Scope: does the app hold together with .ballroomTango (commits 2b2b1d7 to 6d5a32c). Read only, no code edited.

Executed
- xcodebuild test -only-testing:DanceGuruTests (DerivedData/verify-app): 225 tests in 37 suites passed, 0 skipped, exit 0, on HEAD c48c2f0 (only notes changed since 6d5a32c).
- Four earlier attempts exited 65 with "Could not launch DanceGuruTests": the bundle id se.agnihotri.danceguru was in use by another running app. Each named a different victim test (FigureRenderTests, ScreenHostTests, MusicEngineRestartTests). The scheme is not parallelizable, so this is sibling agents launching the same app at the same time, not a code fault. FigureRenderTests alone: 8 passed.
- DancePickerTests and PracticeTimelineTests alone: 15 tests in 2 suites passed.
- xcodebuild build-for-testing: exit 0, DanceGuruUITests-Runner.app produced, so the UI tests compile. UI tests not run.
- I did not falsify the implementer's tests myself (read only brief). Their falsification claims are unverified by me.

Switches over Style and RhythmPattern: every one has a .ballroomTango case. No default branches hide it.
- Style.dance, displayName, meter (4/4, 2 beats a count), tempoRangeBPM 124...132.
- RhythmPattern.beatsPerBar 4, tempoPrior 124...132 typical 128 (soft log prior in BeatTracker, so off range songs still track).
- RhythmSynth: staccato hits. BeatTracker.accentTemplate [1, 0.55, 0.8, 0.55].
- PracticeTimeline.pattern maps to .ballroomTango, used by RhythmPlayer, MicListener, MusicLibrary analysis and BeatTapModel.
- LearnSession.defaultTempo 128. CountBarLayout.slowBeats uses meter (2 beats), right for S = 2 quicks.
- StepListView and SequenceGenerator filter by style, so Learn and Practice only show ballroom figures.
- Song tags (SongDetailView, SongRecordView) and Library rows now use DanceChoice.name: "Ballroom tango".
- DancePicker: Ballroom section, ids style.<rawValue>, unique. EndToEndUITests picks by id.

Findings
- Medium: on a compact width (every iPhone) the picker label is DanceChoice.title(compact: true) = style.displayName, so Argentine tango and ballroom tango both read "Tango" in the nav bar. The accessibility value is the full title, so tests pass, but a sighted user cannot tell which dance is chosen. Fix: compact title uses DanceChoice.name ("Ballroom tango").
- Low: SongRecordView style picker is .segmented with four items, one now "Ballroom tango". Likely truncated at phone width. Not checked on device.
- Low: AnnotateView (hidden tool) labels patterns with rawValue.capitalized, giving "Ballroomtango".
- Low: Practice built in tempo stepper is 60...200 for every style; Style.tempoRangeBPM is used only by a test, nowhere in the app.
- Low, pre-existing: song import (MusicLibraryView) defaults to .tango; Practice song list is not filtered by style.
- Ballroom JSON strings and app string literals: no dash punctuation found.

## Verify app-style (DG-89, DG-90, DG-91), 2026-12-04

Runs, holding the test slot as verify-app-style:
* Full app unit suite: 249 tests in 40 suites passed, 0 failed, no skips reported.
* Mutation run of MusicLibraryTests, AnnotationMarksTests, PracticeTimelineTests with four mutants: newSongStyle always tango, PracticeView.songs ignores the filter, patternName maps ballroom to tango, and the hint's lower test changed from `<` to `<=`. The first three were caught (rhythmPickerUsesStyleNames, newSongsTakeTheChosenStyle, practiceSongListFollowsTheChosenStyle failed). The boundary mutant SURVIVED: tempoHintNamesTheCompetitionRange never checks 124 or 132, so a hint saying "Slower than" at 124 BPM passes.
* Restored run: 37 passed. git diff clean after restore.
* build-for-testing (app, unit and UI test targets): exit 0.

Findings:
* MusicLibrary.swift: newSongStyle was inserted between canDelete's doc comment plus `@MainActor` and `static func canDelete`. The attribute and the "Only the device that holds the audio deletes a song" comment now belong to newSongStyle, and canDelete lost its MainActor isolation. Compiles, but the docs are misattached and the isolation changed silently.
* DG-90 initial(style) changes nothing for real data: LearnSession.defaultTempo(.ballroomTango) is already 128, inside 124...132. Only the injected typical/range overload exercises the clamp.
* Hint boundaries untested (see the surviving mutant).
* Style switch on Practice rebuilds PracticeModel (onChange of settings.style), so a custom tempo resets to the new style's initial tempo. Consistent, not a bug.
* Song sheet: the "Saved songs" button shows only when at least one playable song exists, so with showAll on the list is never empty; the empty footer only shows with the filter on. Existing songs stay tagged tango, so a ballroom dancer sees an empty filtered list until they toggle show all (worker already proposed a TODO).
* Record menu label "Style: Ballroom tango" with lineLimit(1) fits a phone width; items show the short displayName inside a dance section, so "Tango" twice but under different headers. Item ids reuse DanceChoice.itemID, the same ids as the nav bar DancePicker items; the sheet covers that menu so no live collision.

## 2026-12-04 round 2 app side check (DG-108 rank 5 and rank 10 app parts, DG-113, DG-109)

Checked at HEAD 49b0e7e (5f70288, 49b0e7e, 944e0df, 7cf8cbc all present). Executed, not read.

App unit suite (slot verify-app, device 00006050-001A61DA1151401C): 270 tests in 40 suites, 270 passed, 0 failed, 0 skipped (no skip lines in the result bundle). The learn worker reported 264 at 944e0df; the 6 extra cases are the rank 10 app tests (headTurnFollowsTheDetail x2, sceneTurnsHerHeadInPromenade x2, faceTurnsFromTheChest x2).

Mutation run 1 (five mutations at once, restored from backups, git status clean after):
* HumanFigure.pitched returns q unchanged: footPitchFollowsTheDetail failed both roles ('abs(left - 15) < 2', 'abs(right + 25) < 2'), sceneLeadsWithTheHeel failed both mirrored values ('lift > 10', 'release < -10').
* FigureGeometry.toe ignores pitch: feetPitchOnALanding failed both ('left.y > 0.06', 'abs(right.y - 0.01) < 0.002').
* Head bend in HumanFigure.apply switched off: headTurnFollowsTheDetail failed both roles ('abs(got - want) < 3'), sceneTurnsHerHeadInPromenade failed both mirrored values.
* FigureGeometry.face ignores headYaw: faceTurnsFromTheChest failed both ('abs(he - sign * his) < 1', 'abs(she - sign * hers) < 1').
* LearnSession.swift back to 944e0df^: resettingTheFullLoopKeepsTheCarry ('session.repeats == before') and oneAdvanceSpanningSeveralLoopsCountsEveryWrap ('session.repeats == 3') failed.
Total 38 issues, every one in the expected tests and nothing else failed.

Mutation run 2: CoupleView no longer applies mirroredAnatomically on the human figures when mirrored. Only mirrored: true cases failed, 8 issues: sceneLeadsWithTheHeel ('lift > 10', 'release < -10') and sceneTurnsHerHeadInPromenade (his and her head at all three beats). Confirms the worker's claim that the swap is covered only through the mirrored scene tests.

Restored run: 270 passed, 0 failed, 0 skipped.

DanceGuruAudio via SwiftPM (swift test --scratch-path DerivedData/spm-verify-app): it DID run here, so the audio worker's "SwiftPM cannot run in this sandbox" did not reproduce for me. 65 tests in 14 suites, 65 passed, 0 failed, 0 skipped (xunit: tests=65 failures=0 skipped=0). The dataset suite ran (114 s, 86 excerpts, not skipped). Measured rows match the claim exactly: beat F 0.892, downbeat F 0.673, bar phase 64/86, offsets 64,2,12,7,1, even 28/43, odd 36/43.

Mutation: BeatTracker.lowWeight = 0.0. reportTangoDownbeats failed with 3 issues: 'all.downF >= 0.64' (0.6017), 'all.phaseCorrect >= 61' (58), 'pin odd >= 33' (32). The mutant reproduces the claimed before figures exactly (58/86, downbeat F 0.602, offsets 58,5,18,4,1). Restored, git clean.

Weak spot found: the even half pin (>= 25) does not catch a full revert of the low band vote, since the old vote gives 26/43 on the even half. Only the whole set and odd half pins catch it. Minor, the whole set pin is the one that matters.

Observation: with the low band vote on, the "near flat" template row gives exactly the shipped row's figures (64/86, same offsets), so on this dataset the shipped accent template's shape beyond its order adds nothing measurable. Not a defect.
