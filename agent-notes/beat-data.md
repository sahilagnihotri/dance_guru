# beat-data (DG-92, 2026-12-04)

Goal: check the ballroom tango downbeat template (1, 0.55, 0.8, 0.55) on real recordings, not only the synthetic arrangement.

## Data and licences

- Audio: Ballroom dataset (Gouyon et al., ISMIR 2004 tempo contest), https://mtg.upf.edu/ismir2004/contest/tempoContest/data1.tar.gz, MD5 2872a3e52070bc342a4510a95e2fa0b8. 698 excerpts, 86 in Tango. The mtg.upf.edu page states no licence. Third party music: never committed.
- Annotations: Krebs, Boeck and Widmer (ISMIR 2013), https://github.com/CPJKU/BallroomAnnotations/archive/master.zip, MD5 d0c31e1a30c0caf8fd22dec25f2174cf. The repository has no licence file (GitHub API reports license null, the readme states none). mirdata lists the dataset as CC BY-NC-SA 4.0. So the annotations are not committed either.
- Committed instead: per excerpt mean onset accent at each bar position (derived numbers, 86 rows), in Packages/DanceGuruAudio/Tests/DanceGuruAudioTests/BallroomTangoMeasuredAccents.swift with the source in its header.
- All 86 Tango annotations are in 4.
- .gitignore: no change, DerivedData/ is already ignored.

## Commands

- scripts/audio/fetch-ballroom-dataset.sh (idempotent, MD5 checked, resumes). Plain https with curl's default agent works; http answered 403.
- swift test --package-path Packages/DanceGuruAudio --scratch-path DerivedData/spm-beat-data (the eval suite runs when the dataset is present, else it is reported skipped).
- scripts/audio/update-ballroom-accents.sh refreshes the committed rows from DerivedData/ballroom-dataset/tango-accents.generated.txt (ran twice, 86 rows both times).

## Results (tracker run on every Tango excerpt, 70 ms tolerance)

Accent means per position over all 86: [1.148, 0.896, 1.033, 0.923]. Order 1 > 3 > 4 > 2, which is the order the shipped template encodes.

| Template | Set | Beat F | Downbeat F | Bar phase correct | Correct among beat F >= 0.8 | Downbeat offsets 0,1,2,3,none |
|---|---|---|---|---|---|---|
| shipped 1, 0.55, 0.8, 0.55 | all 86 | 0.892 | 0.602 | 58/86 (67.4%) | 48/71 | 58,5,18,4,1 |
| shipped | odd 43 | 0.903 | 0.675 | 32/43 | 28/36 | 32,2,7,2,0 |
| shipped | even 43 | 0.880 | 0.528 | 26/43 | 20/35 | 26,3,11,2,1 |
| near flat 1, 0.9, 0.95, 0.9 | all 86 | 0.892 | 0.602 | 58/86 | 48/71 | 58,5,17,5,1 |
| 1 equals 3: 1, 0.55, 1, 0.55 | all 86 | 0.892 | 0.632 | 60/86 (69.8%) | 52/71 | 60,6,17,2,1 |
| 3 over 1: 0.8, 0.55, 1, 0.55 | all 86 | 0.892 | 0.192 | 18/86 (20.9%) | 14/71 | 18,4,58,5,1 |
| fitted on even [1.120, 0.937, 1.026, 0.916] | tested on odd 43 | 0.903 | 0.670 | 32/43 | 27/36 | 32,1,8,2,0 |
| fitted on odd [1.175, 0.855, 1.040, 0.929] | tested on even 43 | 0.880 | 0.461 | 23/43 | 17/35 | 23,5,11,3,1 |

Two runs gave identical numbers. The eval takes about 2 minutes (debug build, excerpts in parallel).

## Decision

- Template not changed. Held out, the fitted templates get 32 + 23 = 55 of 86 bars right against 58 of 86 for the shipped template on the same halves.
- "1 equals 3" scores 60/86, but it was picked after seeing the data and the gap of 2 excerpts is within noise. Recorded only.
- The shipped order is right: putting beat 3 over beat 1 drops bar phase to 18/86.
- The near flat template passing is not a finding: the phase choice is argmax over rotations of the means against the CENTRED template, so it depends only on the shape. Near flat is nearly the shipped shape scaled down and decides the same way (pinned by aNearFlatTemplateOfTheSameShapeDecidesTheSame).
- Remaining weakness: offset 2 (the tracker lands its downbeat on beat 3) in 18 of 86 excerpts. Accents alone do not separate 1 from 3 well on real ballroom tango (means 1.148 against 1.033). Fixing it needs other features (harmonic change, bass, longer context). No TODO ID yet: the main session must assign one.

## Pinned tests (default run, no dataset needed)

BallroomTangoMeasuredAccentTests, on the committed 86 rows:
- theCommittedDataIsTheWholeTangoClass: 86 unique rows of 4.
- theShippedTemplateHasTheMeasuredOrder: measured mean and the shipped template both order 1 > 3 > max(2, 4).
- theShippedTemplateFindsBeatOneOnRealTango: phase from each excerpt's annotated accents, in all 4 rotations. Shipped 240/344 (pinned floor), 3 over 1 76/344, which must be under half the shipped count.
- aNearFlatTemplateOfTheSameShapeDecidesTheSame.

Falsified:
- Template swapped to [0.8, 0.55, 1.0, 0.55]: order test fails (raw[0] > raw[2] false), hits test fails (shipped 76 < 240; swapped 76 not < 38), near flat test fails (240 != 76). Restored: pass.
- barPhase made to pick the worst rotation (-sc): hits test fails (shipped 4 < 240). Restored: pass.
- The count test was not separately mutated; it checks a literal 86 and unique names.

## Suite runs

- DanceGuruAudio full, dataset present: 65 tests in 14 suites passed, 0 failed, 0 skipped (includes the eval and all other styles' tests: tango, milonga, vals synth downbeats, 18 ballroom sourced arrangement cases).
- Before the dataset was fetched: 61 passed, 0 failed, the eval suite reported skipped.

Commits: 508c177 (fetch script, tracker accents seam, eval), f098e43 (committed accents and pinned tests).
