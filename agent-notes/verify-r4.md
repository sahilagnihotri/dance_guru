# verify-r4: independent check of movement round 4 (2026-12-04)

Checked HEAD 7b3691f (DG-117 heel room) and 5985ff7 (DG-127 side step via). Both are on origin/master:
5985ff7 is under 7b3691f, so the content-r4 note that it is "not pushed" is out of date. Every run was on a clean
`git archive HEAD` export under DerivedData/verify-r4*, never the live tree.

## 1. Full kit suite, clean export of HEAD

`swift test --package-path DerivedData/verify-r4/Packages/DanceGuruKit --scratch-path DerivedData/spm-verify-r4`:
237 passed, 0 failed, 0 skipped, 9 known issues (all ballroomTangoHoldsItsLevel, the 2 cm target, DG-117). Exit 0.
The new tests ran and passed: ballroomGroundingNeverJumps (3.870 deg at beat 32.30, 0.013 m at 32.34, 5546 frames
raised), sideStepKeepsRoomOverTheMargin. This is the first swift test run of the DG-127 test; content-r4 had not run it.

## 2. Falsification (each mutation in its own export)

| Item | Mutation | Result |
|---|---|---|
| DG-117 heel room | ballroom `heelRoom: -25` to 0 (verify-r4-mutA) | ballroomTangoHoldsItsLevel 12 pinned rows over (walks and promenade leader 0.109); ballroomGroundingNeverJumps fails `raised > 100` (0 frames) |
| DG-117 rounding tie | `reach - 1e-6` back to `reach` in `wanted` (verify-r4-mutC) | ballroomGroundingNeverJumps fails `pitch <= 4`: 25 deg at beat 3.07 |
| DG-127 via | side step JSON back to 5985ff7^ (verify-r4-mutB) | sideStepKeepsRoomOverTheMargin fails, 0.072 m at beat 11.55 against 0.082. figureKeepsRoomForTheFootPathChange still passes at 0.072, so the new test is the only guard |

## 3. Measurements

Pelvis range per ballroom figure and role, m, solver / mannequin / human (pelvisRangesMeasured, HEAD):

| figure, role | solver | mannequin | human |
|---|---|---|---|
| walks leader | 0.108 | 0.042 | 0.031 |
| walks follower | 0.097 | 0.083 | 0.091 |
| promenade leader | 0.108 | 0.042 | 0.031 |
| promenade follower | 0.094 | 0.059 | 0.055 |
| side.step follower | 0.098 | 0.060 | 0.058 |
| side.step leader | 0.062 | 0.054 | 0.058 |
| rock.turn follower | 0.098 | 0.059 | 0.051 |
| rock.turn leader | 0.059 | 0.045 | 0.042 |
| ORT follower | 0.068 | 0.041 | 0.042 |
| ORT leader | 0.019 | 0.014 | 0.016 |
| back.corte follower | 0.060 | 0.013 | 0.017 |
| back.corte leader | 0.017 | 0.011 | 0.011 |
| pause | 0 | 0 | 0 |

Matches the motion-r4 table to the mm. Argentine rows: mannequin and human equal the solver figures, so the
Argentine path is untouched. What a dancer sees: the leader's walks and promenade go from an 11 cm bob to 3 to 4
cm, a real improvement. The follower's walks still bob 8 to 9 cm (no room: 9.7 to 10.6), which reads as the old
bob. Only back corte and the ORT leader read as level.

Side step margin, 0.01 beat sampling: 0.0920 m at beat 6.31 (right shin to right shin); without the via 0.0721 at
11.55. The 0.0922 claim holds. Regenerating the seven ballroom JSON files from the export's author script gives
byte identical files.

## 4. Does the heel release look like dance

Probe over every ballroom figure, both roles, 101 samples per movement, mannequin and human, compared with the
same poses grounded with heelRoom 0.

- Foot through the floor: none. Lowest heel or ball point 0.0000 m, 0 frames below 2 mm.
- Both heels up at once (a releve): 0 frames, with and without the room.
- How high: at most 25 deg, the heel 8.0 cm off the floor (0.19 m foot), on the trailing foot late in a stride.
- When: the room starts the trailing heel early. Leader walks, standing left: -2.5 deg at t 0.3 (asked 0),
  -6.2 at t 0.5, then the asked release from there. Reads as a natural roll through the back foot.
- Heel up on a weighted foot (pelvis share over 0.7 and more than 3 deg added): rare and small. Worst human cases:
  walks and promenade follower 8.8 deg extra at share 0.70 (heel 2.9 cm), ORT follower right 15.0 deg against
  10.1 asked at share 0.96 (heel 4.9 cm, mv4 t 0.87; mannequin 13.4 against 7.1 at share 1.00, beat 6.10).
  The ORT case is a back step landing on the ball, so a brief heel up is plausible.
- Flagged, looks wrong: the follower's front foot in her backward walk wobbles. Walks mv1 (2 beats), her
  standing right, human: -1.9 deg at t 0.2, -8.7 at t 0.4, -13.3 at t 0.5 (heel 4.4 cm, share about 0.5), -11.4
  at t 0.6, then +5.3 toes up at t 0.7 and +15 at t 1. Without the room it goes 0, 0, +1.6, +5.3, +15. So the
  front foot of a backward walk rises onto its ball and then rocks back through flat onto its heel, 17 deg in 0.2
  beat. The model's own footwork for that foot is a toe release with the heel down. Same pattern on walks mv5 and
  promenade mv3. The smoothness test passes it (per frame steps under 4 deg).

## 5. DG-127 via puts his left foot through his own right heel

Not covered by any test: no check looks at a dancer's own two feet. Probe, leader, rock turn step 6 (beat 11 to
12), solver ankles, foot centreline from heel (-0.05) to toe (+0.20):
- HEAD: the left foot's instep (0 to 2 cm ahead of its ankle) passes 0.001 m from the right foot's heel end at
  beats 11.46 to 11.49, with the left sole 2.5 cm off the floor. Two feet that close overlap by most of a foot's
  width, at a height inside the standing heel. A dancer would see the free foot pass through the standing heel.
- Without the via (5985ff7^): closest 0.060 m at beat 11.37, sole 2.1 cm up. Close, a brush past the heel.
The via (world +0.05 x from the right ankle) sits on the far side of the standing foot from where the left starts
and ends, so the left swings round behind the right heel. The 0.03 to 0.10 x plateau in content-r4 is flat only
because the figure minimum moved to beat 6.31; it says nothing about the feet. Needs a foot to foot check and a via
on the near side, or a decision that a heel brush is acceptable.

## Issues

- important: DG-127 via sends his left foot through his own right heel (section 5).
- important (look): DG-117 room makes the follower's front foot in a backward walk rise onto its ball then rock
  onto its heel (section 4). Fix idea: no room for a foot whose asked release is a toe release.
- minor: walks follower and side step leader human stay 1 to 2 mm above their neutral clock; walks follower still
  bobs 9 cm.
- note: content-r4 says 5985ff7 is unpushed and its test unrun; both are no longer true.
