# outfits (DG-67): dress and shoe pickers for the follower

Measured on 2026-12-03, device 00006050-001A61DA1151401C.

## How it is built
- HumanFollower.usdz now holds BARE body textures. The follower's outfit is painted at runtime from
  App/Sources/Figures/Models/FollowerOutfits.png, a one byte per texel grey mask of about 32 KB. Bits:
  body 1, classic 2, slit 4, open back 8, sandal 16, court 32. Written by scripts/figures/paint_clothes.swift.
- The usdz is useless without the runtime painter: loaded bare, she has no dress. HumanFigure.wear paints
  at load, and CoupleView repaints on a change of the AppStorage keys follower.dress and follower.shoes.
- The body textures are shared by every instance, so the outfit is global, which matches a single setting.
- The setting is kept in AppStorage, not UserSettings, because UserSettings is in Packages/DanceGuruStore,
  which this worker does not own. It does not sync through iCloud as UserSettings does.

## Offscreen render findings
- The sky renders transparent (0,0,0,0) and the floor (32,32,32,255), so a pixel diff must include alpha.
- The scene's only light is a directional light from (1.5,4,2) with no image based light: from behind she
  renders nearly black. The render test adds a fill light at the camera. The app may show the same dark back.
- Coverage is cloth against the same pose painted bare. Her pixels differ from the empty scene by more than 4
  in some channel, and cloth differs from bare by more than 12.
- Bands measured on her own extent: thighs 0.55 to 0.68, upper back 0.30 to 0.40 (columns 0.35 to 0.65 of
  each row's own span), feet 0.95 to 1.0 at 30 degrees.

## Measurements (green run, Test-DanceGuru-2026.12.03_07-08-22)
| Dress | Right thigh | Left thigh | Upper back | Cloth colour |
|---|---|---|---|---|
| classic | 0.957 | 0.990 | 1.0 | (127,49,53) |
| slit | 0.161 | 0.994 | 1.0 | (137,45,50) |
| open back | 0.161 | 0.994 | 0.0 | (137,45,50) |
| black velvet | 0.166 | 0.995 | 1.0 | (38,36,37) |

Feet covered: court shoe 0.956, tango sandal 0.507 (675 pixels).
OutfitTests plus FigureRenderTests: 26 tests, 0 failed, 0 skipped.

## Falsifications
- Round A (OutfitTests): the shoes key read as "follower.shoe" in Outfit(defaults:), and paint also covering
  body texels. settingsRoundTrip and paintTouchesOnlyTheCut failed; bundledMaskHasEveryCut passed as the control.
- Round B (both suites): classic painted the slit cut, slit the classic cut, open back the slit cut, black velvet
  red, and the sandal bit set to the court bit. Each dress case failed on its own expectation (classic right > 0.8,
  slit right < 0.5, open back upper back < 0.3, velvet colour < 50), sandalShowsSkinAndCourtShoeCovers failed
  on sandal < court - 0.2, bundledMaskHasEveryCut on sandal < court, and the DG-63 test
  dressShowsHerRightLegAndCoversHerLeft failed too, so it still guards the slit through the runtime painter.
- Restored: 26 passed.
- The UI test OutfitSettingUITests was built (build-for-testing) but not run, by instruction.

## By eye
Contact sheets of all eight dress renders and both shoes: classic is a tube dress to above the knee, slit and
black velvet show her right leg from the hip, open back is bare from the shoulder blades to the waist with
straps, the sandal shows the toes and instep between a T strap and ankle strap, the court shoe covers the foot.
