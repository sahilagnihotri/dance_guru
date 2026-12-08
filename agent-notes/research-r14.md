# Round 14 research rulings (2026-12-08)

Workflow wf_7a94ab67-4b9: 8 topics (giro geometry, dissociation, collection and crosses, ballroom feet, open embrace distance, figure geometry, video lessons, motion capture), every claim refetched by a checker, then synthesized. Full data: documentation/research/2026-12-08-round14-research.json. Kept claims: 156.

Main overrides (2026-12-08):
- T12: the test keeps R9's 4 to 6 in band (0.1016 to 0.1524) at settled open poses, stricter than the synthesis union 0.025 to 0.15, since content-r14 already meets it. Peaks above 0.15 mid step: content tries re-timing; if impossible, measured and recorded.
- T14 with T15: upright at the open distance only once his right hand moves to the side of her rib cage (T15); body-r14 found upright breaks a hand placed behind her back.
- T3 and T4 rest partly on geometry derived from sourced cues, not a quote; cheap to reverse.

## T1: DG-138, DG-4 (m): giro marks (confidence high)

The giro marks stay where they are. Her centre travels about 90 deg round his standing foot per step and her feet land on the corners of a square. Because her feet alternate, each foot travels about 180 deg round him per step it takes. That is what a 4 step cycle is, not an error. The research claims that read '180 deg per step contradicts 4 steps per turn' mix up per body and per foot travel and are overruled. Fredosaurus 'equal length in a square' and TangoBreath 'corners of an imaginary square' describe exactly this layout. Steps per turn: 4 for the giro (Fredosaurus, Howcast grapevine, Yang, Tanguito, TangoBreath, FWF book p.150) and 8 for vals.turn (Tango-L 4, 6 or 8). Both are sourced, so GIRO_STEPS 4 and vals 8 stay.

Numbers: 4 steps per 360 deg (3 as a harder variant); body arc 90 deg per step; foot arc 180 deg per step; square side r*sqrt2 = 0.50 m at r 0.355 m

Change: No mark moves in giro(), media_luna() or vals.turn. GiroAxisTests (DG-42, equal distance, MIT notes 'equidistant from his center of balance') stays as it is. Option (a) from content-r13, 'her marks off the hold circle', is rejected.

Rows: tango.giro.left F0 to F3, tango.giro.right F1 to F4, vals.turn F0 to F7, tango.media.luna F0 to F2 and F4 to F6

Sources: https://fredosaurus.com/tango/giro/, https://tangobreath.github.io/walking-in-a-circle, https://e-book.fwf.ac.at/api/object/o:2020/download, https://www.youtube.com/watch?v=bnkO0slLSyw, https://www.tanguito.co.uk/?p=24708, https://mailman.mit.edu/pipermail/tango-l/2008-June/008526.html, https://tangostudent.blogspot.com/2012/05/universal-tango-technique-for-both.html

## T2: DG-138: the step direction is measured from the collect point, not from the previous mark (confidence medium (the geometry is main's own derivation from sourced cues; it must be confirmed by the probe))

Content-r13's straight-step post-process (author_steps.straight.py) aimed each step along the chord from the free foot's previous mark to its new mark. In a 4 step giro that chord runs through the leader, which is why it found the side chord '93 deg off'. Under R1 (collect, pivot, extend straight; Fredosaurus 'free foot immediately brought next to the working leg'; Solis 'collect/inside edge position, pivot more, move the free foot forward aligned with your lower sagittal plane'; TangoBreath 'hips in line with the extension of your free leg') the step line starts at the collect point beside the standing ankle and runs to the landing mark. With feet on square corners that line is a side of the square, so hip and foot headings come out as forward = the square side direction, side = that direction minus 90 deg, back = that direction plus 180 deg. Worked check (main, by hand, unit square): the world headings for forward, side, back, side are 135, 315, 495, 495 deg. Read in each step's end frame, every start and end is either on the free foot's own side or in line beyond the standing toe or heel. Example: side step k=2 starts in line 1.41 r behind and ends 1.41 r to her right. No step needs to cross.

Numbers: headings relative to the direction facing him, at mid step: forward -90, side 0, back +90, side 0 (signs mirror for giro.right). At landing these move by plus or minus half the body arc (45 deg in the giro, 30 in the media luna, 22.5 in vals.turn).

Change: In author_steps.py giro(), media_luna() and vals.turn, author each of her feet with angle = the heading of the step that put weight on it (collect point to mark) instead of 180+phi, which currently points both feet at him so that every step is a cross in her own frame. Keep the chest (pose torso) set separately (T4). The collect point is the standing ankle plus BodyDimensions.collectGap (0.08 m, ANSUR, R1) on the free foot's anatomical side.

Rows: same as T1, plus the ocho family rows in T5

Sources: https://fredosaurus.com/?p=28, https://escuelatangoba.com/marcelosolis/argentine-tango-followers-technique-12-forward-ocho/, https://tangobreath.github.io/walking-in-a-circle, https://mailman.mit.edu/pipermail/tango-l/2008-January/006517.html

## T3: DG-138: giro, media luna and vals.turn pivot amounts and signs (confidence medium-high for the giro; low for the vals.turn and media luna counter pivots)

The large pivots are sourced, and the 'quarter turn' premise is withdrawn. Fredosaurus gives the cycle as 'front+pivot, side+pivot, back, side' and calls the side pivot 'substantial', 'far enough for a step straight back'. In the floor frame, two pivots per 360 deg cycle must add up to 360, so each is about 180. The FWF book's 'pivot of around 90 degrees' after the forward and side steps is the same pivot measured against the partner, because the couple frame turns 90 per step: 90 plus 90 of travel gives 180 on the floor. The teacher video's 'partner as true north, square or perpendicular' agrees, since hips relative to him are 0 or plus or minus 90. This settles the apparent conflict between the FWF book and Fredosaurus. All pivots go in the giro's direction: content-r13's -176.6 and +176.6 is a plus or minus 180 wrap, and must be authored as two pivots with the same sign (+176.6 and +183.4 for giro.left, sign=+1), adding up to +360 per cycle. The entry pivot from the hold is about 45 to 57 deg against the turn (measured -56.7). For 8 steps (vals.turn) and 60 deg steps (media luna) the same geometry gives about (90+a, 90+a, a-90, a-90): vals 135, 135, -45, -45 and media luna 150, 150, -30, -30. The small counter pivots after the back and side steps are NOT in the source, which marks those steps as having no pivot; they are a geometric consequence and are marked unsourced.

Numbers: giro: entry about -45 to -57, then +180, +180, 0, 0 per cycle (giro.right mirrored); vals.turn: about 135, 135, -45, -45 (content-r13 measured 126/144 and -36/-54); media luna: about 150, 150, -30, -30 per going half, mirrored coming back

Change: In giro(), set pivot= on her pose to the heading difference from T2, with the turn's sign, and stop using phi - prev (90 each). Do the same in media_luna and vals.turn. Add a comment citing Fredosaurus and FWF p.150, and mark the vals and media luna counter pivots unsourced. Leader poses are unchanged.

Rows: giro.left, giro.right, vals.turn, media.luna follower rows

Sources: https://fredosaurus.com/tango/giro/, https://e-book.fwf.ac.at/api/object/o:2020/download, https://www.youtube.com/watch?v=1B_9FjPpvAo, https://tangostudent.blogspot.com/2012/05/universal-tango-technique-for-both.html

## T4: DG-138 (media luna, 134 deg), body: chest to pelvis dissociation cap (confidence medium)

With straight steps from T2, a chest that faces him exactly sits up to about 135 deg from the hips at a cross landing. That matches the 134 deg content-r13 measured in the media luna, so it comes from the geometry, not a bug. No tango source gives a cap. Yang says about 45 deg is enough to step to his side, that the molinete needs more, and that skilled followers go 'beyond 90'. Biomechanics bounds the trunk to pelvis twist: Myers 2008, maximum torso to pelvis separation in elite golfers 45.6 to 61.8 deg mean (dynamic); Montgomery review, 41 to 81 deg maximum; PMC10904216, thoracic 30 to 51 deg. The sources allow the chest to give way: Fredosaurus 'chest facing the leader as much as possible', Tanguito 'square with your feet, circle with your chest', and Octavio and Ines 'you do not need to face each other all the time'. Ruling: the pelvis to chest twist targets at most 60 deg (the top of Myers' highest group mean, inside Montgomery's range). Up to about 45 deg more of the chest to standing foot difference goes into the pelvis turning on the standing femur. Montgomery's pelvic rotation figures support this; the 45 is an unsourced amount. Whatever is left turns her chest away from facing him. The existing 90 deg hard invariant stays.

Numbers: chest to pelvis at most 60 deg target, 90 hard (existing test); pelvis to standing foot at most 45 deg (unsourced amount); the rest is chest off facing the leader, expected at most about 30 deg at cross landings

Change: Body: in HumanRetarget/PoseDetail, derive the pelvis yaw from the feet as now, then limit it to at most 45 deg from the standing foot toward the chest. Then limit the chest (torso yaw) to at most 60 deg from the pelvis, and leave the excess as the chest turning off the partner. Content: also author the pose torso already clamped by the same rule, so the beat-end keys agree with the body. New test (body): pelvis to chest at most 60 deg on every follower pose, citing Myers, falsified by setting the clamp to 180.

Rows: media.luna F beats 3.10 to 3.35 (the 40 HumanRetargetTests failures in content-r13 export g), every giro, vals.turn and ocho follower pose

Sources: https://chs.uky.edu/sites/default/files/2023-12/Myers_2008_Role%20of%20upper%20torso%20and%20pelvis%20during%20golf%20swing.pdf, https://openrepository.aut.ac.nz/bitstreams/d0dcc8f9-762b-4d35-8004-d5a88955e17d/download, https://pmc.ncbi.nlm.nih.gov/articles/PMC10904216, https://yangningyuan.blogspot.com/2023/06/, https://fredosaurus.com/tango/giro/, https://www.tanguito.co.uk/?p=24732, https://www.youtube.com/watch?v=3rRMGYbGHu8

## T5: DG-138: ocho family pivots (ochos, parada, sacada, sanguchito, ocho.cortado) (confidence medium-high)

Half turn (180 deg) pivots between crosses are sourced: Fredosaurus back and front ocho, FWF mocap 'almost 180', malevos 'more than 180 so the paths form an X'. A quarter turn only exits to face the leader (Fredosaurus 'W pivots only 90'). Under- and over-turning are allowed. After the pivot the step is straight back or forward in her hip frame, and stepping 'back across the line from the pivoting foot' is a named fault. Collection comes at the pivot: FWF mocap 'the pivot happens while the ankles are close together', and Tanguito 'heels together during the whole pivot'. Ocho cortado (Fredosaurus ?p=118): back rebote, forward +90, side rock, pivot -90 into a snap cruzada, and a front cross exit of -180. The lexicon adds 'a small spiral turn to take the returning front cross as a true forward step'.

Numbers: ocho pivot 180 deg (more than 180 allowed, 90 to exit facing him); ocho cortado +90, -90, -180

Change: Content: for each row listed, compare the authored standing foot turn with 180 (or 90 where the cue is an exit to face him). Re-author the foot angle so that the next step lands straight in the hip frame (T2 rule), keep the marks, and record each angle change against the citation. Where a row is an exit, 90 stays.

Rows: parada F0 (turn -32), F2 (-140), F4 and F5 (plus or minus 90); sacada F2 (-120), F5, F6 (90); sanguchito F7 (-80); ochos.forward, ochos.back, vals.ochos.back, ocho.cortado (shod rows)

Sources: https://fredosaurus.com/?p=28, https://fredosaurus.com/tango/front-ocho/, https://e-book.fwf.ac.at/api/object/o:2020/download, https://sites.google.com/a/malevos-tango.com/home/tangobasics/lesson-3-pivot-ocho, https://fredosaurus.com/?p=118, https://www.argentinetangosoutheast.co.uk/tango-lexicon.html, https://tanguito.co.uk/blog/tango-class-video-notes-11022015/

## T6: DG-138, solver: in-line marks and the free foot's natural side (confidence medium)

After T2, many giro and ocho starts lie in line behind the standing heel or ahead of the toe: the free foot left from where the step began. A foot in line beyond the toe or heel is not across the standing foot. It collects on its own anatomical side (Fredosaurus: brought next to the working leg; Junta: each step begins and ends with ankles and knees close), on the floor or nearly so (Moore skim; FWF 'thigh slightly lifted', no number).

Numbers: in-line band 0.08 m (solver-r13's line); collect centreline 0.08 m (collectGap, ANSUR); lift about 0 to 0.01 m (Dance Central 'lift over a pencil', ballroom)

Change: Solver, FootPath besideRoute: classify a mark whose lateral x is within 0.08 m of the standing foot's line and lies beyond the toe or heel as being on the moving foot's own side (left foot: left, right foot: right). Then the existing collect, turn and step-out route takes it. Only routes that were refused before change. Falsify: remove the rule, the T2 rows go back to held.

Rows: giro, media luna, vals.turn, ocho family rows after T2 and T3 content lands

Sources: https://fredosaurus.com/tango/front-ocho/, https://sites.google.com/site/stevenjoannatango/home/argentine-tango-dance-body-mechanic, https://www.best-ballroom.co.uk/blog.html, https://e-book.fwf.ac.at/api/object/o:2020/download

## T7: DG-138: milonguero and cruzada crosses in the dancer's own frame (confidence medium-low)

Crosses that really are in the own frame are sourced for close embrace (FWF p.172: in milonguero, 'side steps that cross behind or in front of the standing leg', and 'ochos ... less pivoting and more crossing over'). For these the free foot goes round the standing foot, not through it. A back cross passes behind the standing heel with the inside edge on the floor (Solis technique 13, 'behind the heel of your standing/pivoting foot'). Into the cruzada, the foot first reaches the standing ankle (R1, junta), then crosses in front and slides as it takes weight (Fredosaurus ?p=83 'W slides foot'; Howcast 8-step 'keeping your toes closed'). Touching is allowed in the cruzada (Howcast toes together, Tango-L instep against heel). Interpenetration (depth > 0) never is.

Numbers: no cm; contact gap 0 allowed in the cruzada and cruzada entry, depth 0

Change: Solver: a heel route for back crosses that keeps the foot on the floor (lift 0, Solis), passing behind the heel at least footGap from it. Round 12's heel route was lifted. Into the cross: collect at the ankle, then slide. Test note: OwnFeetClearanceTests does not measure feet on the floor (lift 0.002 m or less). Main must check that this is not a blind spot before counting any floor-slide clear, for example by measuring the floor-level depth in the probe.

Rows: ocho.milonguero F2, F7; cruzada F2, F3; salida.cruzada F5, F7; basic8 F4, F6

Sources: https://e-book.fwf.ac.at/api/object/o:2020/download, https://escuelatangoba.com/marcelosolis/tag/classes/page/123/, https://fredosaurus.com/?p=83, https://www.youtube.com/watch?v=wvewX55VADs

## T8: DG-138: ballroom in-line marks shorter than a foot (confidence medium)

Placing the foot on the standing foot's line is sourced (Delta/Moore 'placed on the line of the right foot', Finch 'ON (not across) the line', Dance Central). A step shorter than a foot is not: Dance Central says 'Tango walk, big step. Don't cut it short', and steps are shorter only with more turn. Small steps are named only for her ORT step 2, his ORT step 5, promenade link step 3 (small side step without weight) and the rock step 3. Ruling: where the chart has a walk, the in-line mark moves out to at least 0.297 m centre to centre (content-r13: 0.295 clears heel over toe; ORT F1 at 0.295 sits 1 mm under footGap). Where the chart names a small step, the mark leaves the line sideways by the Dance Central stance gap (feet 'together' may have an inch or two gap) instead of overlapping toe and heel. Roundalab's 'wider base' supports that.

Numbers: at least 0.297 m in line; small steps offset by 0.025 to 0.05 m gap beside the standing foot

Change: Content (author_steps.py ballroom figures): lengthen or offset these marks as above. Then the solver reruns the R13 probe and the in-line route diff (DerivedData/solver-r13-inline-route.diff). Partner legs stay hard.

Rows: ORT L0 end (0,0.21), L1 start (0,-0.21), F1 start (0,0.295); promenade L0 end and L1 start (0,0.195), F0 end (0,-0.195), F1 start (0,0.195)

Sources: https://delta.dance/2021/11/complex-simplicity-of-tango/, https://rounddancing.net/dance/articles/guest/finch/advancedtango.html, https://www.dancecentral.info/ballroom/international-style/tango/progressive-side-step, https://www.dancecentral.info/ballroom/international-style/tango/tango-technique, https://roundalab.org/wp-content/uploads/Standards/4-TG.pdf, https://www.dancecentral.info/ballroom/international-style/tango/open-reverse-turn-lady-outside

## T9: DG-138: ballroom CBMP crosses and partner legs (confidence medium-low)

In ballroom, an end across the standing foot's line is the chart for CBMP and PP-through steps (glossary; de Boer 'RF fwd & across in CBMP'). The sourced route is Moore's: skim to beside the supporting foot, then lift slightly and place. CBM is the hips and shoulders turning together, so these rows are not solved with a torso to hip twist. 'Body turns less' lag is under 90 deg (Finch: 1/4 then 1/8, inferred). The pass beside cleared back.corte L2 and side.step L3 but brought the partners' left shins to 0.041 m. Hilton allows knees and thighs to touch or be very close, and Frontiers says right legs go between the partner's legs. Neither covers shins, so the shin floor stays hard.

Numbers: ballroom partner allowance: knees and thighs only (Hilton, no number); shins 0.06 hard

Change: Solver keeps the in-line pass beside route ready, and it lands only on rows where partner shins stay at 0.06 m or more. Content checks each row's standing foot turn against the chart (3/8 = 135 where charted). No new torso twist for ballroom.

Rows: back.corte F1, F2, L2, L3; ORT F3, L2 to L5; promenade F4, L4; walks F3, F6, L3, L6; side.step L3

Sources: https://en.wikipedia.org/wiki/Glossary_of_partner_dance_terms, https://dance.djurredeboer.nl/standard/tango/outside_swivel.html, https://www.best-ballroom.co.uk/blog.html, https://en.wikipedia.org/wiki/Contra_body_movement, https://rounddancing.net/dance/articles/guest/finch/rotation.html, https://rounddancing.net/dance/articles/guest/hilton/tango.html, https://www.frontiersin.org/journals/sports-and-active-living/articles/10.3389/fspor.2022.941042/full

## T10: DG-138: marks touching the standing foot (confidence medium)

Tango: at a parada stop her feet are either apart with her weight between them (lexicon, the 'easiest' paradas) or heels together with toes apart (Howcast parada; Tanguito 'heels together during the whole pivot'; FWF turn-out about 45 deg between the feet). Both are sourced. Parallel feet overlapping are not. Ballroom: closes may have 'a very small gap' or 'an inch or two' (Dance Central), or the heel near the instep (Roundalab). Heels closing to heels is charted in the lady-inside ORT heel turn.

Numbers: tango heel V about 45 deg between the feet; ballroom close gap 0.025 to 0.05 m

Change: Content: re-author sanguchito F1 as feet apart (preferred, lexicon) or as a heel V with foot angles 45 deg apart and the heels touching, not overlapping. Ballroom touching marks follow T8.

Rows: sanguchito F1 start (-0.05,-0.06); promenade F0, F1; ORT F1 (see T8)

Sources: https://www.argentinetangosoutheast.co.uk/tango-lexicon.html, https://www.youtube.com/watch?v=FyuvHEA3i74, https://tanguito.co.uk/blog/tango-class-video-notes-11022015/, https://e-book.fwf.ac.at/api/object/o:2020/download, https://www.dancecentral.info/ballroom/international-style/tango/tango-technique, https://roundalab.org/wp-content/uploads/Standards/4-TG.pdf

## T11: DG-138: sanguchito and sacada authored via and collect false rows (confidence low)

Sanguchito: her extended foot sits between his feet with little or no weight (Fredosaurus ?p=137). His toes sit between her two feet in the reverse sandwich (Howcast). No source says whether her own feet touch, so own-feet contact stays not allowed. The pasada passes her free foot over his. Sacada: his foot goes where hers is leaving, a touch at the ankle, ball or low calf (Fredosaurus). The follower's back sacada involves a big back ocho pivot with the feet snapped together (tangostudent).

Numbers: 

Change: Content: remove collect false on sanguchito F6 and L3 where the free foot can collect beside its own ankle before stepping over or around (R1, junta), and re-route vias so that each dancer's own free foot passes beside their own ankle. Partner foot contact keeps its existing allowance.

Rows: sanguchito F6 (collect false), L2 (via), L3 (collect false), L4 (via); ORT F4 (via)

Sources: https://fredosaurus.com/?p=137, https://www.youtube.com/watch?v=OCFJYlFqj94, https://fredosaurus.com/tango/sacada/, https://tangostudent.blogspot.com/2018/05/back-sacadas-for-leaders-and-followers.html

## T12: DG-179: open embrace chest gap band and elastic opening (confidence medium)

The sources conflict: tangotopics gives 4 to 6 in, Keith (Tango-L) 1 to 2 in and calls 6 in 'not tango', Vandekier a 'minimal light', Sean at least 6 in in heat, Wikipedia 'as much as desired'. No measurement exists. Every source agrees the torsos do not touch (Fredosaurus 'Torsos will not be touching', FWF 'a little apart'). The structural sources agree the embrace opens only for the figure and closes again: Vandekier 2009, and FWF p.174 citing Bolasell 2011 and Morel 2011, 'changing from close in walking to more open in turns and figures'. Ruling: the sourced band is 0.025 to 0.15 m, the union of the two numeric definitions. Content-r14's target of 0.127 (OPEN_APART 0.480) is inside it and stands, as does the elastic open-then-close design in open_embrace.py. At settled poses in the open movements the gap is 0.025 to 0.15 m. Mid step it is never below 0 except on declared contact beats. Content-r14's ochos.back peaks of 0.173 are a timing defect: the leader 'moves back and forth with the follower, as is most common' (Fredosaurus front ocho), so his step is timed to hers. They are not a reason to lower the target. Re-ruling of R9: 0.10 to 0.15 is one glossary, not the floor.

Numbers: band 0.025 to 0.15 m at settled open poses; target 0.127; floor 0 at contact beats; peaks above 0.15 are a defect

Change: Content: keep scripts/content/open_embrace.py with OPEN_APART 0.480. Cite both numeric sources in its header and state the band. Re-time his steps in ochos.back and vals.ochos.back so the peak stays at or under 0.15. Add a kit test (content owns it, e.g. in SacadaFamilyTests or a new OpenEmbraceGapTests): settled open poses have a chest gap of 0.025 to 0.15 m, and gap is at least 0 except on listed contact beats. Falsify by running it on HEAD before the change (expect the 0.000 gaps to fail).

Rows: parada, sacada, sanguchito, ochos.forward, ochos.back, vals.ochos.back (ocho.cortado see T13)

Sources: https://tangotopics.com/topics-dictionary/open-embrace/, https://mailman.mit.edu/pipermail/tango-l/2007-July/004443.html, https://mailman.mit.edu/pipermail/tango-l/2007-April/003501.html, https://mailman.mit.edu/pipermail/tango-l/2009-February/009655.html, https://e-book.fwf.ac.at/api/object/o:2020/download, https://fredosaurus.com/tango/embrace/, https://fredosaurus.com/tango/front-ocho/

## T13: DG-179, DG-4 (a): ocho cortado embrace and ending (confidence medium)

Fredosaurus says the ocho cortado 'can be done in either open or close embrace'. Dymek says it replaces the forward ocho to keep chest contact. So staying close is sourced, and content-r14's finding that it can only be open at beat 2 is resolved by leaving it close. On DG-4 (a): every source ends the cortado in a cross (Fredosaurus 'snap cruzada to face', Howcast 'cut and slice you right back into the cross', lexicon 'returning front cross as a true forward step'), and it turns 90 deg clockwise overall, right side to right side. The app's 'walk and close' ending differs from all of them.

Numbers: +90, -90 into the cruzada; -180 front cross exit; 90 deg clockwise overall

Change: Content: take ocho.cortado out of the open_embrace plan and leave it close. File the cruzada ending as a re-author under DG-4 (a), done after the cruzada route in T7, because a figure must still end in the hold. The shod ocho.cortado partner legs (0.058) stay under DG-69.

Rows: tango.ocho.cortado (DG-179 list, DG-69 shod row, DG-138 shod F0)

Sources: https://fredosaurus.com/?p=118, https://mailman.mit.edu/pipermail/tango-l/2008-September/009107.html, https://www.youtube.com/watch?v=uE6_kwnfDCQ, https://www.argentinetangosoutheast.co.uk/tango-lexicon.html

## T14: DG-179 body: lean in the open embrace (confidence medium)

In open embrace each partner is over their own axis (Wikipedia, Figures of Argentine tango). Pastor ties forward lean to wider foot separation in close embrace only. The app's open lean of 10 deg is an unsourced drawing value. Ruling: the open figures at OPEN_APART are danced upright, and lean is not a lever for the gap. Today leanRoom(0.48) would give about 26 percent of 10 deg, about 2.6 deg, and the chests would move about 0.02 to 0.04 m nearer than content-r14's flat measure.

Numbers: lean 0 at 0.48 m apart; current leanFrom 0.47 and leanFull 0.50 give about 2.6 deg

Change: Body (SequenceEmbrace): raise leanFrom above OPEN_APART (for example 0.49) or measure the gap with lean on and leave it to content. In either case, measure the chest gap on the posed rig, not on flat ellipses. lesson.embrace.open keeps its lean, marked unsourced.

Rows: all DG-179 open figures

Sources: https://en.wikipedia.org/wiki/Figures_of_Argentine_tango, https://mailman.mit.edu/pipermail/tango-l/2007-July/004516.html

## T15: DG-179 body: arms in the open embrace (confidence medium)

Her closed side hand moves from his shoulder blade to his right upper arm or biceps, slightly above the elbow (Tanguito; FWF p.166 'the follower grasping the leader's upper arm slightly above elbow level'; tangotopics 'never on the Lead's shoulder'). His closed side hand stays on her back: Fredosaurus says her scapula, tangotopics the side of her rib cage about 6 in below the armpit, FWF the lower back just above the waist. These conflict on height, so Fredosaurus and tangotopics (scapula to rib height) win as the majority, and FWF's waist is the low bound. The joined hands sit at about her shoulder height (Fredosaurus; R9 reading unchanged). There is complete contact along the embracing arms (Wikipedia). The V shape, closer on the embrace side (FWF p.174, salon), is allowed but not required.

Numbers: his right hand about 0.15 m below her armpit; her left hand on his upper arm above the elbow; his left forearm 60 to 70 deg (tangotopics, axis ambiguous, low weight)

Change: Body (HumanRig arm targets): blend her left hand target from the scapula to his upper arm 0.05 to 0.10 m above the elbow as the chest gap goes from 0 to the open target, and slide his right hand to her rib cage side as it opens. holdSitsBetweenThemOnTheOpenSide stays as it is.

Rows: open figures; DG-176 back hand; DG-175 joined hold

Sources: https://tanguito.co.uk/blog/getting-the-frame-right-3/, https://e-book.fwf.ac.at/api/object/o:2020/download, https://tangotopics.com/topics-dictionary/open-embrace/, https://fredosaurus.com/tango/embrace/, https://en.wikipedia.org/wiki/Figures_of_Argentine_tango

## T16: DG-69 with DG-179: shod rows (confidence low-medium)

Open figures: content-r14's opening adds about 0.13 m at the open part, against content-r13's measured need of 0.02 to 0.03 m. Sanguchito should clear once it is open, and ocho.cortado stays close (T13). Giros: FWF p.174 (salon) opens the embrace in turns, which is a sourced basis for an elastic opening of the giro inside the band (gap at least 0.025, Keith's open embrace) and fits the measured 0.02 shift. Yang's close embrace radius of 0.15 to 0.30 m points the other way. This is a style choice. Ruling: allowed for giro.left and giro.right only if the shod rows still fail after T1 to T3, and with the FWF citation. Basic8 and salida.cruzada are walking figures ('close in walking'), get no room, and stay held.

Numbers: giro opening 0.02 to 0.05 m gap (inside 0.025 to 0.15)

Change: Content: after T12, rerun the shod overlay (DerivedData/content-r13-probe/shod.patch). Only if the giros still fail, apply open_embrace-style elastic opening to giro() (radius param, eased in and out) at the smallest gap in 0.025 to 0.05 that clears. GiroAxisTests then checks equal distance during the circling only.

Rows: shod: giro.left 0.059, giro.right 0.050, sanguchito margin, ocho.cortado 0.058; basic8 and salida.cruzada stay

Sources: https://e-book.fwf.ac.at/api/object/o:2020/download, https://mailman.mit.edu/pipermail/tango-l/2007-July/004443.html, https://yangningyuan.blogspot.com/2017/03/dancing-around-man.html

## T17: DG-4 (m), DG-42: giro radius (confidence medium)

The only number is Yang's 6 in to 1 ft (0.15 to 0.30 m) round his foot, a close embrace image from one blog. The app's 0.35 to 0.37 is 0.05 to 0.07 m outside it. Moving in would tighten partner legs, which are already short shod at 0.050. Partner leg clearance is hard and wins, so HOLD_RADIUS stays and the conflict is recorded. Steps go round him, not away (Tangology, Fredosaurus), and stay equidistant (MIT notes). far_side_room stays 0.

Numbers: source 0.15 to 0.30 m; app 0.355 (feet 0.35 and 0.37)

Change: None. Comment in giro(): cite Yang and say why 0.355 is kept. Optionally the probe reports partner legs at radius 0.30 for the record.

Rows: giro.left, giro.right, vals.turn

Sources: https://yangningyuan.blogspot.com/2017/03/dancing-around-man.html, https://tangology101.com/main.cfm/tagname/giros/id/7, https://web.mit.edu/al24406/www/dance/12july.html

## T18: DG-4 (l), (m): steps per turn and legs closer than 6 cm (confidence medium)

(m) 4 steps per turn for the giro is sourced (T1), with 3 as a harder variant and 6 or 8 as options. Legs closer than 6 cm: sourced for ballroom knees and thighs only (Hilton; Frontiers 'right leg between the partner's legs') and for the high sacada ('bumping thighs', Fredosaurus). There is no source for a general tango allowance, so 0.06 stays. (l) No vals-specific geometry source exists. 8 steps per turn is sourced in general (Tango-L), and quick on 2 or 3 and the turn amount remain for a teacher.

Numbers: 0.06 m stays for tango legs

Change: Content writes the answered parts into DG-4 in TODO.md with the citations; nothing in code.

Rows: DG-4 (l), (m)

Sources: https://mailman.mit.edu/pipermail/tango-l/2008-June/008526.html, https://rounddancing.net/dance/articles/guest/hilton/tango.html, https://fredosaurus.com/tango/sacada/

## Still unsourced

- Any giro, media luna or vals.turn pivot angle in degrees: the 180/180/0/0 pattern, the FWF 90 read against the partner and their reconciliation (T3) are main's geometry, not a quote.
- The vals.turn (about -45) and media luna (about -30) counter pivots after the back and side steps: Fredosaurus marks those steps as having no pivot.
- A tango-specific cap on chest to pelvis dissociation: the 60 deg target comes from golf and clinical trunk data, and the 45 deg pelvis to standing foot (hip rotation) amount has no source at all.
- A collect gap in cm: collectGap 0.08 stays the ANSUR ankle breadth inference.
- Giro radius beyond one blog (Yang 0.15 to 0.30); HOLD_RADIUS 0.355 itself.
- Open embrace chest gap: no measurement; the band 0.025 to 0.15 is the union of conflicting teacher and glossary figures, and the target 0.127 is a choice inside it.
- Open embrace lean in degrees (openLean 10 is a drawing value); the lean to distance link has no number.
- His right hand height (scapula, rib cage or waist conflict), elbow angles, and how far her hand slides along his arm as the gap opens.
- Lateral offset in salon or V embrace (Hoyt Ng was a question, not an observation); the V angle 70 to 90 is one glossary with self-contradictory wording.
- Media luna steps per half turn (the app's three 60 deg steps).
- Any vals-specific turn geometry.
- Free foot lift height at collect or in a pass (FWF 'slightly lifted' and Dance Central 'over a pencil' give no tango number).
- Whether her own feet touch in the sanguchito or sacada.
- How much the ballroom body lags the feet in turns ('body turns less' has no number; under 90 deg is inferred from Finch).
- Ballroom shin-to-shin closeness below 0.06 m (Hilton covers knees and thighs only).
- The giro elastic opening amount for the shod rows (T16) beyond lying inside the sourced band.
- Ocho cortado's exact cruzada ending and how it returns to the hold.

## Plan

Order and owners. Paths follow the parallel-workers rule: one owner per path and pathspec-limited commits. Main gates and falsifies each step.

1. content (scripts/content, Resources/steps), first, because both other workers measure on its export. Measure first, before any edit: rewrite the content-r13 probe author_steps.straight.py so that each step's line runs from the collect point beside the standing ankle to the landing mark (T2), not from the previous mark. Print, per follower row of giro.left, giro.right, media.luna and vals.turn: the foot headings, the pivots with their signs and their sum per cycle (expect +360 for giro.left), the start and end x and y in the end frame (expect each on the free foot's own side or in line beyond toe or heel), and the chest to hip split with the chest facing him (expect up to about 135 in the giro and about 120 in the media luna). If the hand check in T2 does not reproduce, stop and report. Then land T1 to T3 in giro(), media_luna() and vals.turn: foot angles from the step headings, pivots with the turn's sign, and the torso authored with the T4 clamp. Commit 1: the giro pair. Commit 2: the media luna. Commit 3: vals.turn. Each regenerates the JSON and runs the R13 probe (DerivedData/solver-r13-a Probe). Then T5 row by row on the ocho family (parada, sacada, sanguchito), one commit per figure, each with its angle and citation. Then DG-179: keep content-r14's open_embrace.py, cite both numeric sources, take ocho.cortado out (T13), re-time his ochos.back and vals.ochos.back steps for a peak of 0.15 or less, add the gap band test (T12) and falsify it on HEAD. Then the T8 and T10 ballroom and touching marks. Last, the shod overlay rerun (T16), touching the giros only if they still fail.

2. body (Motion/HumanRig, HumanRetarget, SequenceEmbrace, PoseDetail), in parallel with content from the start, on HEAD. Measure first: the maximum pelvis to chest yaw split per follower figure on HEAD (media luna 134 is the known worst), and on content-r14's export the posed chest gap with lean on at OPEN_APART 0.48 against the flat 0.127. Then T4: pelvis limited to 45 deg from the standing foot toward the chest, chest limited to 60 deg from the pelvis, a new test at 60 deg citing Myers, falsified by setting the clamp to 180, and the 90 deg invariant kept. Then T14: open figures upright at 0.48 (leanFrom above OPEN_APART), with a gap remeasure. Then T15: arm targets blend with the gap, and holdSitsBetweenThemOnTheOpenSide and the arm reach tests rerun. Hand content the final clamp numbers so the authored torso agrees with them.

3. solver (CouplePoseSolver, FootPath, OwnFeetClearanceTests), starting once content's giro commit exists. Measure first: on content's export, with no solver change, how many of the 22 giro-family rows besideRoute takes and why each refusal happens. Then T6: in-line marks beyond toe or heel count as on the free foot's own side. Falsify by removing the rule (the rows go back to held). Update throughToday's count. Then T7: a heel route on the floor for the milonguero and cruzada crosses. Before counting any floor-slide clear, measure the floor-level depth that the own feet test skips (at or under 0.002 m lift) and report it to main as a possible blind spot. Then retry the in-line pass beside route (T8, T9) on content's lengthened ballroom marks, landing it only where partner shins stay at 0.06 or more. Last, recheck the 4 shod own feet rows (five.step F1, ocho.cortado F0, ochos.forward F0, sacada F1).

Gates: the kit suite with pass, fail, skip and known issue counts after each commit; the app unit suite after content commits that change JSON (skeletonLandsOnThePose). TODO.md DG-138, DG-179, DG-69 and DG-4 get the T-rulings and every new held count the same turn. Sahil should know two things: T3 and T4 rest partly on main's geometry rather than a quote, and the open gap band (T12) replaces R9's 0.10 to 0.15 floor. Both are cheap to reverse.

## Corrections after the probes (main, 2026-12-08)

- T2/T3 (giro-r14 probe, collectGap 0.08): the hand check reproduces. The measured pivots replace T3's round figures: giro.left entry -67.7, then +194.4, +187.7, -7.6; giro.right -53.3, -194.4, +14.4, +7.7; media luna +124.7, -42.2, -54.6, then +54.6, +42.2; vals.turn +125.5, -64.9, -83.5, +173.5, +154.9, -64.9, -83.5, +173.5. The counter pivots stay unsourced.
- T2 wording: a back step's start is on its own side when read in the START frame, before the pivot, which is how collect then pivot and besideRoute judge it. In the end frame it lies across. Side step starts lie in line behind the heel or ahead of the toe.
- T4 landing order: giro-r14 lands with the chest to hips at most 90 (the existing invariant), and re-authors to the 60 plus 45 clamp once body-r14 lands it.
- Own feet test (solver-r14 item 0): feet on the floor were skipped. 18 rows go in up to 0.032 m at floor level, all already held. The test now measures both feet on the floor too.
- T13 overridden (main, 2026-12-08): the ocho cortado stays OPEN at beat 2. Fredosaurus says it "can be done in either open or close embrace", so open is sourced too, and opening clears its margin (0.1309) and the DG-143 exemption. Close remains a valid variant.
- T14 applied as option (a): the open figures stand upright at OPEN_APART 0.48 (each partner on their own axis). Today's lean model leaned 2.5 to 3.5 deg there and cut the drawn chest gap to 0.078 to 0.100, out of the band.
- T13 restored (main, later 2026-12-08): upright at the open distance, the ocho cortado has no clean opening (her step adds an own feet row 0.019 m into; his back step gives partner legs 0.046). It goes back to HEAD marks with the label "close" (Fredosaurus: either embrace; Dymek: it keeps chest contact). The DG-143 exemption stays. The 0.1309 margin was measured with the old lean.
- T12 for the sanguchito only (main): its settled gap may use the sourced lower range 0.025 to 0.1016 (Keith on Tango-L, 1 to 2 in). Her chest is turned 25 to 30 deg off him there, and at 0.09 to 0.115 his hand is 3.8 to 7.0 cm in front of her back. Every other open figure keeps 4 to 6 in.
- T14 landed (2451f51): the lean starts at 0.503 m apart and is full at the lesson's 0.52, so the open figures stand upright. The leanRoom per-mm bound rose from 0.05 to 0.1 because the ramp is shorter; the per-beat continuity test is the real gate.
- T15 landed (18eb961): her hand 0.075 m above his elbow (FWF p.166, Tanguito). His hand blends from her shoulder blade to her rib side, 6 in under the armpit (tangotopics; ANSUR II armpit depth), as the gap opens.

## Round 14 leads research (wf_9b9e0bf7-086, 13 agents, 86 claims kept after refetch). Full output: documentation/research/2026-12-08-round14-leads-research.json

Main's rulings on the synthesis (U1 to U5):
- U1 giro.left side step: her hips face him at the side-step landings (tangoe14 giro teaching notes, mirrored), scoped to side steps only, never global. Plus his free right foot collected beside or behind his standing left (Wikipedia molinete "foot stays behind the body"; Tangology: he stands on one leg). Opening the circle is rejected (tangoe14 "not closer or further away"; Fredosaurus "don't step away"). To try: giro2-r14.
- U2 giro.right hand: a7c45c1's slide round his side stays, recorded under DG-183. Main read the tangotopics fault: it is the "chicken arm", a held hand on his ribs with the elbow bent out at 90 and the shoulder raised. a7c45c1 is a straight arm for about half a beat. Fredosaurus: "Open and close the embrace by sliding your arms." Preferred replacement to try: her chest square on him in giro figures up to the 90 invariant (Fredosaurus giro "chest facing the leader as much as possible"; Yang "high degree of dissociation"; T4's 60 is a golf figure), and her hand higher, behind his right upper arm under the shoulder (Novitz, Tango-L 2007-April/003593). If that clears the gate without the slide, it replaces a7c45c1. To try: hand2-r14.
- U3 media luna, U4 vals.turn: her collect stays touching on her own side (collectGap 0.08 is touching ankles; not below 0.075). Keep the swept pass for vals (Stermitz on Tango-L). The lever is his free right foot collected beside or behind his standing left (Wikipedia molinete; Fredosaurus leader footwork). To try: giro2-r14.
- U5 cruzada entry (DG-182): sourced shape is heel up, knee across in front of the standing knee, calf pressed on the shin, ball landing behind the standing ball (Christopher on Tango-L 2007; Ladas). The ball passing over the standing forefoot rises up to about 3.5 cm and no source gives a height. Held for Sahil or a teacher; not landed.
- No source found: a collect gap number, a far-side collect, a larger circle for media luna or vals, a degree cap for dissociation in tango, his free foot distance, a hip tolerance, the cruzada ball lift, any shin clearance under 0.06.
