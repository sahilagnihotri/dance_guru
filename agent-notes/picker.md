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

## Rework to one grouped menu (Sahil's simpler design), 2026-12-03

- `DancePicker` is now a toolbar control (`.topBarTrailing`) on Learn and Practice: one style menu whose
  Picker has one Section per dance (`DanceChoice.sections()` from `Dance.allCases` and `dance.styles`), so
  the current style gets the system checkmark. Label "Argentine tango: Milonga" in a regular width size
  class, just "Milonga" in compact. Accessibility label "Style", value is always the full title.
- Practice adds a level menu (label "Level", value the level name) offering only levels with figures. Both
  Practice menus show only in `.choosing` and `.micDenied` (`PracticeView.canChoose`).
- Removed: Dance row, hidden row logic, dance reset rule and their tests.
- An uncommitted `outfits` edit (Outfit.swift main actor call) broke the app build for a few minutes; I
  waited for it rather than touching it.

Measured:
- DancePickerTests 6 + StepListTests 9: 15 passed, 0 skipped.
- Falsified: run 1 dropped vals from the menu, ignored compact, dropped the lesson filter, broke the level
  fallback and let Practice choose while built in: 5 of 6 failed, each on its own break. Run 2 offered every
  level: levelsOfferedAreThoseWithFigures and lessonsDoNotMakeALevelOffered failed. Restored: 15 passed.
- UI tests updated, not run: values are now "Argentine tango: Tango" style titles, and the Practice test
  checks the menus are absent while dancing and back after Stop. build-for-testing compiles.
