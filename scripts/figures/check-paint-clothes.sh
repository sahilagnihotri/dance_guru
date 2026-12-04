#!/bin/bash
# Checks scripts/figures/paint_clothes.swift (DG-39): runs the real painter on a small synthetic body and
# samples the base colour texture (leader) and the outfit mask (follower) at known chest, thigh, sleeve,
# foot and hand texels, failing if they are not what the painter writes.
#
# What this is and is not. The painter needs the Quaternius glTF pack, which is not in the repo, so this builds
# a one mesh glTF of six flat quads (chest, thigh, sleeve, foot, hand, back), each in its own 8 texel cell
# of an 80x80 texture of uniform skin tone (200 150 120), each at a chosen bind pose position under a chosen
# joint. The painter reads positions, UVs, joint names and weights only, so this exercises its real
# classification and repaint code on the same inputs the build gives it. Because the leader's base texture
# is uniform every texel has the mean brightness, so the cloth shade factor is exactly 1 and the expected
# colour is the outfit colour in sRGB (leader: white shirt, charcoal trousers, black shoes). The follower's
# base copy has a grey (100 100 100) band in the back cell, standing for painted underwear the painter must
# turn back into skin.
# The expected values below are written out here from the painter's table, not computed by the painter, so
# a change to a colour or a height band in paint_clothes.swift fails this check until it is changed here too.
# It does NOT check the real figure's UV layout or the runtime OutfitPainter in the app (DG-76: the follower
# ships bare textures and the app dresses her; see App/Sources/Figures/Models/README.md).
#
# Usage: scripts/figures/check-paint-clothes.sh [--keep]    exit 0 on pass. Needs swift and python3.
set -uo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
painter="${PAINTER:-$here/paint_clothes.swift}"
work="$(mktemp -d "${TMPDIR:-/tmp}/paint-check.XXXXXX")"
[ -n "$work" ] && [ -d "$work" ] || { echo "no temp dir" >&2; exit 2; }
[ "${1:-}" = --keep ] || trap 'rm -rf "$work"' EXIT
export MODULE_CACHE_DIR="$work/modcache"; mkdir -p "$work/modcache"

python3 -I - "$work" <<'PY' || exit 2
import json, struct, sys, zlib
w = sys.argv[1]
S = 80
def png(path, rgba, grey=None):
    def px(x): return bytes(grey if grey and 64 + 4 <= x + 0 < 64 + 8 else rgba)
    raw = b"".join(b"\0" + b"".join(px(x) for x in range(S)) for _ in range(S))
    def ch(t, d): c = struct.pack(">I", len(d)) + t + d; return c + struct.pack(">I", zlib.crc32(t + d))
    open(path, "wb").write(b"\x89PNG\r\n\x1a\n" + ch(b"IHDR", struct.pack(">IIBBBBB", S, S, 8, 6, 0, 0, 0)) + ch(b"IDAT", zlib.compress(raw)) + ch(b"IEND", b""))
for n, c in (("base.png", (200, 150, 120, 255)), ("normal.png", (128, 128, 255, 255)), ("rough.png", (255, 200, 0, 255))):
    png(f"{w}/{n}", c)
png(f"{w}/base-grey.png", (200, 150, 120, 255), (100, 100, 100, 255))
# name, joint, position (x, y, z), cell column. Each cell is 8 texels wide at x = 4 + 12 * column.
cells = [("chest", "spine_03", (0.0, 1.30, 0.10)), ("thigh", "thigh_l", (0.10, 0.60, 0.0)),
         ("sleeve", "upperarm_l", (0.40, 1.40, 0.0)), ("foot", "foot_l", (0.12, 0.05, 0.06)),
         ("hand", "hand_l", (0.50, 1.40, 0.0)), ("back", "spine_03", (0.0, 1.20, -0.10))]
joints = sorted({j for _, j, _ in cells}); jn = {j: i for i, j in enumerate(joints)}
pos, uv, jj, ww, idx = b"", b"", b"", b"", b""
for k, (_, j, p) in enumerate(cells):
    x0, y0 = (4 + 12 * k) / S, 28 / S
    for dx, dy in ((0, 0), (8 / S, 0), (8 / S, 8 / S), (0, 8 / S)):
        pos += struct.pack("<3f", *p); uv += struct.pack("<2f", x0 + dx, y0 + dy)
        jj += bytes([jn[j], 0, 0, 0]); ww += struct.pack("<4f", 1, 0, 0, 0)
    b = 4 * k; idx += struct.pack("<6H", b, b + 1, b + 2, b, b + 2, b + 3)
parts = [pos, uv, jj, ww, idx]; offs = []; blob = b""
for p in parts: offs.append(len(blob)); blob += p + b"\0" * (-len(p) % 4)
open(f"{w}/body.bin", "wb").write(blob)
n = 4 * len(cells)
views = [{"buffer": 0, "byteOffset": o, "byteLength": len(p)} for o, p in zip(offs, parts)]
acc = [{"bufferView": 0, "count": n, "componentType": 5126, "type": "VEC3"},
       {"bufferView": 1, "count": n, "componentType": 5126, "type": "VEC2"},
       {"bufferView": 2, "count": n, "componentType": 5121, "type": "VEC4"},
       {"bufferView": 3, "count": n, "componentType": 5126, "type": "VEC4"},
       {"bufferView": 4, "count": 6 * len(cells), "componentType": 5123, "type": "SCALAR"}]
g = {"asset": {"version": "2.0"}, "buffers": [{"uri": "body.bin", "byteLength": len(blob)}], "bufferViews": views, "accessors": acc,
     "nodes": [{"name": j} for j in joints], "skins": [{"joints": list(range(len(joints)))}],
     "meshes": [{"primitives": [{"attributes": {"POSITION": 0, "TEXCOORD_0": 1, "JOINTS_0": 2, "WEIGHTS_0": 3}, "indices": 4, "material": 0}]}],
     "materials": [{"pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicRoughnessTexture": {"index": 2}}, "normalTexture": {"index": 1}}],
     "textures": [{"source": i} for i in range(3)], "images": [{"uri": u} for u in ("base.png", "normal.png", "rough.png")]}
json.dump(g, open(f"{w}/body.gltf", "w"))
PY

fails=0
check() { if [ "$2" = ok ]; then echo "PASS $1"; else echo "FAIL $1: $2"; fails=$((fails + 1)); fi; }

# Samples one texel of a PNG (8 bit RGB, RGBA or grey, any filter) and prints its channels.
sample() { python3 -I - "$1" "$2" "$3" <<'PY'
import struct, sys, zlib
d = open(sys.argv[1], "rb").read(); x, y = int(sys.argv[2]), int(sys.argv[3])
i = 8; idat = b""
while i < len(d):
    n, t = struct.unpack(">I4s", d[i:i + 8]); body = d[i + 8:i + 8 + n]
    if t == b"IHDR": w, h, depth, ctype = struct.unpack(">IIBB", body[:10])
    if t == b"IDAT": idat += body
    i += 12 + n
assert depth == 8 and ctype in (0, 2, 6), f"unsupported png depth={depth} type={ctype}"
bpp = {0: 1, 2: 3, 6: 4}[ctype]; raw = zlib.decompress(idat); stride = w * bpp; prev = bytearray(stride); rows = []
for r in range(h):
    f = raw[r * (stride + 1)]; line = bytearray(raw[r * (stride + 1) + 1:(r + 1) * (stride + 1)])
    for k in range(stride):
        a = line[k - bpp] if k >= bpp else 0; b = prev[k]; c = prev[k - bpp] if k >= bpp else 0
        if f == 1: line[k] = (line[k] + a) & 255
        elif f == 2: line[k] = (line[k] + b) & 255
        elif f == 3: line[k] = (line[k] + (a + b) // 2) & 255
        elif f == 4:
            p = a + b - c; pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
            line[k] = (line[k] + (a if pa <= pb and pa <= pc else b if pb <= pc else c)) & 255
    rows.append(line); prev = line
v = list(rows[y][x * bpp:(x + 1) * bpp])
print(*(v * 3 if bpp == 1 else v[:3]))
PY
}

# Cell k has its centre at x = 4 + 12 * k + 4, y = 32.
cx() { if [ "$1" = out ]; then echo 1; else echo $((8 + 12 * $1)); fi; }

run_painter() { swift -module-cache-path "$work/modcache" "$painter" "$@"; }
# within <got> <want>: every channel of "r g b" is within 1 of the wanted ones (rounding).
within() { local g=($1) w=($2) i; for i in 0 1 2; do [ $(( ${g[$i]} - ${w[$i]} )) -le 1 ] && [ $(( ${w[$i]} - ${g[$i]} )) -le 1 ] || return 1; done; }
expect_px() { # label png cell want
  local got; got="$(sample "$2" "$(cx "$3")" 32)"
  if within "$got" "$4"; then check "$1" ok; else check "$1" "got [$got] wanted [$4]"; fi
}

echo "== leader =="
mkdir -p "$work/l"; cp "$work/base.png" "$work/normal.png" "$work/rough.png" "$work/l/"
run_painter "$work/body.gltf" leader "$work/l" >"$work/l.out" 2>&1; rc=$?
[ $rc = 0 ] || { echo "painter failed rc=$rc"; cat "$work/l.out"; exit 1; }
# Cells: 0 chest, 1 thigh, 2 sleeve, 3 foot, 4 hand (5 back is the follower's). Expected sRGB: shirt (0.86, 0.86, 0.84) = 239 239 236,
# trousers (0.07, 0.07, 0.08) = 75 75 80, shoes (0.02, 0.02, 0.02) = 39 39 39, bare hand stays 200 150 120.
expect_px "leader chest is shirt white"      "$work/l/base.png" 0 "239 239 236"
expect_px "leader thigh is charcoal trouser" "$work/l/base.png" 1 "75 75 80"
expect_px "leader sleeve is shirt white"     "$work/l/base.png" 2 "239 239 236"
expect_px "leader foot is black shoe"        "$work/l/base.png" 3 "39 39 39"
expect_px "leader hand stays bare skin"      "$work/l/base.png" 4 "200 150 120"
# Roughness green: shirt 0.8 = 204, trousers 0.75 = 191, shoes 0.3 = 77 (blue, metallic, is zeroed).
for c in "0 204" "1 191" "3 77"; do set -- $c
  g="$(sample "$work/l/rough.png" "$(cx $1)" 32)"; within "$g" "255 $2 0" && check "leader roughness cell $1" ok || check "leader roughness cell $1" "got [$g]"; done
g="$(sample "$work/l/rough.png" "$(cx 4)" 32)"; within "$g" "255 200 0" && check "leader hand roughness untouched" ok || check "leader hand roughness untouched" "got [$g]"
# A texel outside every cell is untouched.
expect_px "texel outside the body is untouched" "$work/l/base.png" out "200 150 120"

echo "== follower =="
mkdir -p "$work/f"; cp "$work/normal.png" "$work/rough.png" "$work/f/"; cp "$work/base-grey.png" "$work/f/base.png"
run_painter "$work/body.gltf" follower "$work/f" "$work/mask.png" >"$work/f.out" 2>&1; rc=$?
[ $rc = 0 ] || { echo "painter failed rc=$rc"; cat "$work/f.out"; exit 1; }
# Mask bits: body 1, classic 2, slit 4, open back 8, sandal 16, court 32. Her textures stay bare.
expect_px "follower chest mask is body+classic+slit+openBack" "$work/mask.png" 0 "15 15 15"
expect_px "follower thigh mask is body+classic+slit+openBack" "$work/mask.png" 1 "15 15 15"
expect_px "follower sleeve (arm) mask is body only"           "$work/mask.png" 2 "1 1 1"
expect_px "follower foot mask is body+sandal+court"           "$work/mask.png" 3 "49 49 49"
expect_px "follower hand mask is body only"                   "$work/mask.png" 4 "1 1 1"
expect_px "follower outside the body mask is 0"               "$work/mask.png" out "0 0 0"
expect_px "follower base texture left bare"                   "$work/f/base.png" 0 "200 150 120"
expect_px "follower back mask is body+classic+slit"           "$work/mask.png" 5 "7 7 7"
expect_px "follower back underwear grey painted as skin"      "$work/f/base.png" 5 "200 150 120"

[ $fails = 0 ] && echo "all passed" || echo "$fails failed"
exit $fails
