# content-r11 notes

## content-r11 2026-12-05

### DG-123 (1) release 1 advanced rule

`BundledStepsTests.noAdvancedContentInReleaseOne` replaced by `advancedContentOnlyInDancesThatNeedNoLegPath`: every
bundled step at level advanced must belong to a dance in `dancesWithAdvancedContent`, which is `[.ballroom]`.
Why this shape: the design doc line (Release 1 scope, changed 2026-12-05 by Sahil, DG-160) says advanced figures
ship once they pass every suite, and Argentine advanced figures that need the leg path still wait. The schema has
no leg path field, so "needs the leg path" cannot be read off a step; the dance is the line the doc draws (ballroom
advanced needs none, Argentine advanced is boleos and ganchos). "Passes every suite" is the suite itself, so the
test adds nothing for it.

Falsified on a clean export of 20d0965 plus the test: tango.sacada set to advanced in the export, the test fails
(1 issue, "tango.sacada is advanced in .tango"); restored, 5 of 5 BundledStepsTests pass. Full kit suite on the
export: 270 tests, 0 failed, 0 skipped, 128 known issues (baseline).
