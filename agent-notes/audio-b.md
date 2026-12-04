# audio-b notes

## 2026-12-04: DG-124, phrase level cue for the ballroom tango bar phase

Method. Measured candidate phrase cues offline (Python, numpy, on the 86 Ballroom tango excerpts and
the Krebs 2013 downbeats), tuned only on the even half (index 0, 2, 4 ...) and read the odd half last.
The cue that held up was harmonic change: for each tracked beat, the cosine distance (mean removed)
between the summed chroma of the 4 beats before it and the 4 beats after it. In Python the change at
the true downbeat beat the change at beat 3 in 78 of 85 excerpts. Averaged per bar position, it is
added to each phase score as weight times the raw mean change (a cosine distance, median about 0.1).

Shipped in the streaming BeatTracker: new `Chroma` (4096 point Hann FFT every 2 onset hops, log
magnitudes 60 Hz to 2 kHz folded to 12 pitch classes), a 20 s chroma ring, per beat harmonic change,
and a harmonic term in `barPhase`. Weight 8 for `.ballroomTango` only; 0 elsewhere, and chroma is not
computed at all when the weight is 0.

A first version divided the per position means by their mean (unit mean, weight 1). It scored 72 of
86 but broke `BallroomTangoDownbeatTests` variant 2 (habanera, one A minor chord throughout, 128 BPM,
skips 0, 2, 3: downbeat F 0.0). With a constant chord the changes are all noise, and dividing by the
mean blew that noise up to full size. Keeping the raw cosine distance makes such music vote near flat.
Python sweep of the raw weight on the halves (even, odd): 0.5 (31, 38), 1 (32, 39), 2 (31, 38),
3 (32, 38), 4 (33, 38), 6 (33, 39), 8 (34, 40), 12 (33, 40), 16 (33, 39). 8 was best on the even half.

Results, swift test debug and release identical:

| | beat F | downbeat F | bar phase | offsets 0,1,2,3,none |
|---|---|---|---|---|
| before, all 86 | 0.892 | 0.673 | 64 | 64,2,12,7,1 |
| before, even 43 | 0.880 | 0.610 | 28 | 28,2,8,4,1 |
| before, odd 43 | 0.903 | 0.735 | 36 | 36,0,4,3,0 |
| after, all 86 | 0.892 | 0.756 | 73 | 73,1,7,4,1 |
| after, even 43 (tuned) | 0.880 | 0.668 | 32 | 32,1,6,3,1 |
| after, odd 43 (held out) | 0.903 | 0.843 | 41 | 41,0,1,1,0 |

Beat F does not move: the vote only picks the phase. 13 excerpts are still wrong, most of them on
beat 3 (7) and on the even half (11 of 13).

Pins (BallroomDatasetEvaluation): beat F 0.87, downbeat F 0.74, bar phase 72, even 31, odd 40. The
weak pin is fixed: new rows run the same tracker with the harmonic vote off and pin 62 all, 27 even,
34 odd, because with the harmonic vote on, reverting the low band vote leaves the even half at 32.

Falsified, each mutant restored afterwards:
- harmonic weight 0: `chordChangesOverruleALouderBeatThree` fails (beat 1 hits 0, beat 3 hits 10),
  dataset pins fail on downbeat F 0.673, all 64, even 28, odd 36.
- low band weight 0: 6 issues; shipped all 68, downbeat F, odd 36; noHarmony rows all 58, even 26
  (below 27, the case the old pin missed), odd 32.
- pitch class off by one: `chromaOfAnAPeaksOnItsPitchClass` fails.
- unit mean scaling (the first version): `findsBallroomDownbeatOnSourcedArrangement` variant 2 fails,
  so that existing test guards the abstain behaviour.

Not done: the harmonic vote is off for Argentine tango, milonga and vals because there is no
annotated real audio for them to measure on. Swift test runs bare now (the sandbox note in audio.md
applied to piped runs); the dataset evaluation takes about 3 minutes in debug, 1 s in release.

## 2026-12-04: DG-110, may the Ballroom audio and annotations be redistributed?

Sources read on 2026-12-04, with what they say:

1. Annotations, https://github.com/CPJKU/BallroomAnnotations (README read from the downloaded
   master.zip, MD5 d0c31e1a30c0caf8fd22dec25f2174cf, and the live page). There is no LICENSE file and no
   licence field: `GET https://api.github.com/repos/CPJKU/BallroomAnnotations/license` answers
   `"message": "Not Found", "status": "404"`. The README asks only for a citation: "If you use these
   annotations we are happy if you cite the following paper: F. Krebs, S. Böck, and G. Widmer. Rhythmic
   Pattern Modeling for Beat and Downbeat Tracking in Musical Audio ... ISMIR 2013". It says of the
   audio: "It does not include the audio files." A public repository with no licence grants no rights
   to copy beyond what GitHub's terms allow (viewing and forking on GitHub), so the earlier comment in
   scripts/audio/fetch-ballroom-dataset.sh ("states no licence") is confirmed.
2. Audio, https://mtg.upf.edu/ismir2004/contest/tempoContest/node5.html. Could not be read: the host
   timed out from here on two tries (WebFetch ETIMEDOUT, curl 60 s), and web.archive.org is not
   reachable from this tool. data1.tar.gz itself (MD5 2872a3e52070bc342a4510a95e2fa0b8) holds no
   licence or readme, only the WAVs, BallroomData/allBallroomFiles and BallroomData/nada/. The nada
   folder shows the provenance: getdance.sh ("Script for downloading dance music. Written by Simon
   Dixon") and logs such as Tango.log listing the source URLs, for example
   "http://www.ballroomdancers.com/Music/Media/100605.ram ... Libertango ... Ballroom Swing".
   So the excerpts are 30 s previews of commercial recordings sold by ballroomdancers.com.
3. Marchand and Peeters, "The Extended Ballroom Dataset", ISMIR 2016 late breaking demo,
   https://bpb-us-e1.wpmucdn.com/wp.nyu.edu/dist/2/2294/files/2016/08/marchand-extended.pdf: "It was
   extracted from the website www.ballroomdancers.com at that time", the footnote "This website sells
   audio CDs of Ballroom dances and offers to listen to a 30-seconds preview of each track", and, for
   their own extension of the same source, "we can't distribute the raw audio along the metadata (for
   storage capacity and copyright reasons)". They ship a download script and MD5 list instead.
4. mirdata, the loader index. https://mirdata.readthedocs.io/en/stable/source/quick_reference.html
   shows a CC0 badge for Ballroom, while the loader itself,
   https://raw.githubusercontent.com/mir-dataset-loaders/mirdata/master/mirdata/datasets/ballroom.py,
   sets LICENSE_INFO to "Creative Commons Attribution Non Commercial Share Alike 4.0 International."
   The two disagree with each other, and neither is a statement by the rights holders (the record
   labels, ballroomdancers.com, MTG or JKU), so neither can be relied on.

Findings:
- Audio: no licence from anyone with the rights. It is commercial music, previews taken from a shop's
  site; the people who built the follow up dataset say copyright stops them redistributing the audio.
  Bundling it in the app or committing it to a public repo is not permitted on what can be found.
- Annotations: no licence at all, so by default all rights are reserved. Bundling the .beats files in
  the app or committing them to a public repo has no grant behind it. The only stated wish is a citation.
- What the repo commits today: derived numbers only. BallroomTangoMeasuredAccents.swift holds four
  normalised onset means per excerpt with the excerpt file names, and the tests pin aggregate scores.
  No audio, no beat times. Facts measured from a work, such as aggregate statistics, are generally not
  a copy of it, but this is an assessment, not legal advice; it is flagged for Sahil, not decided here.

Recommendation:
- Keep the current split: fetch the audio and annotations at test time with
  scripts/audio/fetch-ballroom-dataset.sh into the ignored DerivedData/ballroom-dataset/, commit nothing
  of either, ship nothing of either in the app. No change made to git ignore or tracking.
- Keep the citation (Gouyon et al. 2006 for the data, Krebs, Böck and Widmer 2013 for the annotations)
  next to the derived numbers, as BallroomTangoMeasuredAccents.swift already does.
- If the app ever needs bundled example audio or beat grids, use material with an explicit licence or
  record its own; or ask Florian Krebs (florian.krebs@jku.at, named in the README) for written
  permission for the annotations. The audio cannot be cleared that way, since JKU and MTG do not own it.
- Open question for Sahil: whether the per excerpt derived accent rows (with excerpt names) should stay
  in a public repo or be reduced to the aggregate means. The assumption here is that they stay, as
  derived facts with attribution; a wrong guess is cheap to reverse.
