#!/bin/bash
# Builds the human figures from Quaternius "Universal Base Characters" (Standard, CC0):
#   male   -> App/Sources/Figures/Models/HumanLeader.usdz
#   female -> App/Sources/Figures/Models/HumanFollower.usdz, with bare body textures, and
#             App/Sources/Figures/Models/FollowerOutfits.png, the mask her outfits are painted from (DG-67)
#
# Usage: scripts/figures/build-human-figures.sh "/path/to/Universal Base Characters[Standard].zip"
#
# Hair (DG-31): add_hair.py merges a hairstyle from the pack's "Rigged to Head Bone" folder into the
# character as one more mesh on its skin. Clothes (DG-30): paint_clothes.swift repaints the leader's body
# textures and writes the follower's outfit mask.
#
# Uses only tools macOS ships: usdcat reads glTF (written to stdout, because its -o and usdzip cannot
# write inside the Claude Code sandbox), resize.swift shrinks the 2048 px textures (sips also writes to
# the blocked system temp folder), name_joints.py gives the joints readable paths, pack_usdz.py packs the usdz,
# usdchecker checks it. Idempotent: re-running rebuilds both files from the zip.
set -euo pipefail

zip=${1:?usage: $0 path/to/Universal-Base-Characters.zip}
repo=$(cd "$(dirname "$0")/../.." && pwd)
out="$repo/App/Sources/Figures/Models"
texture_px=${TEXTURE_PX:-1024}

work=$(mktemp -d "${TMPDIR:-/tmp}/human-figures.XXXXXX")
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/pack" "$work/build" "$out"
unzip -q "$zip" -d "$work/pack"
src=$(find "$work/pack" -type d -name "Godot - UE" | head -1)
[ -n "$src" ] || { echo "no 'Godot - UE' glTF folder in $zip" >&2; exit 1; }
grep -q "CC0" "$(find "$work/pack" -name 'License*.txt' | head -1)" || { echo "licence is not CC0" >&2; exit 1; }

hair_dir=$(find "$work/pack" -type d -name "glTF (Godot -Unreal)" -path "*Rigged to Head Bone*" | head -1)
[ -n "$hair_dir" ] || { echo "no rigged hairstyles folder in $zip" >&2; exit 1; }

build() { # gltf base name, output name, leader|follower, hairstyle
    local gltf=$1 name=$2 role=$3 hair=$4 dir="$work/build/$2"
    mkdir -p "$dir"
    python3 -I "$repo/scripts/figures/add_hair.py" "$src/$gltf.gltf" "$hair_dir/$hair.gltf" "$src/${gltf}_Dressed.gltf"
    (cd "$src" && usdcat "${gltf}_Dressed.gltf") > "$dir/$name.usda"
    python3 -I "$repo/scripts/figures/name_joints.py" "$dir/$name.usda"
    # usdcat turns "X_png.png" into "X.png.png". Point every texture at a file that exists.
    local files=()
    while read -r tex; do
        local real=$tex
        [ -f "$src/$real" ] || real=${tex%.png.png}_png.png
        [ -f "$src/$real" ] || real=${tex%.png.png}.png
        [ -f "$src/$real" ] || { echo "$name: texture $tex not found" >&2; exit 1; }
        if [ "$real" != "$tex" ]; then
            sed -i '' "s|@$tex@|@$real@|g" "$dir/$name.usda"
        fi
        swift -module-cache-path "$work/swift-cache" "$repo/scripts/figures/resize.swift" "$src/$real" "$dir/$real" "$texture_px"
        files+=("$dir/$real")
    done < <(grep -o '@[^@]*\.png@' "$dir/$name.usda" | tr -d @ | sort -u)
    # The follower's textures stay bare; her outfits are painted in the app from this mask (DG-67).
    local mask=()
    [ "$role" = follower ] && mask=("$out/FollowerOutfits.png")
    swift -module-cache-path "$work/swift-cache" "$repo/scripts/figures/paint_clothes.swift" "$src/$gltf.gltf" "$role" "$dir" ${mask[@]+"${mask[@]}"}
    python3 -I "$repo/scripts/figures/pack_usdz.py" "$dir/$name.usdz" "$dir/$name.usda" "${files[@]}"
    usdchecker "$dir/$name.usdz"
    cp "$dir/$name.usdz" "$out/$name.usdz"
    echo "$out/$name.usdz $(du -h "$out/$name.usdz" | cut -f1)"
}

build Superhero_Male_FullBody HumanLeader leader Hair_SimpleParted
build Superhero_Female_FullBody HumanFollower follower Hair_Buns
