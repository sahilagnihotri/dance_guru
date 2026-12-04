#!/usr/bin/env bash
# Falsifies OutfitSettingUITests/testDressAndShoesPickersRepaintTheFollower.
# Mutation: the follower always wears the standard outfit
# Usage: scripts/dev/ui-falsify/outfit-pickers.sh [--dry | --build-check]
. "$(dirname "$0")/lib.sh"
FILE='App/Sources/Figures/CoupleView.swift'
SUITE='OutfitSettingUITests'
TEST='testDressAndShoesPickersRepaintTheFollower'
OLD='await scene.wear(Outfit(dress: dress, shoes: shoes))'
NEW='await scene.wear(Outfit.standard)'
falsify_main "$@"
