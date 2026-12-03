# turned-figures

## turned-figures 2026-12-03

Commits: 040bbaf (figure model, validator, chaining, solver, kit tests), 926e2d3 (Learn and floor clock
without onChange).

### The model field (for the ballroom-turns worker)

- Swift: `Step.endsTurnedBy: Double?`, JSON key `ends_turned_by` (the decoder uses convertFromSnakeCase).
- Units: degrees.
- Sign: counterclockwise seen from above is positive, the same convention as every foot `angle` and
  `torso` in the couple frame (0 is +y, the leader's start facing). So 90 is a quarter turn to the
  leader's left, -90 a quarter turn to the right.
- Pivot: the turn is measured about the leader's centre (the midpoint of the leader's feet). Travel is
  free: the validator compares shapes, not positions, so a figure may also move down the floor.
- Default: a missing key (or null) means no turn. `Step.netTurn` gives `endsTurnedBy ?? 0`. Encoding a
  step with no turn writes no key, so every existing JSON file round trips unchanged.
- Any value is accepted, including 360 equivalents (-270 and 90 validate the same figure).

Example, a figure that ends a quarter turn left (the id is illustrative; key placed beside `embrace`). A
figure turning right declares a negative value, for example -90.

```json
{
  "schema_version": 1,
  "id": "ballroom.tango.example.left.turn",
  "dance": "ballroom",
  "style": "ballroom.tango",
  "embrace": "close",
  "ends_turned_by": 90,
  "start": { "...": "unchanged" },
  "movements": [ "..." ]
}
```

What the validator now demands: the couple's end shape equals the start shape rotated by
`ends_turned_by` about the origin (feet positions, foot angles and torso all turned; weight and
relative geometry unchanged). An undeclared turn still raises `endShapeDiffers` for both roles, and a
wrong declaration (say -90 for a left turn, or 45 on a straight walk) also fails.

### Chaining

`PlacedStep` gained `rotation: Double` (degrees, default 0) next to `offset`. A placed figure's world
point is `rotate(p, by: rotation) + offset`, and every angle gets `+ rotation`. Helpers:
`placed.world(_ point:)`, `placed.world(_ pose:)`, `placed.placing(_ next:, atBeat:)`, and
`SequenceGenerator.chain(_ steps:) -> [PlacedStep]`, which `generate` now uses.

- `rotation(next) = rotation(prev) + prev.step.netTurn`
- `offset(next) = world_prev(centre(prev.end)) - rotate(centre(next.start), by: rotation(next))`

So each figure starts where and facing how the last one ended. `CouplePoseSolver` applies the rotation
to the floor path and torso, and the offset as before. Learn plays one step (`.single`), so its
rotation is always 0; FootprintLayout and FloorGuide are single step too and needed no change.
App/Sources/Figures needs no change: it only renders solver poses.

### Console warning fix

"onChange(of: Date) action tried to update multiple times per frame" came from the TimelineView in
LearnView and FloorModeView: tick changed state inside `onChange(of: context.date)`, the redraw read a
new date and fired onChange again in the same frame. Both views now take one time per display frame
from a CADisplayLink (`FrameDriver`, in LearnView.swift) through `.onReceive`. It runs only while
playing (Learn) or placed (floor). `FrameStep` (LearnSession.swift) turns frame times into elapsed
seconds: the first frame after a start only sets the mark, and a repeated or stale frame gives nothing.
Play and pause still reset the mark, as `lastTick = nil` did, so paused time is not counted.

### Tests and falsification

All falsification was done in a scratch copy of the package (kit tests) or in the working tree before
the commit (app test). Nothing falsified was committed.

| Test | Falsified by | Result |
| --- | --- | --- |
| StepValidatorTests.declaredTurnEndsInStartShapeTurned | validator not rotating the start shape | failed |
| StepValidatorTests.wronglyDeclaredTurnFails | same | failed |
| StepValidatorTests.declaredTurnKeepsRelativeGeometry | same | failed |
| StepValidatorTests.undeclaredTurnStillFails | validator treating a missing turn as 90 | failed |
| StepDecodingTests.endsTurnedByDefaultsToNoTurn | `netTurn` always 0 | failed |
| SequenceGeneratorTests.turnedFigureHandsOverInTheTurnedFrame | chaining ignoring netTurn | failed |
| SequenceGeneratorTests.everyFootIsContinuousAcrossTurns | same | failed |
| CouplePoseSolverTests.turnedFiguresDanceInTheTurnedFrame | chaining ignoring netTurn; solver `locate` without rotation; solver `bodyPath` without rotation | failed each time (101, 42 issues for the solver cases) |
| LearnSessionTests.frameStepAdvancesOncePerFrame | no forward-time guard; `reset()` doing nothing | failed each time |

BundledStepsTests.allFiguresStartInTheSameShape is unchanged and still passes (a turned figure still
starts in the dance's common shape; only its end is turned).

Gates:
- `swift test --package-path Packages/DanceGuruKit` in a scratch copy with the committed sources and the
  HEAD ballroom JSON: 180 tests in 22 suites passed, 0 failed, 0 skipped.
- Same command in the real tree: 178 passed, 1 test failed with 2 issues (LegClearanceTests
  partnersLegsNeverMeet: ballroom.tango.rock.turn and side.step legs 0.037 m apart). Both files are a
  sibling's uncommitted edits, not mine. Earlier in the session the same in-flight files also broke the
  continuity tests; that has since changed in their working copy.
- App unit tests (DanceGuruTests, slot held): 239 tests in 38 suites passed, 0 failed, no skips
  reported. ScreenHostTests hosts LearnView for 3 seconds, so the display link path ran.

### Deferrals

- Learn loops a turned figure from its start rotation each time, so the couple snaps back by the turn
  at the loop point. Proposed TODO: "Learn: loop a turned figure without snapping back (carry the turn
  across loops or fade at the loop point)."
- No check that a declared turn is a multiple of 45 or within a sensible range. Proposed TODO:
  "StepValidator: flag an ends_turned_by that is not a multiple of 45 degrees unless the figure opts out."
- The console warning fix is verified by build, unit tests and a hosted LearnView, not by watching the
  Xcode console on a device. Proposed TODO: "Confirm on device that Learn and floor mode no longer log
  onChange(of: Date) multiple updates per frame."
