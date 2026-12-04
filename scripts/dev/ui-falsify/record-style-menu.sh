#!/usr/bin/env bash
# Falsifies MusicUITests/testRecordSheetOffersBallroomTango.
# Mutation: the record sheet style menu ignores a tap
# Usage: scripts/dev/ui-falsify/record-style-menu.sh [--dry | --build-check]
. "$(dirname "$0")/lib.sh"
FILE='App/Sources/Music/SongRecordView.swift'
SUITE='MusicUITests'
TEST='testRecordSheetOffersBallroomTango'
OLD='SongStyleItems(current: style) { style = $0 }'
NEW='SongStyleItems(current: style) { _ in }'
falsify_main "$@"
