#!/usr/bin/env bash
# Falsifies PracticeUITests/testChangingTheLevelOnPractice.
# Mutation: every level is offered, including Advanced with no figure
# Usage: scripts/dev/ui-falsify/practice-level.sh [--dry | --build-check]
. "$(dirname "$0")/lib.sh"
FILE='App/Sources/DancePicker.swift'
SUITE='PracticeUITests'
TEST='testChangingTheLevelOnPractice'
OLD='library.contains { !$0.isLesson && $0.style == style && $0.level == level }'
NEW='library.contains { _ in true }'
falsify_main "$@"
