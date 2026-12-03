# ballroom-research notes

## 2026-12-03: International (ballroom) tango facts for DG-66

Read only research for the ballroom worker. Sources are listed at the end, keyed [A] to [J].

### Meter, slow and quick

- Written 2/4 by ISTD and most UK sources [A][C][E]. Often counted 4/4 [B][C][F]. Both describe the same music: one bar holds two slows either way.
- ISTD wording: slow = 1 beat, quick = half a beat, in 2/4 [E][C]. 4/4 wording: slow = 2 beats, quick = 1 beat [B].
- For the app: `Meter(beatsPerBar: 4, beatsPerCount: 2, strongBeatsInBar: [0, 2], barsPerPhrase: 4)` matches the 4/4 reading, with one app beat = one quick. This is what the plan already says. Same as the Argentine tango meter in Style.swift.
- Djurre de Boer charts write timing in quick units: Q = "1", S = "12" or "34" [A].

### Tempo

- 31 to 33 bars a minute: WDSF rules (2010 PD rules) [D], Wikipedia's WDSF table [G], de Boer [A], Gold Coast Ballroom (4/4) [B2]. WDC figure 32 [G]. One ISTD study set says 33 [E]; one flashcard set says 30 to 32 [E2].
- In quicks a minute: 124 to 132. ballroomdancers.com gives 128 to 132 bpm, 4/4 [F].
- Disagreement: a 2/4 reader calls the same music 62 to 66 bpm, since their beat is a slow. Ballroom Pages warns MPM and BPM are not interchangeable [C]. Use 124 to 132 app beats a minute.

### Character

- "Staccato action, flat feet and no rise and fall" [A]. "No rise and fall and no body flight or sway", "No bounce", staccato means stepping on the beat with the foot lifted, not glided [H]. "There is no rise and fall in Tango. Stay flat"; feet staccato, body travels smoothly [I].
- Walks curve gradually to the left [A][I]. Forward walks are heel leads; back walks ball heel [A].
- Steps are compact, "no big steps" [H].

### Hold and start shape

- Lady further round to the man's right than in the other standard dances; compact; legs flexed [H][J]. Body contact from ribs to about the knee [H].
- Man's right hand reaches further round her back, not on the shoulder blade; her left hand goes under his upper arm, not on top [H][J]. His left hand a little lower and further in [H].
- Offset: each partner's right foot sits between the partner's feet in an offset closed hold [K]. No source gives a number in metres. Not found: an exact tango offset or distance.
- Proposed encoding (my derivation, not sourced): partner centres about 0.30 m apart along y (body contact, closer than the 0.35 m foot spacing the Argentine close embrace uses); follower centre shifted about 0.12 m to the leader's right (+x), so her right foot is near x = 0.06, between his feet. Check leg clearance in the app before fixing numbers.
- Commence position for almost every beginner figure: closed, man facing DW, lady backing DW [A]. Walks start facing LOD; open reverse turn starts facing DC.

### Alignments in the app frame (my mapping, for the implementer)

Leader faces +y at the start, angles counterclockwise. If a figure starts with the man facing DW, put DW at angle 0. Then LOD = +45, wall = -45, DC = +90, centre = +135, against LOD = -135, backing DC = facing -90. A direction at angle a points along (-sin a, cos a). Turn to the left (reverse) is a positive angle change; 1/8 turn = 45 degrees.

### Figures. Level per de Boer [A] (PreBronze = first bronze list)

Abbreviations: CBMP = contra body movement position (foot placed across the line of the body), PP = promenade position, OP = outside partner, HF heel first, BH ball heel, WF whole foot, i/e inside edge.

**Tango walks (LF walk, RF walk). PreBronze. [A][I]**
- Man: LF forward, S; RF forward, R side leading, S. Facing LOD, moving LOD. Gradual curve to the left over walks allowed. HF.
- Lady: RF back, S; LF back, L side leading, S. BH.
- [A] lists a 1/8 left turn into the LF walk when started facing DW, ending facing LOD.
- In tango every LF forward walk is in slight CBMP [I].

**Progressive link. PreBronze. QQ. [A][I]**
- Man, from closed facing DW: 1 LF forward in CBMP, Q, HF. 2 RF to side and slightly back, Q, i/e of foot. No foot turn; body turns right. Ends in PP, still facing DW.
- Lady, backing DW: 1 RF back in CBMP, Q, BH. 2 LF to side and slightly back, Q; 1/4 turn right between 1 and 2, body turns less. Ends in PP facing DC.
- [I] notes step 1 is very small for the man; step 2 "quick and short". [A] note: step 2 moves against LOD relative to the LF but lands near where the man started.
- Disagreement: [I] lists the man's turn as "1/4 to R" while [A] says no foot turn, body turns right. Both end in PP facing DW.
- "Two walks plus progressive link" = S S Q Q, 6 app beats. Usually followed by closed promenade [A][I].

**Closed promenade. PreBronze. SQQS, 6 app beats. [A][I]**
- Man, in PP, feet facing DW: 1 LF to side in PP, S, HF, moving LOD. 2 RF forward and across in PP and CBMP, Q, HF. 3 LF to side and slightly forward, Q, i/e. 4 RF closes to LF slightly back, S, WF, facing DW. No foot turn for the man.
- Lady, in PP, feet facing DC: 1 RF to side in PP, S, HF. 2 LF forward and across in PP and CBMP, Q, HF. 3 RF to side and slightly back, Q; 1/4 turn left between 2 and 3, backing DW. 4 LF closes to RF slightly forward, S, WF, backing DW.
- [I]: man's RF closes level with the arch of his LF, otherwise it is in her way.
- Option in both [A] and [I]: man turns 1/4 left on 3 to meet her, both end on DC instead.

**Progressive side step. PreBronze. QQS. [A][I]**
- Man facing DW: 1 LF forward in CBMP, Q, HF. 2 RF to side and slightly back, Q, i/e. 3 LF forward in CBMP, S, HF. 1/8 left gradually over 1 to 3, ends facing LOD.
- Lady backing DW: 1 RF back in CBMP, Q, BH. 2 LF to side and slightly forward, Q, i/e of BH. 3 RF back in CBMP, S, BH.
- [I]: lady's step 2 is a rocking side action, not progressive; step 3 a full tango walk.
- Disagreement: [I] gives the lady's step 2 footwork as "IE Ball", [A] "i/e of BH". Minor.

**Rock turn. PreBronze. S QQ S QQ S, 10 app beats (often preceded by one LF walk). [A][I]**
- Man facing DW: 1 RF forward, S, HF, start turning right. 2 LF to side and slightly back, Q, backing centre (1/8 between 1 and 2). 3 weight back to RF, R side leading, Q, facing DW against LOD (1/8 more). 4 LF back, small step, shoulders turn strongly right, S, backing DC. 5 RF back, Q, start turning left. 6 LF to side and slightly forward, Q, 1/4 turn between 5 and 6, pointing DW. 7 RF closes to LF slightly back, S, facing DW. Total 1/4 right then 1/4 left.
- Lady backing DW: 1 LF back, S, BH. 2 RF forward and slightly to side, Q, HF, facing centre. 3 LF back and slightly left, L side leading, Q, backing DW against LOD. 4 RF forward small step, R side leading, S, facing DC. 5 LF forward, Q. 6 RF to side and slightly back, Q, backing DW. 7 LF closes to RF slightly forward, S.
- Steps 5 to 7 are the closed finish. Open finish (step 7 forward in CBMP, OP) is Bronze, not needed.
- Disagreement: [I] gives the man's step 5 as "RF back in CBMP" and step 2 as "backing centre"; [A] step 5 "RF back". Same figure otherwise.

**Progressive rocks (LF rock, RF rock). Bronze, not PreBronze. QQS each. [A]**
- LF rock, man backing DC: 1 LF back, L side leading, Q. 2 weight to RF, R side leading, Q. 3 LF back small, L side leading, S. Lady: see the note below.
- Note: [A] lists the lady as "RF back, R side leading" on step 1 while facing DC moving DC, which reads as a typo for RF forward (her footwork column is HF). Treat her part as the natural opposite: RF forward, LF back, RF forward small.
- RF rock: man RF back in CBMP, weight to LF in CBMP, RF back small in CBMP; QQS. Lady LF forward, RF back, LF forward small, all CBMP.
- Single source only for the rocks. For a beginner app figure, the rock turn (PreBronze) is the safer choice.

**Open reverse turn, lady outside. PreBronze. QQ S QQ S, 10 app beats. [A][I]**
- Man facing DC: 1 LF forward in CBMP, Q, start turning left. 2 RF to side, Q, backing DW. 3 LF back in CBMP, S, backing LOD, OP (lady outside on his right). 4 RF back, Q. 5 LF to side and slightly forward, Q, pointing DW. 6 RF closes to LF slightly back, S, facing DW. 3/4 turn to the left in all.
- Lady backing DC: 1 RF back in CBMP, Q. 2 LF to side and slightly forward, Q, pointing LOD (3/8 turn). 3 RF forward in CBMP, outside the man, S, HF. 4 LF forward, Q. 5 RF to side and slightly back, Q, backing DW. 6 LF closes to RF slightly forward, S.
- Lady in line variant: no OP and no CBMP on step 3 [A]. Simpler to encode, and avoids leg crossing.
- Disagreement: [A] splits the man's turn 1/4 on 1 to 2 then 1/8 on 2 to 3; [I] puts 3/8 on step 2. Totals agree: 3/8 to backing LOD, then 3/8 more on 4 to 5.
- Disagreement: [I] adds CBM on the man's step 4; [A] does not.

**Back corte. PreBronze per [A], "Intermediate Bronze" per ballroomdancers.com [F2]. SQQS, 6 app beats. Sources disagree on step 1.**
- ISTD book version [I][F2]: man 1 LF back, L side leading, S, moving down LOD (in a corner, the new LOD), IE of BH, shoulders wind to the right. 2 RF back in CBMP, Q, backing DC. 3 LF to side and slightly forward, Q, 1/4 left between 2 and 3, pointing DW. 4 RF closes to LF slightly back, S, facing DW. Lady: 1 RF forward, R side leading, S, H. 2 LF forward in CBMP, Q, DC. 3 RF to side and slightly back, Q, backing DW. 4 LF closes to RF slightly forward, S.
- de Boer [A] (likely WDSF wording): man 1 LF to side, turning shoulders strongly right, S, 1/8 right, facing wall, moving LOD; steps 2 to 4 as above. Lady 1 RF to side. 
- Round dance version [L]: man LF back, lowering, then RF back turning left, LF side and forward, RF close. Same as the ISTD book.
- Steps 2 to 4 are a closed finish in every source. Recommend the ISTD version (LF back) for the app: [I], [F2] and [L] agree.

### Basic figure disagreement worth flagging

- The plan says "tango basic (slow slow quick quick slow) is 8 beats". That SSQQS basic is the American social one (two walks, then forward, side, close). The ISTD/WDSF syllabus has no such figure; its first sequence is two walks plus progressive link (SSQQ, 6 beats) then closed promenade (SQQS, 6 beats), 12 beats in all [A][I].
- A 16 beat practice phrase: LF walk, RF walk, progressive link, closed promenade, LF walk, RF walk (S S QQ SQQS S S). My suggestion, not sourced.

### Step lengths

No source gives metres. Sources say: tango is compact, "no big steps" [H]; the man's progressive link step 1 is very small [I]; rock turn step 4 and the rocks' last step are "small" [A]; closes take no travel. Suggest walks about 0.35 m (same as the app's Argentine stride), side steps 0.25 to 0.30 m, small steps 0.15 to 0.20 m. These are my estimates.

### Sources

- [A] Djurre de Boer, open reference for International style, tango index and charts: http://dance.djurredeboer.nl/standard/tango.html (walk_LF, walk_RF, side_step, progressive_link, closed_promenade, rock_turn, rock_LF, rock_RF, open_reverse_turn, corte .html). Formerly ballroomguide.github.io.
- [B] ballroomdancers.com dance overview: https://ballroomdancers.com/Dances/dance_overview.asp?Dance=TAN . [B2] Gold Coast Ballroom: https://goldcoastballroom.com/?p=3536 (from search summary only).
- [C] Ballroom Pages, tango music and timing: https://www.ballroompages.com/ballroom-music/tango-music/
- [D] WDSF Professional Division Competition Rules: https://cdnb.worlddancesport.org/legacy-docs/wdsf/PD/WDSF%20Professional%20Division%20Competition%20Rules%20%202012.pdf (seen via search summary, not opened).
- [E] Brainscape ISTD tango cards: https://www.brainscape.com/flashcards/tango-12936444/packs/21279671 (search summary only). [E2] https://www.brainscape.com/flashcards/ballroom-tango-14648777/packs/21319699
- [F] ballroomdancers.com tempo 128 to 132, 4/4. [F2] ballroomdancers.com Back Corte: https://www.ballroomdancers.com/dances/info.asp?sid=267
- [G] Wikipedia, List of DanceSport dances: https://en.wikipedia.org/wiki/List_of_DanceSport_dances (search summary only).
- [H] rounddancing.net, Blackford, Dancing Tango: https://www.rounddancing.net/dance/articles/guest/blackford/dancingtango.html
- [I] Dance Central, International tango figure notes: https://www.dancecentral.info/ballroom/international-style/tango/ (walk, progressive-link, closed-promenade, progressive-side-step, rock-turn, open-reverse-turn-lady-outside, back-corte)
- [J] Wikipedia, Closed position: https://en.wikipedia.org/wiki/Closed_position
- [K] Wikipedia, Close embrace (offset, right foot between partner's feet): https://en.wikipedia.org/wiki/Close_embrace (search summary only)
- [L] rounddancing.net, Back Corte: https://rounddancing.net/dance/articles/onefigure/tanbackcorte.html

Not verified: the current WDSF 2026 rulebook tempo table (only older documents seen); the ISTD manual itself (only secondary summaries).
