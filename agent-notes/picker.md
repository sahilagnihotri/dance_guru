# picker (DG-71), 2026-12-03

Commit 4f91fc5: shared `DancePicker` header (App/Sources/DancePicker.swift) on Learn and Practice.

- Logic lives in `enum DanceChoice` (plain, unit tested). The view draws compact capsule menus, one row via
  `ViewThatFits`, wrapping to a column on a narrow phone.
- Ids: `steplist.dance`, `steplist.style` on Learn; `practice.dance`, `practice.style`, `practice.level` on
  Practice. Each menu has label = row title, value = current choice.
- Dance row hides today (one dance). Style row hides for a one style dance. Level row only on Practice,
  offering levels with at least one non lesson figure (Beginner, Intermediate today; never Advanced).
- Practice shows the header only in `.choosing` and `.micDenied`; `onChange` of style or level rebuilds
  the PracticeModel. A stored level not offered for a style is clamped to the nearest easier offered one.
- App targets use synced folders, so no xcodegen was needed.

Measured:
- DancePickerTests 7 + StepListTests 9: 16 passed, 0 skipped.
- Falsified: run 1 broke styles(of:), shows(), the lesson filter, level fallback, the dance reset rule and
  showsPicker together: 6 of 7 tests failed, each on its own break. levelsOfferedAreThoseWithFigures held
  (real lessons sit at levels that already have figures), so run 2 offered every level: it and
  lessonsDoNotMakeALevelOffered failed. Restored: 16 passed.
- UI tests written, not run: LearnScreenUITests.testPickingMilongaOnLearnListsTheTraspie,
  PracticeUITests.testChangingTheLevelOnPractice. build-for-testing compiles them.

Left for after `outfits` finishes SettingsView.swift:
- Delete the Level and Style pickers (`settings.level`, `settings.style`) from SettingsView.
- EndToEndUITests uses `choose(..., in: "settings.style")` and `"settings.level"`; switch it to
  `practice.style` / `practice.level` on the Practice tab (menu chips: check `.value`, not `.label`).
