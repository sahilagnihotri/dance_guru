# research-licence

## 2026-12-04: DG-132 and DG-133 rulings (round 9 research, read only)

### DG-132: per excerpt Ballroom accent rows in the public repo

What the repo holds: Packages/DanceGuruAudio/Tests/DanceGuruAudioTests/BallroomTangoMeasuredAccents.swift,
86 rows of (excerpt file stem, four normalised onset means). No audio, no beat times. Names are used
only by `theCommittedDataIsTheWholeTangoClass` (count and uniqueness) and by the generator
(BallroomDatasetEvaluation.swift line 159, scripts/audio/update-ballroom-accents.sh) so a refresh diffs
row by row. `phaseHits` needs the per excerpt rows, so an aggregates only file would drop
`theShippedTemplateFindsBeatOneOnRealTango` and `aNearFlatTemplateOfTheSameShapeDecidesTheSame` (the
DG-92 pin on real recordings).

Sources checked 2026-12-04:
- CPJKU/BallroomAnnotations: `GET api.github.com/repos/CPJKU/BallroomAnnotations` gives `license: None`,
  last push 2023-09-06; `/license` answers `"message": "Not Found"`. Same as DG-110 (agent-notes/audio-b.md).
- MTG contest page node5.html timed out again (30 s). A search snippet of the contest site reads: "if you
  want to refer to this contest in a publication, or use the data provided on these web pages, please
  cite the related article". A citation request, not a licence.
- Extended Ballroom paper (Marchand and Peeters 2016): the source tracks "are not sold anymore by the
  website", and they "can't distribute the raw audio ... (for storage capacity and copyright reasons)".
- Feist v. Rural, 499 U.S. 340 (Cornell LII): "That there can be no valid copyright in facts is
  universally understood." and "the copyright in a factual compilation is thin. Notwithstanding a valid
  copyright, a subsequent compiler remains free to use the facts contained in another's publication".
- EU Database Directive 96/9/EC: the official text could not be fetched (EUR-Lex returned nothing). The
  sui generis right is against extracting or re-utilising a substantial part of a database's contents.
  The rows contain none of the annotation contents (no beat times); they are our own measurements of
  our own onset envelope sampled at those beats. Not verified against the article text.

Ruling: KEEP the rows as they are, names included, with the existing citation comment. Medium confidence.
Reasons: the numbers are facts we measured, not a copy of the audio or of the annotations; the names are
the dataset's own public file stems, already printed in the CPJKU repo (every .beats file is named the
same) and in loader indexes such as mirdata; anonymising them removes no legal exposure that can be
pointed to but breaks the per excerpt refresh diff. Aggregates only is rejected: it deletes two DG-92 tests.
Fallback if a rights holder ever objects (cheap, about 2 lines): change the generator line to emit
`("tango-\(i)", ...)` with the sorted index, rerun scripts/audio/update-ballroom-accents.sh; all four
tests keep passing because they never read the name text. Not legal advice; no lawyer consulted.

### DG-133: CloudKit production schema for UserSettings.followerDress and followerShoes

Facts from the repo: container `iCloud.se.agnihotri.danceguru` (App/DanceGuru.entitlements), SwiftData
`ModelConfiguration(schema:, cloudKitDatabase: .private(...))` over UserSettings, StepProgress,
SavedSession, SavedSong (DanceGuruStore UserProgress.swift:83). No `initializeCloudKitSchema` call
anywhere, so the development schema only has fields a signed in debug build has actually saved. DG-16
says simulator runs had no iCloud account (`CKAccountStatusNoAccount`), so the dev schema may lack
these fields, or every record type. No release exists (no tags, DG-22 TestFlight not yet run).

Apple sources (developer.apple.com JSON docs, fetched 2026-12-04):
- Deploying an iCloud Container's Schema: "Apps in the App Store can access only the production
  environment. Before you publish your app, you must deploy the development schema to the production
  environment to copy over its record types, fields, and indexes." "you can't delete record types or
  fields that are already in production." Steps: "Sign in to CloudKit Console at
  https://icloud.developer.apple.com/." ... "choose your container from the list." "On the left, select
  Deploy Schema Changes." "Review the pending deployment changes and click Deploy."
- Testing Your CloudKit App (archive guide): "Note that apps distributed via TestFlight or the store
  can't use the development environment."
- TN3164: "If the debug build of your app synchronizes correctly but the App Store or TestFlight build
  doesn't, it is most likely because you haven't deployed your CloudKit schema to the production
  environment." Error text to look for: "Cannot create or modify field ... in production schema".
- Syncing model data across a person's devices (SwiftData): "you need to promote that schema to
  production before releasing your app. CloudKit schemas are additive only".
- Reading CloudKit Records for Core Data: field keys are `CD_[attribute.name]`, record types `CD_` plus
  entity name, and every String also gets `CD_[attribute.name]_ckAsset`.

Checklist for Sahil (before DG-22 TestFlight; also covers SavedSong from DG-53):
1. Debug build from Xcode on a real iPhone signed in to iCloud (debug uses the development environment).
2. In Settings, change the follower dress and the shoes once each, add or save a song, finish a
   practice session, so every model is written. Wait a minute with the app in the foreground.
3. CloudKit Console, CloudKit Database, container iCloud.se.agnihotri.danceguru, Development, Schema,
   Record Types. Confirm `CD_UserSettings` has `CD_followerDress`, `CD_followerDress_ckAsset`,
   `CD_followerShoes`, `CD_followerShoes_ckAsset`, and that `CD_StepProgress`, `CD_SavedSession`,
   `CD_SavedSong` exist with all their fields. If a field is missing, repeat step 2; do not deploy a
   partial schema, since production is additive only and a wrong type cannot be removed.
4. Deploy Schema Changes, review the list (only additions should appear), Deploy.
5. Switch the console to Production and confirm the same record types and fields are there.
6. Then run scripts/release/testflight.sh (DG-22). On the TestFlight build, change the outfit on one
   device and check it arrives on a second (DG-16). Repeat steps 1 to 5 after any future model change.

Migration race (two devices with different old defaults fill the empty synced fields): CloudKit
mirroring resolves concurrent edits last writer wins (WWDC19 "Using Core Data with CloudKit", as quoted
on the Apple forums; no current Apple doc page found that states it). Ruling: accept, no code change.
No build was ever released, so the old `follower.dress` and `follower.shoes` defaults exist only on
Sahil's own development devices; the worst case is one of his two old choices winning on both, which
he can change in Settings. High confidence the race reaches no user. Optional cleanup, not required:
delete `Outfit.migrate` and its RootView call after Sahil's own devices have run it once.
