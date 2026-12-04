#!/usr/bin/env bash
# Falsifies MusicUITests/testAllSongsToggleShowsASongOfAnotherStyle.
# Mutation: the every style toggle changes nothing
# Usage: scripts/dev/ui-falsify/all-songs.sh [--dry | --build-check]
. "$(dirname "$0")/lib.sh"
FILE='App/Sources/Practice/PracticeView.swift'
SUITE='MusicUITests'
TEST='testAllSongsToggleShowsASongOfAnotherStyle'
OLD='showAll ? songs : songs.filter { $0.style == style }'
NEW='songs.filter { $0.style == style && true }'
falsify_main "$@"
