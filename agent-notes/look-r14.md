# look-r14: screen check of the skirt (DG-154)

## 2026-12-08 Renders and what they show

Renders from FigureRenderTests.lookAtTheSkirt (slit dress, leader hidden, a fill light at the camera, 768 px),
copied to DerivedData/look-r14/ (not tracked): look-skirt-<step>-<beat>-<front|side|otherside>[-nomarks].png.
The 512 px stride renders from slitShowsHerRightThighInAStride, zoomed: DerivedData/look-r14/zoom-*.png.

- The thin light line down the slit in the stride (tango.parada beat 4, front) is NOT a skirt artefact. It is
  light blue, sRGB about (124, 197, 234), the axis mark's colour (Mannequin.axisColour 0.35, 0.75, 0.95): the
  balance axis drawn from her pelvis to the floor (FigureGeometry.axis), seen between her legs through the
  parted slit. Decisive checks: the same line shows in the bare render with no skirt at all; with
  showMarks false it is gone. Main ruled (2026-12-08) this is the teaching overlay working as meant: no fix. Axis colour pixels in the lower half: 82 in parada beat 4 front with marks,
  0 without; 0 in every other view.
- No crack or light line along the shut seam: standing (tango.pause 0) from her right (the 270 degree view,
  the seam faces the camera) the cloth is smooth. Standing, no ring is open (0 rings), stride 6 rings open.
- A small tab sticks out at the front of her leg just below the knee in the standing side views, in the
  classic dress too (look-skirt-classic-tango.pause-0.0-otherside-nomarks.png), so it is not the slit. Likely
  cause: the shin capsule uses the calf radius 0.115 m all round the bone (Skirt.shinProfile), so the front
  of the shin pushes the cloth out like the calf does. Not changed here (body-r14 owns the figure code): DEFER(DG-180).

## Hem in deep knee bends

Measured in the app (HumanFigure's own skirt, the partner pressing as in the app), before the fix:

- tango.parada beat 4: hem ring 0.167 m over the floor, 0.303 m below her higher knee, 0.053 m over her
  higher ankle joint. This is the lowest hem in the whole library, every half beat.
- tango.pause beat 0: 0.322 m over the floor, 0.209 m below her higher knee, 0.252 m over her higher ankle.

The ring dropping 0.155 m with her waist is right (the skirt hangs from the waist). But the hem ring hung
level whatever the legs did, so where a leg pushed the cloth out the cloth stretched: down each column of
vertices, waist to hem, the stride ran 0.745 to 1.069 m against a 0.700 m skirt (53 percent), standing 0.708
to 0.780. Kit, with his legs: parada slit 1.069, giro.right beat 6 1.096, walk 5.95 0.971, pause 0.786.

## Fix: the cloth does not stretch

Skirt.swift: the cloth's length is the longest column over her legs straightened below her hips
(Skirt.cloth); no drawn column is longer. Where one runs out, its point sits that far along the segment, or
gathers at the vertex above where that point would be inside her leg or his; the column's lower vertices
gather there, so the hem rides up where a leg pushes the cloth out. No sourced value changed (hem 0.19 m
below the knee, waist 0.15, slit 0.375 stand).

- Kit after: every column at most the cloth (parada 0.668 to 0.735 with cloth 0.735). Standing the hem
  rises at most 14 mm over the ring, at the front where her bent knees push the cloth; 18 of 36 hem
  vertices stay on the ring. hemHangsLevelBelowTheKnees now bounds that rise (under 0.02 m, a third of the
  hem on the ring) instead of asking for an exactly level ring: the old exact check held only because the
  hem was level by construction.
- clearsHisLegsWhereThereIsRoom judges a gathered vertex at the ring it gathered to; pinned counts the
  gathered copies of a caught vertex. Pinned 34554 equals caught 34554.

## Gates and falsification (2026-12-08)

- Gates were run on HEAD 869b9e0 plus these files; committed as c7790ea on 7159ec8, whose newer commits
  do not touch these files but change steps and the solver, so main's gate on HEAD is still owed.
- Kit on HEAD 869b9e0 plus Skirt.swift and SkirtTests.swift: 316 tests, 0 failed, 0 skipped.
- App on the same plus FigureRenderTests.swift and HumanFigureTests.swift: 287 tests in 40 suites passed,
  none skipped. HumanFigureTests.followerWearsASkirt compared the mesh's lowest point with the last vertex
  (on the seam, now able to ride up); it now compares with the lowest vertex, its point being that the
  mesh was rebuilt.
- App after: parada beat 4 cloth 0.730, columns 0.667 to 0.730; lowest hem point 0.183 m over the floor,
  0.287 below her higher knee, 0.069 over her higher ankle. Standing unchanged at the ring (0.322).
  Stride slit band covered 0.546 (gate < 0.8), classic 0.999 (gate > 0.95); every dress still covers both
  thighs standing (0.98 to 0.99). Partner scene 427 vertices inside his legs, all caught.
- Falsified: with the cap switched off (public init passing cloth nil) kit clothNeverStretches fails 8
  times (parada slit column 0.335 m over its cloth, giro.right 0.358) and app lookAtTheSkirt fails;
  restored, both pass. Interpolating without the clearance check made neverCutsTheLegs fail
  (0.0113 m from a leg at tango.giro.left beat 6.9) and clearsHisLegsWhereThereIsRoom fail, hence the
  gather at the vertex above.
- After renders: DerivedData/look-r14/after/. In the stride front view the cloth over her back leg now
  ends above her left ankle instead of running down the back leg like a trouser leg.

## Coverage gates after the cap (no slit or stride gate touched)

- App stride band, her right leg: slit 0.577 covered before (body-r13), 0.546 after; gate < 0.8 unchanged.
  Classic 0.999 before and after; gate > 0.95 unchanged.
- dressCoversWhatItsCutSays standing: every dress 0.98 to 0.99 on both thighs, as before; gate > 0.8 unchanged.
- Kit slitShowsHerRightThighInAStride 0.486 before and after (it reads the openings, which the cap does not move).
- The one bound changed is hemHangsLevelBelowTheKnees: it asked for an exactly level hem, which held only
  because the ring was level by construction, that is from the stretched cloth. Standing with the cap the
  front rises up to 14 mm over her bent knees (18 of 36 hem points stay on the ring); the test now bounds the
  rise under 0.02 m with a third of the hem on the ring. The hem's drop below the knee (0.196 m, gate 0.13 to
  0.25) is measured at the ring.
