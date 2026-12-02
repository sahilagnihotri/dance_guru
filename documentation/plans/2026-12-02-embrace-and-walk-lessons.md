# Embrace and walk lessons (DG-35, DG-36)

> **Status:** implemented 2026-12-02, commits 1 to 10 landed; awaiting teacher review of the lesson content

Sahil asked: "add a lesson on embrace, close n other types... the walk?"

- DG-35: embrace lessons for the close embrace, the open embrace and the V embrace, each shown on the human figures with the arm positions, the chest distance and per movement cues for both roles.
- DG-36: a walk technique lesson that breaks one walking step into its phases (collect, extend, weight arrives, chest leads), slowly, beyond the existing `tango.walk` figure.

This plan is design only. No app code lands with it.

## What exists today (read on 2026-12-02)

- Steps are JSON in `Packages/DanceGuruKit/Sources/DanceGuruKit/Resources/steps/<style>/<id>.json`, decoded by `Steps/Step.swift` (synthesized `Codable`, snake case keys, `schema_version` 1) and checked by `Steps/StepValidator.swift`. The validator requires whole counts, half beat movements, a weighted foot that never moves, steps no longer than 0.9 m, collected feet at start and end, and an end shape equal to the start shape relative to the leader's centre.
- `Step.embrace` is `enum Embrace { open, close }`. Nothing reads it. `HumanRetarget.embrace(leader:follower:leaderRig:followerRig:)` in `Motion/HumanRig.swift` always returns close embrace targets, and `App/Sources/Figures/CoupleView.swift` and `App/UnitTests/HumanFigureTests.swift` call it unconditionally. So the three open embrace figures (`tango.ochos.forward`, `tango.ochos.back`, `tango.ocho.cortado`) are drawn with close embrace arms.
- Every bundled step starts with the follower's feet at y 0.35, the same distance whatever the embrace. `BundledStepsTests.allStepsStartInTheSameShape` pins this so any two steps chain without a jump.
- `SequenceGenerator.generate` (in `Sequence/`, NOT in this worker's paths) takes every step of the style at or below the level. `CouplePoseSolverTests` and several generator tests only see steps through generated sequences.
- `Step.teachingNotes` is decoded but never shown anywhere in the app.
- The Learn tab is `StepListView`: one flat list of `StepCatalog.steps(style:level:)`, rows `step.<id>`, each opening `LearnView`.
- The mannequin fallback has no arms, so embrace work only affects the human figures.

## Decisions

1. **A lesson is a step with a kind, not a new type.** Add an optional `kind` field. A lesson is still a figure on the floor with movements, cues and notes, so it reuses `LearnView`, `LearnSession`, the solver, the count bar, the footprint map, floor mode, the speed bar and the loop controls with no new screen. Absent means figure, so no existing JSON file changes and `schema_version` stays 1 (the field is additive and optional).
2. **Lessons never enter practice sequences.** Reasons: the walk lesson holds still for whole counts and moves one phase at a time, which looks wrong against music; the open embrace lesson stands the follower further away, so chaining it after a close figure would make her jump; and a practice sequence is for dancing figures, not studying technique. The generator filters lessons out, including when a lesson id is passed as `focusStepId`. Tested and falsified (commit 5).
3. **Lessons are listed for every style and every level**, in their own section above the figures. Embrace and walk technique are the same for tango, milonga and vals, and a beginner needs them first. They are authored as `style: tango, level: beginner` (the folder test needs a style) and the list ignores both fields for lessons.
4. **The embrace type drives the arms; the step data drives the distance and the angle.** `close` and `v` share the close embrace arm targets (the V comes from the torso angles and the follower's offset in the step data, and the close side is the close embrace hold). `open` gets its own targets. The partner distance stays a property of each step's foot data, so existing figures keep 0.35 and only the open embrace lesson stands further apart. Existing open figures (the ochos) get open arms at their current distance; moving them apart is out of scope because it would break chaining (deferred, see below).
5. **Embrace changes between placed steps blend**, so arms never snap when a practice sequence goes from a close figure into an ocho.
6. **"Chest leads" is taught in cues and notes, not modelled.** The pose has a torso yaw but no forward projection of the chest ahead of the weighted foot, and the solver puts the pelvis over the weighted foot at every movement end. Modelling it needs a new pose field and solver work, which is a separate item (deferred, see below).
7. **Every new step is `reviewed: false`.** The existing test `everyBundledStepAwaitsTeacherReview` already enforces it for all bundled steps.

## Technique content and where teachers differ

Sources consulted on 2026-12-02 are web pages, not a teacher, so every lesson carries `reviewed: false` and the notes say where practice varies rather than picking silently. Consulted: [Tango Notes: embrace](https://fredosaurus.com/tango/embrace/), [Embracing Tango](https://www.tangoandchaos.org/chapt_6school/33embrace.htm), [Close and open embrace shapes](https://red-daisy-tpf5.squarespace.com/blog/close-embrace-and-open-embrace-shapes-of-the-embrace-and-why-it-matters), [Marcelo Solis: pendulum motion](https://escuelatangoba.com/marcelosolis/argentine-tango-dance-technique-2-forward-and-backward-pendulum-motion/), [Tango-L: collections](https://mailman.mit.edu/pipermail/tango-l/2008-January/006553.html).

Taught consistently in those sources:

- Close embrace: the upper chests are lightly in contact with a small, constant pressure. The leader's right hand is on the follower's back near the lower part of her left shoulder blade. Joined hands (leader's left, follower's right) at about the follower's shoulder height, never above it.
- Open embrace: the torsos do not touch. The leader's right hand is on the follower's shoulder blade. The follower's left arm stays connected to the leader's right arm. Common faults named: lifting the right shoulder, a left arm that floats off the leader's arm, a limp right arm.
- V embrace: closer on the leader's right side and the follower's left side, open on the leader's left (the joined hands side).
- Walk: the free leg passes through the collected position; the body stays over the standing foot while the free leg extends; a step is the transfer of weight.

Where teachers differ (each goes into the lesson's notes as a stated choice):

- Where the follower's left hand sits: on the leader's right upper arm, on his shoulder, behind the shoulder, or, in close embrace, further round his back or toward the neck. Choice drawn: open embrace on the upper arm near the shoulder; close and V on the shoulder blade (the current close embrace targets).
- Whether the follower stands straight across from the leader or offset a little to his right. Choice drawn: straight across in close and open (matching every existing step), offset in the V.
- How much space an open embrace leaves. Choice drawn: whatever lets both arms reach comfortably, measured and stated (target follower foot centre about 0.45 m from the leader's, to be confirmed by the reach test and a render).
- How open the V is. Choice drawn: about 15 degrees each way, a drawing value only.
- In the walk: whether the chest moves first and the leg follows, or body and leg move together; whether the leader's forward step arrives heel first or through the ball of the foot; whether collecting means ankles touching or only knees passing. The lesson cue says "chest leads" because the brief and Sahil's wording ask for it, and the note says other teachers phrase it differently.

## Data format

`Step.swift` additions (owned path):

```swift
public enum Embrace: String, Codable, Sendable {
    case open, close
    /// Closer on the leader's right and the follower's left, open on the joined hands side.
    case v
}

public enum StepKind: String, Codable, Sendable {
    /// A figure to dance, chained into practice sequences.
    case figure
    /// A technique lesson shown in Learn only.
    case lesson
}

public struct Step {
    ...existing fields...
    /// Absent in JSON for figures.
    public var kind: StepKind? = nil
    public var isLesson: Bool { kind == .lesson }
}
```

`kind` is the last stored property so the memberwise initialiser used by `SequenceGeneratorTests` and `StepValidatorTests` still compiles unchanged. No switch over `Embrace` exists anywhere (grep on 2026-12-02), so the new case breaks nothing.

Lesson JSON, same schema plus `"kind": "lesson"`. Four files under `Resources/steps/tango/`:

| id | name | embrace | follower start | torso | movements |
|---|---|---|---|---|---|
| `tango.lesson.embrace.close` | Close embrace | close | feet (±0.06, 0.35) | 0 and 180 | 5 x 2 beats |
| `tango.lesson.embrace.open` | Open embrace | open | feet (±0.06, about 0.45) | 0 and 180 | 5 x 2 beats |
| `tango.lesson.embrace.v` | V embrace | v | feet centre offset about +0.05 x, y 0.35, feet and torso turned | leader about +15, follower about 165 | 5 x 2 beats |
| `tango.lesson.walk` | The walk, slowly | close | feet (±0.06, 0.35) | 0 and 180 | 7 x 2 beats = 7 counts |

The V signs follow the couple frame (counterclockwise positive): a leader turned +15 brings his right shoulder forward, and a follower at 165 brings her left shoulder toward him. A test asserts the outcome (the right side gap is smaller), so a sign error fails.

Embrace lesson movements, the same five for each type, with the cue text specific to the type:

1. Hold. Posture and where the chest is (contact, space, or the V angle).
2. Hold. The closed side arms (leader's right, follower's left).
3. Hold. The open side hands (leader's left, follower's right), at her shoulder height.
4. Weight change together, leader to the right, follower to the left, feet still.
5. Weight change back. Ends in the start shape (validator).

Walk lesson movements (leader forward, follower back, parallel system):

| # | phase | leader (weight, foot moved) | follower (weight, foot moved) |
|---|---|---|---|
| 1 | start collected | left, none | right, none |
| 2 | extend | left, right forward to (0.06, 0.35) | right, left back to (0.06, 0.70) |
| 3 | weight arrives | right, none | left, none |
| 4 | collect | right, left to (-0.06, 0.35) | left, right to (-0.06, 0.70) |
| 5 | extend | right, left forward to (-0.06, 0.70) | left, right back to (-0.06, 1.05) |
| 6 | weight arrives | left, none | right, none |
| 7 | collect | left, right to (0.06, 0.70) | right, left to (0.06, 1.05) |

Leader weights `[L, L, R, R, R, L, L]`, follower `[R, R, L, L, L, R, R]`. The figure travels 0.70 and ends in its start shape. The follower extends back in the same movement as the leader extends forward, so her foot leaves the place his foot arrives at. 7 movements of 2 beats is 14 beats, 7 tango counts (movement 1 is the hold); the validator needs whole counts, not a full phrase. (Corrected during implementation: an earlier draft said 8 counts.) At the default Learn speed (0.5 of 120 bpm) each phase lasts 2 seconds; the speed bar slows it further.

## Motion and figures

`Motion/HumanRig.swift` (owned):

```swift
extension HumanRetarget {
    /// Hand targets for `kind`. Close and V use the close embrace hold; open puts the leader's right hand on
    /// her left shoulder blade with less wrap, the follower's left hand on the outside of his right upper arm
    /// near the shoulder, and the joined hands further forward between the partners.
    public static func embrace(_ kind: Embrace = .close, leader: BodyPose, follower: BodyPose,
                               leaderRig: HumanRig = .leader, followerRig: HumanRig = .follower) -> EmbraceTargets

    /// Shoulder to shoulder distances across the couple: the leader's right to the follower's left (the closed
    /// side) and the leader's left to the follower's right (the open side). Measures chest distance and the V.
    public static func chestGaps(leader: BodyPose, follower: BodyPose, leaderRig: HumanRig = .leader,
                                 followerRig: HumanRig = .follower) -> (closedSide: Double, openSide: Double)
}

extension EmbraceTargets {
    /// Linear blend of hands and poles, fingers and palm renormalised. t is clamped to 0...1.
    public static func blend(_ a: EmbraceTargets, _ b: EmbraceTargets, _ t: Double) -> EmbraceTargets
}
```

New file `Motion/SequenceEmbrace.swift` (owned):

```swift
extension PracticeSequence {
    /// The embrace of the step playing at `beat`, and the neighbour it blends toward within half a beat of a
    /// boundary where the embrace changes.
    public func embrace(atBeat beat: Double) -> (current: Embrace, next: Embrace?, t: Double)
}

extension HumanRetarget {
    /// Hand targets for `sequence` at `beat`: the step's own embrace, blended across a change of embrace.
    public static func embrace(sequence: PracticeSequence, atBeat beat: Double, leader: BodyPose,
                               follower: BodyPose, leaderRig: HumanRig, followerRig: HumanRig) -> EmbraceTargets
}
```

`App/Sources/Figures/CoupleView.swift` (owned): `CoupleScene.update` calls `HumanRetarget.embrace(sequence:atBeat:...)` instead of the close-only overload. Mirroring is unchanged (`arms.mirrored`).

The open embrace numbers (blade angle, how far below the shoulder, the upper arm contact point) are drawing values chosen from the reach test and a render, and recorded in `agent-notes/lessons.md` with the measured gaps.

## Learn screen

`App/Sources/Learn/StepListView.swift` (owned):

- `StepCatalog.steps(style:level:)` returns figures only (`!isLesson`).
- New `StepCatalog.lessons(in:)` returns every lesson, embrace lessons first (close, open, V) then the walk, ordered by an explicit id list so the order is a teaching order and not alphabetical.
- The list becomes two sections:
  - "Technique", header identifier `steplist.lessons`, rows `step.<id>` (same row identifier pattern, so existing UI tests keep working), subtitle "Lesson, N counts".
  - "Steps", header identifier `steplist.steps`, the figures as today.

`App/Sources/Learn/LearnView.swift` (owned):

- Under the cue, a label naming the embrace: "Close embrace", "Open embrace", "V embrace", identifier `learn.embrace`.
- A "Notes" `DisclosureGroup` whose label carries the identifier `learn.notes` (on the group itself it replaced every note's identifier, found by the UI test), each note a `Text` with identifier `learn.note.<index>`. Expanded by default for lessons, collapsed for figures. It shows the existing teaching notes for every step, which today are never shown.

No change to `LearnSession`: lessons play through it unchanged.

## Tests, each falsified before it counts

Package (`swift test --package-path Packages/DanceGuruKit`):

| test | proves | falsify by |
|---|---|---|
| `StepDecodingTests.kindDefaultsToFigure` | a file without `kind` decodes with `isLesson == false` | make `isLesson` return `kind != .figure` |
| `StepDecodingTests.decodesLessonKindAndVEmbrace` | `"kind": "lesson"` and `"embrace": "v"` decode | remove the `v` case raw value |
| `HumanRigTests.openEmbraceFollowerHandOnUpperArm` | follower's left hand within a few cm of the outside of the leader's right upper arm, below the shoulder | return close targets for `.open` |
| `HumanRigTests.openEmbraceLeaderHandOnShoulderBlade` | leader's right hand on her back, left half, near shoulder blade height | swap blade angle sign |
| `HumanRigTests.embraceHandsReachTheirTargetsEveryKind` | the existing reach test, run for close, open and V | widen open distance until it misses |
| `HumanRigTests.blendIsEndpointsAtZeroAndOne` and `sequenceEmbraceBlendsAtBoundary` | no snap at a close to open boundary; the step's own embrace mid step | drop the blend (t always 0) |
| `StepTechniqueTests.embraceLessonsDistance` | close chest gap measured; open gap larger than close by at least a measured margin; V closed side gap smaller than open side by at least 0.08 m; close gaps equal on both sides | set the V torsos to 0 and 180 |
| `StepTechniqueTests.embraceLessonsCuesPerRole` | every lesson movement has a non-empty, different leader and follower cue; at least two notes; notes mention where teachers differ | blank one cue |
| `StepTechniqueTests.walkLessonPhases` | weights `[L,L,R,R,R,L,L]` and mirror; extensions at movement indices 1 and 4 (0 based) move the free foot about 0.35 with weight unchanged; arrivals at 2 and 5 keep the feet still; collected after 0, 3 and 6 | merge extend and arrive into one movement |
| `CouplePoseSolverTests.lessonsPelvisAndFeet` | solver invariants (pelvis over the weighted foot, feet on their marks at movement end) on `.single(lesson)`, since lessons never reach the generated sequences these tests use today | move a lesson foot off its mark |
| `SequenceGeneratorTests.neverPlacesLessons` | no placed step is a lesson for every style, both levels, 200 seeds, and with a lesson id as `focusStepId` | remove the generator filter |
| `BundledStepsTests.allFiguresStartInTheSameShape` | the existing shape test, restricted to figures | (rename only; the open lesson would fail the unrestricted form, which is itself the falsification) |

App unit tests (My Mac):

| test | proves | falsify by |
|---|---|---|
| `StepListTests.lessonsAreListedSeparatelyForEveryStyle` | `lessons(in:)` returns the four ids in teaching order; `steps(style:level:)` never returns a lesson, for every style and level | drop the `!isLesson` filter |
| `HumanFigureTests.skeletonLandsOnThePose` | now passes `step.embrace`, so open and V arms are reached by the real skeleton for every step including lessons | revert to the close overload is not a falsification; instead move the open follower hand target 0.2 m off and watch it fail |
| `FigureRenderTests.renderEmbraceLessons` | writes front and side PNGs of the three embrace lessons to the render folder; I Read them and record what they show. A visual check, not counted as coverage. | none (render only) |

UI test (iPhone 17 simulator): new `App/UITests/LessonUITests.swift`, `testEmbraceLessonShowsNotesAndEmbrace`: Learn tab, `steplist.lessons` exists, tap `step.tango.lesson.embrace.open`, `learn.embrace` reads "Open embrace", `learn.notes` exists and `learn.note.0` is non-empty, `learn.cue` is non-empty. Falsify by removing the notes view.

Every test run reports pass and skip counts in `agent-notes/lessons.md`.

## Commits, one component each

1. This plan.
2. Model: `Embrace.v`, `StepKind`, `Step.kind`, `isLesson`; decoding tests. No behaviour change.
3. Motion: per kind embrace targets, `chestGaps`, `blend`, `SequenceEmbrace.swift`; HumanRig tests. Record the measured close embrace chest gap before choosing the open embrace numbers.
4. Figures: `CoupleView` uses the sequence embrace; `HumanFigureTests` passes the step's embrace. The ochos now show open arms (render and look).
5. Generator exclusion: one line filter in `Sequence/SequenceGenerator.swift` (OUTSIDE this worker's paths, see below), `neverPlacesLessons`, and `allFiguresStartInTheSameShape`. Must land before any lesson JSON, or the close and walk lessons join beginner practice sequences.
6. Embrace lesson JSON (three files) and their technique and solver tests.
7. Walk lesson JSON and its technique and solver tests.
8. Learn list sections and LearnView embrace label and notes; `StepListTests`.
9. `LessonUITests`.
10. Renders of the embrace lessons, looked at and described in agent notes.

## Needed outside this worker's paths

- `Packages/DanceGuruKit/Sources/DanceGuruKit/Sequence/SequenceGenerator.swift`, in `generate`:
  `.filter { !$0.isLesson && $0.style == request.style && $0.level <= request.level && $0.durationBeats > 0 }`.
  The main session either grants this path for commit 5 or makes the change itself.
- `App/Sources/Practice/PracticeModel.swift` passes `StepCatalog.library` to the generator. With the generator filter it needs no change.

## Deferred (need TODO IDs from the main session)

- Chest projection is not modelled: the walk lesson says "chest leads" in words only. Needs a per movement field for the chest ahead of the weighted foot and solver support.
- The existing open embrace figures (ochos, ocho cortado) keep the close embrace distance of 0.35 m. Opening them needs per step distance and a transition between embraces in practice sequences.
- The arms are static through each embrace lesson. Showing the embrace forming (arms rising into place) would need a per movement arm phase.
- Lessons are tango style for the folder test; a milonga or vals specific walk lesson (walking on every beat, walking on count 1 in vals) is not authored.
- Teacher review of all four lessons (`reviewed: false`).
