#!/usr/bin/env bash
# Falsifies PracticeUITests/testBuiltInRhythmShowsTheCompetitionTempoOnlyForBallroomTango.
# Mutation: the built-in rhythm never shows a tempo hint
# Usage: scripts/dev/ui-falsify/tempo-hint.sh [--dry | --build-check]
. "$(dirname "$0")/lib.sh"
FILE='App/Sources/Practice/PracticeView.swift'
SUITE='PracticeUITests'
TEST='testBuiltInRhythmShowsTheCompetitionTempoOnlyForBallroomTango'
OLD='PracticeTempo.hint(model.style, bpm: model.bpm)'
NEW='Optional<String>.none'
falsify_main "$@"
