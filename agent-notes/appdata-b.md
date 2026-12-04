# appdata-b

## 2026-12-04: DG-75 outfit into UserSettings

- UserSettings gains `followerDress` and `followerShoes` (raw strings, default empty, so CloudKit rules hold). Empty or unknown reads as the standard outfit.
- `Outfit(settings:)`, `save(to:)` and `Outfit.migrate(from:into:)` in Outfit.swift. Migration copies the old `follower.dress` and `follower.shoes` defaults into settings only where settings is still empty, drops unknown values, and removes the old keys every time, so it does its work once per device.
- Migration runs in SettingsView `.onAppear` and in CoupleView's RealityView make closure, the two places that read the outfit. RootView (the natural single call site) is outside this worker's paths.
- CoupleView reads the settings with `@Query(sort: \UserSettings.createdAt)`, the oldest record, as RootView does. ScreenHostTests hosts LearnView with no model container and still passed, so the query without a container does not stop the app in that test.
- Measured: DanceGuruStore 15 of 15 (then 18 with DG-54), app unit target 272 of 272, 0 skipped, new tests seen in the result bundle.
- Falsified: save(to:) and the migration copy disabled: settingsRoundTrip and migratesTheOldDefaultsChoiceOnce failed. The "already set" guard and key removal disabled: migratesTheOldDefaultsChoiceOnce and migrationKeepsASyncedChoiceAndDropsUnknownValues failed. Restored: OutfitTests passed.
- Not done here: App/UITests/OutfitSettingUITests.swift line 24 still says the choice is kept in user defaults (outside my paths). New CloudKit fields need the production schema deployed before a release build syncs them (development creates them on first write); not verified on a device here.
