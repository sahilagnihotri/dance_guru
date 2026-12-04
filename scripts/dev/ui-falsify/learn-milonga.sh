#!/usr/bin/env bash
# Falsifies LearnScreenUITests/testPickingMilongaOnLearnListsTheTraspie.
# Mutation: choosing a style in the menu no longer changes the style
# Usage: scripts/dev/ui-falsify/learn-milonga.sh [--dry | --build-check]
. "$(dirname "$0")/lib.sh"
FILE='App/Sources/DancePicker.swift'
SUITE='LearnScreenUITests'
TEST='testPickingMilongaOnLearnListsTheTraspie'
OLD='settings.style = style'
NEW='settings.style = settings.style'
falsify_main "$@"
