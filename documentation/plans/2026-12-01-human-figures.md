# Human looking figures

Asked by Sahil on 2026-12-01: "can we generate some human looking videos as well?", looking at the orange and grey mannequins on the Learn screen.

## Decision: a rigged human model driven by the pose solver, not generated video

`CouplePoseSolver` is the source of truth for every frame. It places the feet exactly where the step file says, on the count, at any speed, mirrored or not, for either role, from four cameras. A generated video (Sora, Veo, Runway and similar) cannot do any of that. It does not follow counts or exact foot placement, it cannot switch role or camera, and every step would need a new clip that a teacher checks frame by frame. So the figures stay 3D and get a human body. The practice videos in the Library are screen recordings, so they show the human figures too once this lands.

Filmed clips of a real teacher are the other honest route to "human". They fit later, alongside the teacher review (DG-4), as an extra "watch a teacher" clip per step, not as a replacement for the 3D view.

## Asset

Recommended: Quaternius "Universal Base Characters" ([itch.io](https://quaternius.itch.io/universal-base-characters), [quaternius.com](https://quaternius.com/packs/universalbasecharacters.html)). It is CC0, has male and female "Regular" proportion models with a humanoid rig, ships glTF and FBX, and is about 13k triangles. The Standard pack is name your own price on itch.io. CC0 meets the plan's "no GPL, AGPL or non-commercial models" rule.

Alternatives checked:
- MakeHuman exports are CC0 according to its FAQ. It needs the MakeHuman desktop app or Blender, and neither is on this Mac.
- Mixamo characters are royalty free in apps, but the raw files must not be redistributed. Only engine-converted assets are generally accepted, and Adobe's terms are not explicit, so it is avoided.

Conversion: RealityKit loads USDZ, not glTF. Apple's Reality Converter app (free, GUI) turns the glTF into USDZ. The old `usdzconvert` command line tool is discontinued and is not installed here.

Sahil's part (DG-26): download the pack (it is his licence decision, and itch.io downloads go through a browser), open the Regular male and female glTF in Reality Converter, export `HumanLeader.usdz` and `HumanFollower.usdz` into `App/Resources/Figures/`.

## Design

- **DanceGuruKit `HumanRetarget`** (pure, tested with `swift test`):
  - Input: a solved `BodyPose`, plus the rig's rest bone lengths and rest directions.
  - Output: local joint rotations for Hips (position and yaw), Spine (torso yaw, for dissociation), UpperLeg, LowerLeg and Foot on each side.
  - Each leg bone is the rotation that takes its rest direction onto the solver's hip to knee or knee to ankle segment, with the twist set so the knee points where the solver bent it. The foot yaw comes from the solver's foot yaw.
  - Arms: a fixed close embrace per role (the leader's right arm around the follower's back and left hand holding the follower's right hand; the follower mirrored), applied as rest offsets.
- **App `HumanFigure`**: loads the USDZ and maps the humanoid joint names to `ModelEntity.jointTransforms`, which it sets every frame from `HumanRetarget`. It has the same interface as `Mannequin`, so `CoupleView` can hold either.
- **Fallback and choice**: with no USDZ bundled, the mannequins show as today. Settings gains "Figures: Human or Mannequin", because the mannequin's torso arrow and axis line are teaching marks. On human figures, those marks are drawn as overlays.
- **Colour**: the viewer's own role gets a warm outfit tint and the partner a neutral one, as now.

## Built so far (2026-12-01)

- `HumanRetarget.solve` in DanceGuruKit returns world orientations for hips, chest, thighs, shins and feet against a canonical rest pose (facing -z, bones hanging -y). `HumanFigure` composes each joint's rest rotation from the model on top and converts world to local by walking the parent chain.
- **Mirroring:** `FigureGeometry.mirrored` keeps the foot names, so the mannequin's "left" hip ends up on the figure's right. A rigged body cannot do that: the pelvis would face backwards and the legs would cross. `HumanFigure` must use `HumanRetarget.mirrored`, which also swaps left and right. That is a true mirror image, as in a studio mirror.
- **Knee twist:** the solver always bends the knee over the toes, so on solver poses "face the bend" and "face the toes" give the same answer. `kneeFollowsTheBendNotTheToes` uses a turned out foot to tell them apart.
- Arms are not done yet. They wait for the model, because the embrace offsets depend on its rest pose.

## Tests

- **Forward kinematics check:** apply the retargeted rotations to the rest skeleton. Each knee and ankle must land within 1 cm of the solver's joint, and the foot must point within 2 degrees of the solver's yaw. Run it for every bundled step at 32 sample beats, for both roles, mirrored and not. Falsify by dropping the twist and by swapping left and right.
- **Host test** (like `ScreenHostTests`): Learn opens with the human figures on My Mac and on the simulator.
- **UI test:** the Settings toggle switches the figures.

## Open

- Which asset (DG-26, Sahil). Work proceeds on Quaternius Regular male and female as the assumption; only `HumanFigure`'s joint name map depends on it.
- Hands, faces and clothes stay whatever the pack provides; tango shoes and outfits are later polish.
