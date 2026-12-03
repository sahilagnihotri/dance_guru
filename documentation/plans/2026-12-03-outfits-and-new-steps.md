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
