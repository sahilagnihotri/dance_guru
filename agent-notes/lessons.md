## lessons worker 2026-12-01

Steps are generated from a small script (kept outside the repo) and checked by `swift test --package-path Packages/DanceGuruKit`. No test pins the number or ids of bundled steps, so no test file needed editing. All steps are `reviewed: false`.

Validator facts that shaped the authoring: every step starts with leader weight on left and follower weight on right, must end in that exact shape relative to the leader's centre, and a foot carrying weight cannot move during a movement. That means a leader cannot step TO THE LEFT first (see tango.side).

### tango.weightchange (beginner, 2 counts)
- Two in-place weight changes, 2 beats each: leader left to right to left, follower right to left to right. Feet never move.
- Falsified: set the last leader weight to right. `bundledStepsHaveNoIssues` failed (plus 10 generator and solver tests that build sequences from the library), restored, 82 tests pass, 0 skipped.
