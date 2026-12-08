## solver-r14 2026-12-08

### Item 0: the floor level blind spot in OwnFeetClearanceTests (DG-138, T7)

`worstDrawn` measured a free foot only while it was lifted more than 0.002 m (`onFloor`) and the other foot down.
A foot sliding on the floor, and the low ends of every step, were never measured.

Probe (clean export of c9127d0, probe kept at DerivedData/solver-r14-floorprobe.swift): every movement of every
bundled step, both roles, every 0.01 beat, on the figure as drawn (as the test draws it), samples where BOTH lifts are
0.002 m or less, the movement's moving foot (its first pose's free foot) into the standing foot by the test's depth.
- 564 movements have floor samples; 18 go in deeper than 0, 17 of them mid movement (lift 0.000 to 0.002):
  ORT leader 0 0.014, leader 1 0.015; promenade leader 0 0.018, leader 1 0.023, follower 0 0.024, follower 1 0.014;
  giro.left follower 0 0.010; media.luna follower 0 0.007; parada follower 4 0.002, follower 5 0.029;
  sanguchito leader 3 0.023, leader 4 0.015, follower 0 0.029, follower 1 0.032; vals.turn follower 1 0.002,
  3 0.004, 5 0.003, 7 0.003. The next deepest is 0.004 m clear.
- All 18 are held in throughToday already, so on HEAD the blind spot hides no interpenetration outside the table.
- It would hide it once a held row's lifted samples come clear while its floor samples still go in (a T7 floor
  slide is exactly that case). Reported to main before any floor slide is counted.

Test fix (no threshold, no row fitted): where both feet are on the floor, the movement's moving foot is measured into
the other by the same depth rule (gap at or above 0).

Gate, clean export of c9127d0 with the fix (DerivedData/solver-r14-0): 315 tests, 0 failures, 0 skipped, 93 known
issues; "OWN-FEET-3D 564 movements, 73 held; closest clear 0.001 m outside at tango.baldosa leader 2 beat 5.37"
(462 movements measured before, now 564: the 102 more have only floor samples, all clear).
Falsified with a floor slide everywhere (the solver's lift multiplied by 0, export DerivedData/solver-r14-0f):
- HEAD's test: "OWN-FEET-3D 0 movements", it measures nothing; it failed only on its subset check (no row seen).
- the fixed test: 564 movements measured, all 73 held rows found 0.020 to 0.039 m in at sole 0.000 m, nothing else
  in (closest clear 0.001 m, side.step leader 4).
