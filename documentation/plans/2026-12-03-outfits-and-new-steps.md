# Outfit choices and new steps

Date: 2026-12-03. Closes DG-67 and part of DG-65. Research: `documentation/research/2026-12-03-new-steps-research.json`.

## Part A: outfit choices in Settings (DG-67), worker `outfits`

Sahil asked for a few dresses and tango shoes to pick from, and to keep the earlier dress as one of them.

- Dresses, at least: **Classic** (the dress before the slit, paint parameters as in 96474b9), **Slit** (current, high slit on her right leg, 95d9a0d), **Open back** (slit plus bare upper back, where his right hand rests), **Black velvet** or another colour of the slit cut. Argentine tango guide pasted by Sahil: fitted stretch jersey, lace or velvet, high side or back slits, open smooth backs.
- Shoes, at least: **Tango sandal** (open toe, ankle strap, skin between straps) and **Closed court shoe**. Painted only; a real heel is DG-69.
- How: do NOT ship one 7 MB usdz per outfit. `scripts/figures/paint_clothes.swift` paints a variant of the follower base colour texture per outfit (PNG, small) into the app bundle; `HumanFigure` swaps the base colour texture on her material at load time. The current usdz keeps working as the default.
- Settings: a Dress picker and a Shoes picker in `SettingsView`, stored with the other settings, applied live in `CoupleView`.
- Tests: a render check per dress (the slit check pattern in `FigureRenderTests`), a settings round trip test, and one UI test that changes the dress. Falsify each.

## Part B: new Argentine steps (DG-65)

Rules every step must meet are in the research file under `scout`. Common start: leader weight left, follower weight right, follower 0.35 m ahead. Every figure must pass `BundledStepsTests`, `LegClearanceTests` (0.06 m) and the reachability tests. Levels: beginner or intermediate.

- Worker `steps-turns` owns `scripts/content/author_steps.py` and the new files it writes: giro to the right (8 steps, add a direction to `giro()`, parameterise `GiroAxisTests`), media luna, ocho milonguero, salida cruzada, baldosa, tango traspie, milonga traspie variants.
- Worker `steps-sacada` owns a new `scripts/content/author_steps_sacada.py` and the files it writes: parada with pasada, sacada (staggered, close embrace), sanguchito (his right foot first, 0.10 to 0.12 m from her foot).
- Deferred: gancho needs engine work (DG-70); ballroom tango is its own style (DG-66).

## Part C: choose what to dance on the screen, not in Settings (DG-71), worker `picker`

Sahil, 2026-12-03: level should be chosen in the UI rather than in Settings, and ballroom tango is its own style. Assumed design (cheap to reverse):

- Learn and Practice each show one header at the top: **Dance** (Argentine tango, Ballroom), **Style** (Tango, Milonga, Vals; ballroom has Tango only, so its style row hides) and, on Practice, **Level** (Beginner, Intermediate). Built from `Dance.allCases`, `Dance.styles` and the `displayName`s added in 408a16b, so a new style appears without app changes.
- Learn shows every level, grouped (7bb1b68), so it needs no level picker. Practice uses the level to build its sequence, so the level picker lives there.
- The choice is still stored in `UserSettings` (style, level), so it is remembered between launches and both screens agree. Dance is derived from the style.
- Settings keeps Role, Figures, outfits and counting aids. Its Level and Style pickers go once the `outfits` worker has finished with `SettingsView.swift`.

Simplified the same day (Sahil: "can be even more simplified"): ONE menu button in the navigation bar, labelled with the current style, listing every style grouped by dance with a checkmark. Practice adds a small level menu beside it. No separate dance row. Any bigger redesign (navigation, a start screen) waits until the features are built: DG-73.

## Part D: ballroom tango as its own dance (DG-66), worker `ballroom`

- `Dance.ballroom` with one style, `Style.ballroomTango` (raw value `ballroom.tango`, display name "Tango"). Meter: 4/4, slow = 2 beats, quick = 1 beat; a figure such as the tango basic (slow slow quick quick slow) is 8 beats. Tempo 31 to 33 bars a minute (124 to 132 bpm). Check the meter rules against sources and record them.
- Figures, under `steps/ballroom/`: tango basic (closed walk plus progressive link), promenade and open fan, corte, progressive rocks and turns.
- Ballroom has its own hold (offset to the right, her head to her left, his right hand on her shoulder blade). For now reuse the close embrace; a ballroom frame is DG-72.
- `allFiguresStartInTheSameShape` becomes per dance: ballroom figures start in their own common shape.
- Built-in rhythm and music library: ballroom tango gets its own staccato pattern; songs are tagged by style as now.
- Two menu items will read "Tango". UI tests must pick by a unique id per style (for example `style.<rawValue>` on each menu item), and `EndToEndUITests` must stop tapping `app.buttons["Tango"]`.
- `StyleNamesTests` checks display names are unique across all styles; make it unique within each dance.
