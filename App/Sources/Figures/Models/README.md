# Human figure models

`HumanLeader.usdz` and `HumanFollower.usdz` are built by `scripts/figures/build-human-figures.sh` from the
Quaternius Universal Base Characters pack (CC0). Do not edit them by hand.

## The follower ships undressed

`HumanFollower.usdz` carries BARE body textures (underwear band on the back painted over with skin, nothing
else). Her clothes are not in the file. They are chosen in Settings (DG-67) and painted at runtime:

- Who dresses her: `OutfitPainter` in `App/Sources/Figures/Outfit.swift`, called from `HumanFigure.load` in
  `App/Sources/Figures/HumanFigure.swift`. It paints the chosen dress and shoes over the bare textures using
  `FollowerOutfits.png`, a grey mask with one byte per texel whose bits say which dress cuts and which shoes
  cover that texel.
- Where the mask comes from: `scripts/figures/paint_clothes.swift` writes it during the build. The recipe in
  the painter and the app's `OutfitPainter` must stay the same (see the comments in both).
- Anything else that opens the file (Quick Look, Reality Composer, a tool) shows her undressed. That is
  expected, not a broken export.

## The leader ships dressed

`HumanLeader.usdz` has his shirt, trousers and shoes baked into its textures by `paint_clothes.swift`, so
Quick Look shows him dressed.

## Checking the painter

`scripts/figures/check-paint-clothes.sh` runs the painter on a small synthetic body and samples the chest,
thigh, sleeve, foot and hand texels (DG-39). It does not check this file's real UV layout.
