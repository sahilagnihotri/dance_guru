#!/usr/bin/env bash
# Falsifies EndToEndUITests/testLeaderPractisesTwoPhrasesOfTangoAndFindsTheVideoInTheLibrary.
# Mutation: the style menu drops the dance from its value, so Ballroom: Tango reads Tango
# Usage: scripts/dev/ui-falsify/end-to-end-menus.sh [--dry | --build-check]
. "$(dirname "$0")/lib.sh"
FILE='App/Sources/DancePicker.swift'
SUITE='EndToEndUITests'
TEST='testLeaderPractisesTwoPhrasesOfTangoAndFindsTheVideoInTheLibrary'
OLD='compact ? name(style) : "\(style.dance.displayName): \(style.displayName)"'
NEW='compact ? name(style) : style.displayName'
falsify_main "$@"
