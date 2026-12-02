# mus-d notes

## 2026-12-03 mus-d: item 1, Add back keeps a tapped beat
Cause: UnlistedRecordingsView.addBack calls SongRecordingModel.analyseAndName, which ran MusicLibrary.apply(grid, corrected: false): it rewrote <name>.beats.json and removed <name>.tapped.
Fix: analyseAndName itself now checks first: with files.isCorrected(name) and a grid that reads back, it applies that grid again with corrected: true (bpm and duration from it, marker kept) and goes straight to naming. Every caller gets it; a new recording or import never has a marker, so nothing else changes.
Test: MusicUnlistedTests.addingBackKeepsATappedBeatAndAnalysesAnUntappedOne (a 97 BPM tapped grid on 120 BPM synth: bpm stays 97, decoded grid equal, marker kept, named by FakeMatcher; a second file with the same grid and no marker is analysed to about 120 and has no marker).
Falsified: replaced the isCorrected check with `false`: the new test failed (3 failure lines); restored: MusicUnlistedTests, MusicRecordingModelTests, MusicImportTests pass (-quiet, 0 failing).
