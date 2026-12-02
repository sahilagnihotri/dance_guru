
## DG-33 more steps (worker steps)

Added, one commit each, all reviewed:false, all pass StepValidator and the library wide tests:
- vals.box (beginner, 2 counts of 3 beats): forward, side, close, back, side, close. Leader R L R L R L, follower L R L R L R, side steps to the leader's left then right. Technique outline is the standard waltz box; teacher should confirm the vals is taught this way.
- milonga.walk.syncopa (intermediate, 2 counts): quick quick slow, quick quick slow, ending with a weighted close.
- milonga.traspie.side (intermediate, 2 counts): side, close with weight, side (quick quick slow), then close with weight and hold. Teachers differ on close versus cross behind for the middle step.

Written but NOT committed into the library: tango.walk.syncopa (intermediate, 4 counts, slow, four quicks, slow close). Reason: it adds a sixth intermediate tango id, which breaks SequenceGeneratorTests.intermediateUsesIntermediateSteps (pins the exact id list, outside my owned paths, and the edit was refused). Draft and test body kept in agent-notes/steps-pending/. To land it: copy the JSON to Resources/steps/tango/, add "tango.walk.syncopa" to that pin, add the test body to StepTechniqueTests.swift. It was falsified (rhythm changed, test failed) and passed the validator and generator tests with the pin updated locally.

Left out as not confident of the technique (needs a teacher, not guessed): giro to the right (follower's first foot and the leader's pivot foot differ from a mirror of giro.left), parada, sacada simple, baldosa/box in tango and milonga baldosa (names and patterns vary by school), media luna, resolucion, salida cruzada, vals ocho. Constraint noted: the validator requires every step to start with leader weight on left and end collected in the same shape, so a figure that starts on the other foot cannot be expressed.

Tests (filtered run of step, validator, generator and solver suites): 59 passed, 0 failed, 0 skipped. Falsified: vals.box (leader back step turned into forward: failed), milonga.walk.syncopa (rhythm changed: failed), milonga.traspie.side (first side step given a forward component: failed), tango.walk.syncopa (rhythm changed: failed). Each restored and passing. Earlier full package runs were red from other workers' uncommitted work (HumanRigTests.backArmsWrapRoundThePartner, then the new CouplePoseSolverTests.bodyVelocityIsContinuous); the last filtered run including the solver suite was green.

Update: tango.walk.syncopa landed after main approved the one line pin edit in SequenceGeneratorTests (same commit as the step, so no red commit). Draft folder removed. Filtered run 53 passed, 0 failed, 0 skipped.
