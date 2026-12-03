# verify-tests

## 2026-12-03: do the DG-65 traspie and DG-66 ballroom tests prove anything

Checked at 6d5a32c. Only what was executed is reported here.

### Suites run on the real tree
- `swift test --package-path Packages/DanceGuruKit`: 171 tests in 22 suites passed, 0 failures, no skips reported. The new tests ran: the "Ballroom tango figures" suite, allFiguresStartInTheSameShape, both cases of milongaTraspieRebounds, ballroomIsItsOwnDanceAfterArgentineTango.
- `swift test --package-path Packages/DanceGuruAudio`: 58 tests in 11 suites passed.
- App unit target (`-only-testing:DanceGuruTests`, DerivedData/verify-tests): NOT RUN. Five attempts between 16:16 and 16:22 built fine but could not launch the test host: "The app's bundle identifier se.agnihotri.danceguru is being used by another running app" (OSStatus -10670). Another DanceGuru process held the bundle id the whole time. The sandbox hides other processes, so I could not see or stop it. The 225 test figure for DanceGuruTests rests on the implementer's report alone.

### Falsifications
Package breaks were made in a copy of the package in the session scratchpad, not in the shared tree, so sibling runs never saw them. The copy was compared with `diff -r` against the repo after the restore (identical) and the same 13 tests passed again.

1. allFiguresStartInTheSameShape: rock turn start, follower torso 180 to 170. FAILED, naming ballroom.tango.rock.turn with role follower. Restored, passed.
2. milongaTraspieRebounds: box rebound, the follower's right foot moved from x -0.30 to -0.26 (the follower side; the traspie worker only broke the leader side). The box case FAILED with "a foot moved on the rebound", the back case stayed green. Restored, passed.
3. StyleNamesTests, names: milonga's display name set to "Tango". styleNamesAreUniqueWithinEachDance FAILED (.tango: Tango, Tango, Vals). Restored, passed.
4. StyleNamesTests, grouping: Dance.styles also put Argentine .tango under ballroom. Three tests FAILED: everyStyleBelongsToExactlyOneDanceAndHasAName, styleNamesAreUniqueWithinEachDance, ballroomIsItsOwnDanceAfterArgentineTango. Restored, passed.
5. DancePickerTests grouping (sections() reversed the dance order), in a scratch copy of the whole repo: NOT CONCLUSIVE. The host crashed with "signal kill before establishing connection", which looks like the same bundle id conflict. No result.

No test passed while its behaviour was broken.

### Observations
- allFiguresStartInTheSameShape was changed in 2b2b1d7 from one shape for all figures to one shape per dance. This is a scope change to an existing rule, but it matches the generator: SequenceGenerator filters candidates by `style == request.style`, so dances never chain together. The ballroom hold itself is pinned by BallroomFigureTests.everyFigureStartsInClosedPositionOffsetToTheRight.
- DancePickerTests.levelsOfferedAreThoseWithFigures takes its expected value from the same library it tests. The literal checks (tango: beginner and intermediate, ballroom: beginner and intermediate) are what make it falsifiable.
