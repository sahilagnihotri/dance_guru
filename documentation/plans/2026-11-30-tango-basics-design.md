# Project 1: Tango basics, design

> **Status:** DRAFT, awaiting Sahil's approval. Roadmap: `2026-11-30-dance-guru-roadmap.md`.

## Intent

Sahil is learning tango and wants to understand two things they cannot get from a class alone: what the music is doing (where the beat is, which beats are strong, where a phrase starts and ends) and which steps fit it. Project 1 is the foundation the camera instructor (project 2) is built on. It gives the app a correct step library, a clear way to show steps, and a beat tracker that works on real tango music through the microphone.

Success looks like this: Sahil puts on a tango at home, opens the app, it finds the beat within a few seconds, and it shows a sequence for their level that they can follow, counted out, with their own role highlighted. They can slow it down, loop a hard part, look at the footprints on the floor, and save the result as a video.

## Goals

1. A step library for Tango (with Milonga and Vals as sub-styles), at three levels: Beginner, Intermediate, Advanced.
2. Every step shown as two animated 3D figures, leader and follower, from above and from the side, with foot placement and weight changes timed to the counts.
3. More than just the figures (Sahil asked for "both figure animation and a bit more"):
   - **Footprint map.** A top-down floor diagram of numbered footprints, left and right in different colours, with a dot showing where the weight is on each count.
   - **Count bar.** Counts 1 to 8 under the animation, the current count lit, strong beats marked, and slow and quick timing written as S and Q.
   - **Playback controls.** Speed 0.25x to 1x, loop any range of counts, mirror, free camera orbit, and a "my view" camera from the selected dancer's point of view.
   - **Body cues.** An arrow for torso direction (dissociation) and a marker for the axis, so the animation teaches the body, not only the feet.
   - **Counting aids.** A spoken count ("one, two, three...") and a haptic tap on each strong beat. iOS only plays haptics while the app is in the foreground, so practice mode keeps the screen awake (it disables auto-lock) while counting. The spoken count also keeps working with the screen locked. A tap on the Apple Watch is the later answer for a phone in a pocket.
   - **AR floor mode.** The footprints placed life-size on Sahil's real floor through the camera (ARKit), so they can walk them. This is the last goal of project 1 and the first to cut if time runs short.
4. Leader or follower mode, chosen at first launch and changeable in settings. It highlights your figure, phrases every instruction for your role, and sets the "my view" camera.
5. Mic beat detection: tempo, beat positions, the downbeat (count 1) and the phrase start, live, on the device. Counts, bars and phrases are defined in "Musical time" below.
6. Generated practice sequences: from the detected beat and the chosen level and style, the app builds a sequence of steps that fills whole phrases and plays it in time with the music.
7. Built-in practice rhythms: a generated tango, milonga and vals rhythm at a chosen tempo, so practice works without any music and without licensing questions.
8. Save a practice session as a video (the animation with the captured music audio), kept in the app with "Save to Photos".
9. Progress and settings sync between Sahil's devices through CloudKit's private database.

## Non-goals for project 1

- Camera feedback on the user's own dancing (project 2).
- Events (project 3) and anything social (project 4).
- Bachata and Salsa content. The data model supports other dances, but no content ships.
- A bundled library of commercial tango recordings.
- iPad, Mac and Android builds.

## Anti-goals (would make it a failure even if it works)

- **Teaching wrong technique.** A wrong step drilled with a beautiful animation is worse than no app. Step content is reviewed by a qualified tango teacher before it ships (see Risks).
- **A pretty toy.** An animation that cannot be slowed, looped and counted does not teach.
- **Sending audio or video off the phone.** Beat detection runs on the device. Nothing recorded is uploaded.
- **Needing the network to practise.** Everything in project 1 works offline. CloudKit sync is a bonus.

## Constraints

- Native SwiftUI, iPhone only, built with Xcode on Sahil's Mac.
- Backend is CloudKit only (Sahil's decision). No server of our own.
- Apple Developer Program membership is required for CloudKit and TestFlight.
- No GPL, AGPL or non-commercial licensed code or models, because the app may go to the App Store. This rules out aubio and Essentia, and the pretrained madmom models (licensed for non-commercial use). The licences must be checked again before any third-party audio library is adopted.
- Music from Apple Music or Spotify can only be heard through the microphone. DRM prevents the app from reading it.

## Approaches considered

**Platform.** Native SwiftUI was chosen. Flutter and React Native were dropped because real-time audio, ARKit, RealityKit and (in project 2) Vision and Foundation Models are all native Apple frameworks, and a cross-platform layer would make the hardest parts harder.

**Step content.** Chosen: steps described as data and hand-authored. Each step is a list of counts. Each count gives, for both leader and follower, where each foot is on the floor, which foot carries the weight, the torso direction, and the timing (S or Q). Code turns this into 3D motion with inverse kinematics. It is precise, easy to review and easy to grow. Rejected: copying motion from dance videos with pose estimation. It needs footage we have the rights to, the result is noisy, and it is hard to correct one foot on one count.

**Backend.** CloudKit, as decided by Sahil. Supabase was considered: the hosted free plan pauses a project after a week of inactivity, so it would need the paid plan or self-hosting on Sahil's servers, with backups, updates and security to maintain. CloudKit needs none of that, and project 1 only needs private sync.

**Beat detection.** Chosen: our own tracker in Swift using Accelerate (onset strength, then tempo by autocorrelation, then beat and downbeat tracking), plus tap-to-correct. Rejected: aubio and Essentia (GPL and AGPL), madmom models (non-commercial licence). A small Core ML beat model trained on our own annotated data is a later option if the DSP tracker is not accurate enough on tango.

## The parts decided

### Musical time (Claude's call, from the design review)

Everything (schema, count bar, tracker, generator) uses one definition, set per style:

| Style | Meter | Beats the tracker reports | One "count" (a slow step) | Strong beats | Phrase |
|-------|-------|--------------------------|---------------------------|--------------|--------|
| Tango | 4/4 | every beat | 2 beats (half a bar) | 1 and 3 of the bar | 4 bars = 8 counts |
| Milonga | 2/4 | every beat | 1 bar (2 beats); walking on every beat is quick steps | 1 of the bar | 8 bars = 8 counts |
| Vals | 3/4 | every beat | 1 bar (3 beats) | 1 of the bar | 8 bars = 8 counts |

- A slow step (S) takes one count. A quick step (Q) takes half a count, so a QQ pair fills one count ("3 and"). In milonga a traspié puts three weight changes into two beats.
- The count bar always shows 8 counts, with the beats of each count drawn underneath, so the user sees both the steps and the music.
- In the schema, each movement has a start and a duration measured in **beats**, not a count number. Counts are worked out from the style's table, so the same format works for all three styles and later for Bachata and Salsa.
- "Phrase" here means the usual four-bar tango phrase, which matches the 8-count teaching unit. Phrase detection in the tracker is a best guess that the user can nudge by tapping the start of a phrase. It is tested against labelled phrase starts in the test set.

### Step data format

One JSON file per step, bundled with the app, validated by a schema and by tests. Sketch:

```json
{
  "id": "tango.basic8",
  "dance": "tango",
  "style": "tango",
  "level": "beginner",
  "name": "Basic 8 (salida básica)",
  "embrace": "close",
  "movements": [
    {
      "start_beat": 0,
      "beats": 2,
      "leader":   { "left": { "pos": [0.0, 0.0], "angle": 0 }, "right": { "pos": [0.0, -0.35], "angle": 0 },
                    "weight": "right", "torso": 0, "pivot": 0 },
      "follower": { "left": { "pos": [0.0, 0.70], "angle": 180 }, "right": { "pos": [0.0, 0.35], "angle": 180 },
                    "weight": "left", "torso": 180, "pivot": 0 },
      "cue": { "leader": "Step back with your right foot.", "follower": "Step forward with your left foot." }
    }
  ],
  "teaching_notes": ["Many teachers skip the back step on count 1."]
}
```

Positions are in metres on the floor, in a shared coordinate frame for the couple. Each foot has an angle so pivots (ochos, giros) can be shown. `embrace` is open or close. The numbers above illustrate the format only and are not authored content.

The schema has a version number. Moves where the free leg travels through the air (boleos, ganchos) need a leg path field that is not designed yet. That field is added with the Advanced level, after the first release (see Release 1 scope).

### Release 1 scope (Claude's call, cheap to reverse)

- Release 1 ships **Beginner and Intermediate** content. Advanced exists in the app as a level and its content follows in a later update, because it needs the leg path extension and the most teacher review.
- Changed 2026-12-05 (Sahil, DG-160): advanced figures may ship in release 1 once they pass every suite. That covers ballroom figures such as the five step now; Argentine advanced figures that need the leg path (boleos, ganchos) still wait for that extension.
- Release 1 goes to **TestFlight for Sahil only**, in English. App Store polish (privacy text, Norwegian, accessibility audit) comes before any public release.

### Curriculum for the first release

| Level | Tango | Milonga | Vals |
|-------|-------|---------|------|
| Beginner | posture and embrace (open and close), axis and weight changes, walking in parallel and crossed system, basic 8, cruzada, rock step (cadencia) | walking on every beat (milonga lisa) | walking on count 1, weight changes in 3 |
| Intermediate | forward and back ochos, giro to the left, sandwichito | traspié (double time) | turning with vals timing |
| Advanced (after release 1) | sacadas, ganchos (simple), boleos (lineal) | traspié combinations | traspié in vals |

This table is a starting proposal. The final list and the content of every step are checked with a tango teacher.

### Screens

```
┌──────────────────────────────┐
│ Tango ▾  Beginner ▾   Leader │  style, level, role
├──────────────────────────────┤
│                              │
│   [ 3D couple, leader lit ]  │  drag to orbit
│                              │
├──────────────────────────────┤
│  ◐ footprint map (toggle)    │
├──────────────────────────────┤
│ 1  2  3  4  5  6  7  8       │  count bar, strong beats bold
│ S  S  Q  Q  S  S  S  S       │
├──────────────────────────────┤
│ ◀◀  ▶  ▶▶  0.5x  ⟲ 3..5 ⇋  👁 │  speed, loop, mirror, my view
└──────────────────────────────┘
```

Main tabs: **Learn** (the curriculum, one step at a time, with the screen above), **Practice** (listen through the mic or pick a built-in rhythm, then follow a generated sequence), **Library** (saved videos), **Settings** (role, level, counting aids, sync).

### Practice flow

1. Pick the style (Tango, Milonga, Vals) and level, or keep the defaults.
2. Choose "Listen" (microphone) or "Built-in rhythm" (choose a tempo). Listen mode needs the music to come out of a speaker: a separate speaker, or the same iPhone's speaker. With headphones the mic hears nothing, so the app suggests the built-in rhythm instead. The audio session turns off voice processing (echo cancellation would remove the music). While listening, the spoken count is off by default so it does not confuse the tracker, and the haptic tap is used instead. Saved videos carry the audio the mic captured.
3. The app shows the beat lighting up and the detected tempo. If it is wrong, the user taps along for a few beats to correct it.
4. The app generates a sequence that fills whole phrases and starts it on the next phrase start. A phrase ending gets a pause or a step that resolves.
5. The user follows along. A record button captures the session.
6. The session is saved to Library, with "Save to Photos".

### Sequence generation rules

- Only steps at or below the chosen level, and only for the chosen style.
- Each step declares its length in counts, its start and end weight foot for each role, and where the couple ends up. The next step must start with the weight where the last one left it.
- Sequences fill whole 8-count phrases. Longer steps and pauses are placed so phrases end on a resolved position.
- Beginners get a lot of walking and repeats of the step being learned. Higher levels get more variety.
- The generator is deterministic for a given seed, so tests can pin its output.

### Data and sync

SwiftData with CloudKit sync in the private database: role, level, which steps were viewed and practised, and saved session metadata. Video files stay on the device and are not synced in project 1 (they would use iCloud storage quickly).

## Risks and open questions

1. **Step correctness.** Neither Sahil nor Claude is a tango teacher. Every authored step needs review by one before release. Claude drafts the step JSON. The teacher reviews rendered videos of each step (leader and follower view) in a TestFlight build, not the JSON. Sahil's Oslo teacher is the obvious reviewer (open question below).
2. **Beat tracking on tango is hard.** Tango has little percussion. The beat comes from the bandoneón, piano and bass marcato, and orchestras change tempo inside a song. A tracker tuned on pop music will fail. Mitigation: tap-to-correct, built-in rhythms, and a test set to measure accuracy. The app includes a hidden "annotate" screen where Sahil taps along to a recording, which writes the beat, downbeat and phrase labels. The target set is 10 tango, 5 milonga and 5 vals recordings. Shipping does not wait for the tracker: tap-to-correct plus the built-in rhythms is an acceptable release 1, and the tracker's measured accuracy is reported, not hidden.
3. **Two-figure animation from foot data.** Turning foot positions and weight into natural motion for two bodies in an embrace is the biggest technical unknown. The first milestone is a throwaway spike: two figures doing the basic 8 from a hand-written JSON file, judged by eye.
4. **Haptics while dancing.** Haptics need the app in the foreground (handled by keeping the screen awake), and the vibration may still be too weak to feel in a pocket. An Apple Watch tap is the later answer.
5. **Project 2 hardware.** Foundation Models needs an iPhone that supports Apple Intelligence, not only iOS 26. Project 2's design must check Sahil's phone and plan a fallback (template text) for others.

## Left to the builder

- The Xcode project layout. A suggestion: put the step model, beat tracker and sequence generator in a Swift package (`DanceGuruKit`) so they test with `swift test` without a simulator, and keep the app target thin.
- The minimum iOS version (iOS 26 or later, so project 2 can use Foundation Models).
- How the figures look (stylised mannequins rather than stick figures is the proposal), and the RealityKit versus SceneKit choice.
- How session videos are rendered (in-app screen recording or rendering frames offline).
- How the spoken count is produced (recorded audio or speech synthesis).

## Testing

- Step data: schema validation plus rules checked in code for every step (weight never on a foot that is in the air, leader and follower movements cover the same beats, durations fit the style's meter, positions stay within a sensible step length).
- Beat tracker: accuracy measured against an annotated set of tango, milonga and vals recordings, using the standard F-measure for beat tracking. The pass bar is set after the first measurement.
- Sequence generator: property tests (weight continuity, whole phrases, level limits) over many seeds.
- UI: an end-to-end test of the practice flow on the simulator using the built-in rhythm.
