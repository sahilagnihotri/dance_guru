# Ballroom follow ups and movement refinement

Date: 2026-12-04. Asked by Sahil: do DG-85 (rest), DG-87, DG-92, DG-93, DG-97 to DG-103, and "refine movements even more" (DG-108).

## Workers (one workflow, owned paths in tasks.md)

| Label | Items | Model |
|---|---|---|
| ballroom-figures | DG-97, DG-98, DG-100, then DG-99 pins | Opus |
| validator | DG-102 | Sonnet |
| learn-loop | DG-101 | Sonnet |
| beat-data | DG-92 on the public Ballroom dataset (Gouyon 2004 audio, Krebs 2013 beat and downbeat annotations), audio kept out of git | Opus |
| movement-audit | DG-108 step 1: measure the motion against teaching sources, ranked list | Opus, read only |
| movement-engine | DG-108 step 2: curved foot paths or via points (DG-96 engine part) plus the top audit refinements | Opus |
| alignment | DG-103, after ballroom-figures | Opus |
| ort-outside | DG-96 content: ORT lady outside, after ballroom-figures and movement-engine, only if via points landed | Opus |
| verify-kit, verify-app-audio | independent gates and falsification | Opus |

## Sahil 2026-12-04: use the internet

- DG-87: distance-research gathers sourced metres (technique books, syllabus notes, biomechanics papers on step length and hold); ballroom-figures applies them. A teacher check stays desirable.
- DG-106: decided to let the dancer change a saved song style (worker song-retag), no automatic retagging.

## Not doable here
- DG-93: closes on evidence. Every worker logs any app launch failure in its notes; the main session judges at the end.

## Done condition

Every item: its own commit, its test seen failing before the fix, gates rerun by the main session, `Fixed.md` with hashes.
