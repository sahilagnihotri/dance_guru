# mus-c notes

## 2026-12-02 mus-c: item 1, tap sheet and the end of the song
Cause: BeatTapModel.playing was set only by start and stop; SongPlayer.onFinish was unused by it and SongPlayer.running stays true after the file ends, so seconds keeps counting. Fix: SongClock gains `onFinish` (SongPlayer already has it); the model sets it in init, on finish halts the clock and sets playing false (sheet shows Play again, Tap button disabled); tap() now requires playing. Practice checked: PracticeModel.useSong sets songPlayer.onFinish to stop(), so it leaves the song source and seconds is no longer read; no change needed. SongPlayer.swift is not in my paths and was not touched.
Test: MusicBeatTapTests.whenTheSongEndsPlayingStopsAndTapsAreRefused. Existing tests now start the model first (tap needs playing).
Falsified: removed the playing guard and the onFinish hookup: the new test failed; restored, MusicBeatTapTests pass (6 tests, run with -quiet since the unquiet output is too long to read here, so counts are by test name, 0 failing).
