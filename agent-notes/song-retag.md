
## 2026-12-04 song-retag (DG-106)
- Found: SongDetailView already had a plain ungrouped Picker (music.style) calling MusicLibrary.setStyle, which persists and re-finds the beats; PracticeView filters through @Query, so it reacts.
- Added: SongStyleItems (grouped menu content, shared), SongStyleMenu gained an identifier; detail now uses the grouped menu (music.style kept); library row context menu "Change style" (music.rowStyle).
- Test added: MusicLibraryTests.retaggingASongMovesItIntoThatStylesPracticeList.
- NOT RUN: xcodebuild test failed before building in the sandbox: "Could not resolve package dependencies: error: permissionDenied" (x3), also "not connected to CoreSimulatorService" and no write to /var/folders/.../T. Held the test slot (acquired 01:57, released). Same at 01:57:30 and 01:57:34 with -disableAutomaticPackageResolution. Not a launch failure; it never reached the device. Test not falsified, app code not compiled.
- UI test for Sahil: record or import a song under Tango, set Practice style to Ballroom tango, confirm the song sheet is empty; Library > long press row (music.row) > music.rowStyle > Ballroom tango (style.ballroomTango); back to Practice, song listed; also detail music.style menu.
