# hands: DG-64 joined hands hold each other

## 2026-12-03 hands: the hold

Before: `joinedHands` put both wrists 0.03 m apart, fingers up (leaning 0.35 out), palms facing along the
line between the partners, 0.15 m out from the leader's left shoulder and 0.10 m below the lower shoulder.
The finger joints were never posed. The close up render showed two flat hands, a high five in front of
her chin.

### Measured from the bind pose (both models, T pose, turned to face -z)

- Fingers lie flat along the arm, no curl built in (y within 0.6 cm along every finger).
- The thumb stands off the palm side: leader thumb tip 8.1 cm below the wrist, follower 6.0 cm. So the
  palm normal is the side of the knuckle plane the thumb is on. HumanFigure reads it that way.
- Wrist to middle knuckle (the palm): leader 0.1165 m, follower 0.0870 m. Now `HumanRig.palm` (0.116 and
  0.087), read from the file by HumanFigure and checked by `bundledPalmMatchesThePackage`.
- Knuckle offsets from the middle finger's line: leader forefinger 2.6 cm, little finger 5.0 cm; follower
  forefinger 2.6 cm, little finger 4.4 cm. Finger bones about 3.3 to 3.7, 2.8 to 3.0, 2.4 to 3.0 cm.
- The thumb as built is 38 degrees from the fingers' direction (leader).
- Every finger has a `_04_leaf` joint at its tip, used as the fingertip in the tests.

### What changed

Package (`Motion/HumanRig.swift`):
- `EmbraceTargets.Arm` carries `curl` (0 flat as built, 1 closed round a hand) and `thumb` (0 as built, 1
  laid along the forefinger and folded over). `reflected` keeps them, `blend` mixes them in a line, so the
  arms rising lessons close the hand as the arms come up and the mirrored couple keeps the hold.
- `joinedHands`: the palms still face each other along the line between the partners, 0.02 m between the
  hands' bones. The hands cross at 90 degrees: his fingers lean 40 degrees out to his left, hers 50 degrees
  in. His knuckles sit 0.05 m past the middle of her hand (her little finger edge), hers 0.04 m past the
  middle of his (his forefinger edge), so each hand's fingers have an edge to close round. Curl 0.95 on
  both, thumb 0.8 for him and 1.0 for her.
- Place: 0.28 m out from his left shoulder (was 0.15), 0.10 m above her right shoulder (was 0.10 below).
  When either wrist would be more than 0.9 of its arm's length from its shoulder the hold comes in toward
  that shoulder (4 passes of a projection). Without it her right arm missed by up to 0.148 m (basic 8 beat
  6.19) in 53 of 1024 frames; with it every arm reaches (worst 0.000 m for both joined hands).
- Hands on the back and the hanging hands keep curl 0.

App (`Figures/HumanFigure.swift`):
- Each finger joint's bend axis is cross(its own bone, palm normal), from the bind pose, so a positive turn
  swings the tip toward the palm. No sign is guessed. Grip angles at curl 1: 90, 90 and 15 degrees at the
  knuckle, middle and last joint. A first try with fist angles (90, 100, 60) at curl 0.85 buried the tips
  in the partner's hand (tips 3.3 cm from own palm, 1 cm behind her palm's middle plane).
- Thumb: the root swings from its built direction onto the fingers' direction (38 degrees at 1), and the
  two outer joints fold 35 and 45 degrees toward the little finger side. Without the fold his thumb stood
  up beside her fingers like a thumbs up.
- The bends are local joint rotations carried by the hand, applied in `forwardKinematics(bend:)`.

### Measured on the loaded skeletons (close embrace lesson, end of first movement)

- Palm middles 0.0219 m apart (plain and mirrored).
- Leader's fingertips 0.016 to 0.019 m behind her palm's middle plane, 0.024 to 0.044 m from the middle of
  her palm, 0.040 to 0.055 m from his own palm (open hand 0.129 to 0.156).
- Follower's fingertips 0.016 to 0.019 m behind his palm, 0.024 to 0.053 m from its middle, 0.042 to
  0.055 m from her own palm (open 0.113 to 0.139).
- Thumb tips: leader 0.083 m from own palm (open 0.125), follower 0.042 (open 0.093).
- Rising: leader middle fingertip to palm 0.156 hanging, 0.122 half way, 0.040 in the hold.
- Elbows: leader 75.9 degrees, 0.178 m below the wrist; follower 115.2 degrees, 0.156 m below. With the
  hold 0.22 m out the leader's elbow was 63 degrees, which is why it went to 0.28.
- Wrists at 1.460 m (leader) and 1.480 m (follower); shoulders 1.448 and 1.411 m.
- The hold is 0.52 m from the middle of her chest over the floor, 0.098 m above her shoulders.
- Across all 1024 frames of the library: hands cross at 90 degrees, palm middles at most 0.0218 m apart,
  palms 0.074 to 0.096 m above her right shoulder, wrist at least 0.065 m out beyond his left shoulder
  (pulled in below 0.2 m in 73 frames, where she travels away from his left side).

### Tests

Package, `HumanRigTests`:
- `joinedHandsMeetPalmToPalm` rewritten, with the reason in its comment: it used to pin the flat hands
  (wrists 0.03 m apart, fingers.y > 0.8). It now checks the palm middles (0.02 m across, under 0.03 m in
  all), palms opposed, fingers square to the palm and rising, his leaning out and hers in, crossing between
  60 and 110 degrees, curl 0.5 to 1 and thumb above 0 on the holding hands, curl 0 on the back hands, the
  palms 0 to 0.22 m above her shoulder, more than 0.2 m out in the close lesson. The old floor of 0.06 m out
  in every frame is kept as it was.
- `curlBlendsMirrorsAndRisesWithTheArms`, new.
- `embraceHandsReachTheirTargets`, `embraceHandsReachTheirTargetsEveryKind`, `openFiguresHoldTheOpenEmbrace`,
  the forearm and chest checks: unchanged and passing.

App, new file `App/UnitTests/HandHoldTests.swift` (HumanFigureTests.swift and FigureRenderTests.swift were
left alone, the main session had hunks in flight there): `bundledPalmMatchesThePackage`,
`joinedHandsWrapRoundEachOther` (plain and mirrored), `handsOnTheBackStayOpen`, `fingersCloseAsTheArmsRise`,
`holdKeepsTheElbowsDownAndBent`, and `renderJoinedHands` (four close ups, hands-*.png). The measurements go
to hands-log.txt beside the renders.

Falsified, each mutation run, seen to fail, restored:
- F1 `holdCurl` 0: curlBlends fails (curl half way 0.0), 2 issues.
- F2 blend snaps curl and thumb at t 0.5: curlBlends fails on the half way and quarter checks.
- F3 `reflected` drops curl and thumb: curlBlends fails on both mirror checks (same run as F2, different
  lines).
- F4 both leans 0 (hands not crossed): joinedHandsMeetPalmToPalm fails, 2049 issues (lean out, lean in in
  all 1024 frames, crossing range).
- F5 no pull in toward the shoulders: embraceHandsReachTheirTargets and EveryKind fail, follower right
  misses in 53 frames by up to 0.148 m. (Seen before the pull in was written.)
- F6 HumanFigure ignores curl and thumb: joinedHandsWrapRoundEachOther and fingersCloseAsTheArmsRise fail,
  49 issues.
- F7 bend axis reversed (fingers bend backwards): joinedHandsWrapRoundEachOther fails, 16 issues, all on
  "behind the partner's palm".
- F8 every hand curls at least 0.5: handsOnTheBackStayOpen fails, 8 issues. The first version of that test
  compared two poses of the same figure and PASSED under this mutation, so it was rewritten to compare with
  the bind pose.
- F9 palm read from the wrong joint: bundledPalmMatchesThePackage fails for both roles.
- F10 `holdOut` 0.05: holdKeepsTheElbowsDownAndBent fails.
- F11 thumb closure ignored: joinedHandsWrapRoundEachOther fails on the thumb check, 4 issues.

Branch table for the changed code:

| branch | test |
|---|---|
| Arm.curl and thumb in init, reflected, blend | curlBlendsMirrorsAndRisesWithTheArms (F1 to F3) |
| joinedHands crossing and offsets | joinedHandsMeetPalmToPalm (F4), joinedHandsWrapRoundEachOther |
| joinedHands pull in, follower side | embraceHandsReachTheirTargets (F5) |
| joinedHands pull in, leader side | not shown to run: no frame is known to need it |
| `out` fallback when -lRight runs along `toward` | not covered, no library pose has it |
| HumanFigure finger axes and bends | joinedHandsWrapRoundEachOther (F6, F7) |
| HumanFigure thumb root and fold | joinedHandsWrapRoundEachOther thumb check (F11) |
| curl 0 leaves a hand as built | handsOnTheBackStayOpen (F8) |
| rig.palm from the file | bundledPalmMatchesThePackage (F9) |
| guards for a model without finger joints, zero length axes, curl above 1 | not covered, the bundled models never take them |

Runs: DanceGuruKit 150 tests in 18 suites passed, 0 skipped. DanceGuruTests 212 tests in 35 suites, 0
skipped, 1 failure that is not from this work: `FigureRenderTests.dressShowsHerRightLegAndCoversHerLeft`
(the main session's dress test, in flight). All six HandHoldTests pass.

### Renders looked at (figure-renders, in the app's container tmp folder)

- hands-behind-leader.png: the back of his hand with her four darker fingers lying over its top edge
  between his thumb and forefinger, his thumb folded over beside them. Reads as a clasp.
- hands-open-side.png: his fingers wrapped across the back of her hand, in front of her chin from this
  camera; the hands are in fact 0.52 m out from her chest.
- hands-above.png: two closed hands locked together beside her right upper arm. Tight, close to two fists
  pressed together from this angle.
- hands-behind-follower.png: mostly in shadow, her fingers visible round his hand.
- lesson-close-open-side.png, basic8-front.png: the hold out to his left at her chin height, elbows down.
- lesson-close-closed-side.png: the hands on the backs unchanged.

Still wrong or unproven:
- The meshes pass through each other where fingers cross the other hand (0.02 m between the hands' bones
  for hands about 0.025 m thick, and her fingers cross where his thumb root is). Not measured against the
  mesh, only bone positions.
- Both hands close fully, so from above the hold looks like two fists rather than a soft hold.
- Her thumb lies between the two palms, hidden; a real follower's thumb rests round the base of his.
- The leader's elbow is at 76 degrees, sharper than the roughly 90 a teacher would show.
- The hand angles, 0.28 m and 0.10 m are drawing values from the renders, not from a teacher.
- Only the close lesson was looked at close up. Open and V use the same targets but were not rendered close.

Tooling: `scripts/dev/last-test-summary.sh <derived data>` prints the compiler errors and the failed tests
of the last xcodebuild run from the result bundle (xcresulttool cannot run in the sandbox).
