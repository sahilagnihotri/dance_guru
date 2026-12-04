# appdata-b

## 2026-12-04: DG-75 outfit into UserSettings

- UserSettings gains `followerDress` and `followerShoes` (raw strings, default empty, so CloudKit rules hold). Empty or unknown reads as the standard outfit.
- `Outfit(settings:)`, `save(to:)` and `Outfit.migrate(from:into:)` in Outfit.swift. Migration copies the old `follower.dress` and `follower.shoes` defaults into settings only where settings is still empty, drops unknown values, and removes the old keys every time, so it does its work once per device.
- Migration runs in SettingsView `.onAppear` and in CoupleView's RealityView make closure, the two places that read the outfit. RootView (the natural single call site) is outside this worker's paths.
- CoupleView reads the settings with `@Query(sort: \UserSettings.createdAt)`, the oldest record, as RootView does. ScreenHostTests hosts LearnView with no model container and still passed, so the query without a container does not stop the app in that test.
- Measured: DanceGuruStore 15 of 15 (then 18 with DG-54), app unit target 272 of 272, 0 skipped, new tests seen in the result bundle.
- Falsified: save(to:) and the migration copy disabled: settingsRoundTrip and migratesTheOldDefaultsChoiceOnce failed. The "already set" guard and key removal disabled: migratesTheOldDefaultsChoiceOnce and migrationKeepsASyncedChoiceAndDropsUnknownValues failed. Restored: OutfitTests passed.
- Not done here: App/UITests/OutfitSettingUITests.swift line 24 still says the choice is kept in user defaults (outside my paths). New CloudKit fields need the production schema deployed before a release build syncs them (development creates them on first write); not verified on a device here.

## 2026-12-04: DG-54 one record per recording file

- `SongStore.mergeDuplicates(in:)` in DanceGuruStore/SavedSong.swift folds records with the same `audioFileName`. Kept record: oldest `createdAt`, then lowest `id`, both immutable and synced, so two devices keep the same record and cannot each delete the other's. A typed name beats a Shazam name beats a placeholder; empty artist, artwork, links, bpm, duration are filled from the removed record. Empty file names are never merged.
- Call site: SettingsView `.task(id: songs.map(\.audioFileName))`, where add back lives. It only runs while Settings is in the hierarchy; a root level call (RootView, or on a CloudKit import event) is outside this worker's paths and is reported as a deferral.
- SettingsView gained `legacyDefaults` (default `.standard`) so the hosted test runs the DG-75 migration against a throwaway defaults suite, never the app's own.
- Measured: DanceGuruStore 18 of 18, app unit target 274 of 274, 0 skipped.
- Falsified: merge loop disabled in the store: three store merge tests and both app tests failed. Settings `.task` removed: settingsMergesTheOldRecordWhenItArrives failed alone. Deterministic order removed and field adoption removed: all three store tests failed. Name rank ignored: all three failed. Restored: green.

## 2026-12-04: DG-57 not done, needs a seam outside these paths

- `UnlistedRecordingsRow` counts `MusicFactory.files(uiTesting: LaunchOptions.current.isUITesting)`. In a unit run that is false, so the row reads the test host's real Documents/Music. A test that can fail when the count is computed in body has to change files in the folder the row reads and then call the list's `changed` callback. With no way to inject the folder, it would write and delete in the app's real container on My Mac, which these rules forbid.
- Needed in App/Sources/Music/UnlistedRecordingsView.swift (not owned here): give `UnlistedRecordingsRow` a `files: SongFiles` parameter, defaulting to today's value, and pull the recount into a small `@Observable` counter or a static `count(files:songs:)` that the row holds in state. Then host the row in a window over a temp folder: drop a file, read "1", delete it and call `changed`, then expect "None". Falsify by moving the count back into body.
- Asked main for these two files at the start; no reply before the end of this run.
