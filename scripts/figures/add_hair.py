#!/usr/bin/env python3
"""Merge a hairstyle from the pack's "Rigged to Head Bone" glTF folder into a character glTF.

The hair becomes one more skinned mesh on the character's own skin, so it follows the head with no app
code, the same way the eyebrows and eyes already do. Both files must use the same 65 joint skeleton in
the same order; the script checks the joint names and stops if they differ.

The hair's binary buffer is copied next to the output as a second buffer, and its texture uris are
rewritten to plain file names, which the build script resolves in the character's folder.

Usage: add_hair.py CHARACTER.gltf HAIR.gltf OUT.gltf
"""
import json
import os
import shutil
import sys

char_path, hair_path, out_path = sys.argv[1:4]
char = json.load(open(char_path))
hair = json.load(open(hair_path))


def joint_names(g):
    return [g["nodes"][j]["name"] for j in g["skins"][0]["joints"]]


if joint_names(char) != joint_names(hair):
    sys.exit(f"{hair_path}: skeleton differs from {char_path}")
if len(hair["buffers"]) != 1 or len(hair["meshes"]) != 1:
    sys.exit(f"{hair_path}: expected one buffer and one mesh")

out_dir = os.path.dirname(os.path.realpath(out_path))
hair_name = os.path.splitext(os.path.basename(hair_path))[0]
hair_bin = f"{hair_name}_hair.bin"
shutil.copyfile(os.path.join(os.path.dirname(hair_path), hair["buffers"][0]["uri"]), os.path.join(out_dir, hair_bin))

base = {k: len(char.get(k, [])) for k in ("buffers", "bufferViews", "accessors", "images", "textures",
                                          "samplers", "materials", "meshes")}
char.setdefault("buffers", []).append({"uri": hair_bin, "byteLength": hair["buffers"][0]["byteLength"]})
for view in hair["bufferViews"]:
    char["bufferViews"].append({**view, "buffer": base["buffers"]})
for accessor in hair["accessors"]:
    char["accessors"].append({**accessor, "bufferView": accessor["bufferView"] + base["bufferViews"]})
# A texture the character already has (the eyebrows share the hair's files) is reused rather than added
# again: usdcat names textures by entry, so a second entry for one file becomes "T_Hair_1_BaseColor1.png",
# which does not exist.
image_index = []
for image in hair.get("images", []):
    uri = os.path.basename(image["uri"])
    known = [i for i, im in enumerate(char["images"]) if im.get("uri") == uri]
    if known:
        image_index.append(known[0])
    else:
        image_index.append(len(char["images"]))
        char["images"].append({**image, "uri": uri})
sampler_index = []
for sampler in hair.get("samplers", []):
    sampler_index.append(len(char.setdefault("samplers", [])))
    char["samplers"].append(sampler)
texture_index = []
for texture in hair.get("textures", []):
    source = image_index[texture["source"]]
    known = [i for i, t in enumerate(char["textures"]) if t.get("source") == source]
    if known:
        texture_index.append(known[0])
        continue
    t = {**texture, "source": source}
    if "sampler" in texture:
        t["sampler"] = sampler_index[texture["sampler"]]
    texture_index.append(len(char["textures"]))
    char["textures"].append(t)


def remap_textures(value):
    """Material texture references point at the merged texture list."""
    if isinstance(value, dict):
        return {k: (texture_index[v] if k == "index" else remap_textures(v)) for k, v in value.items()}
    return value


for material in hair.get("materials", []):
    # A distinct name: the character's eyebrow material has the same one, and usdcat makes prims from names.
    char["materials"].append({**remap_textures(material), "name": f"{material.get('name', 'Hair')}_Style"})
mesh = hair["meshes"][0]
for primitive in mesh["primitives"]:
    primitive["attributes"] = {k: v + base["accessors"] for k, v in primitive["attributes"].items()}
    primitive["indices"] += base["accessors"]
    if "material" in primitive:
        primitive["material"] += base["materials"]
# usdcat names the mesh prim after the glTF mesh, so this is the name the app and its tests see.
mesh["name"] = f"Hair_{hair_name}"
char["meshes"].append(mesh)

node = len(char["nodes"])
char["nodes"].append({"mesh": base["meshes"], "name": f"Hair_{hair_name}", "skin": 0})
# Beside the character's other skinned meshes, under the same parent.
skinned = [i for i, n in enumerate(char["nodes"][:node]) if "mesh" in n and "skin" in n]
parents = [i for i, n in enumerate(char["nodes"]) if skinned[0] in n.get("children", [])]
if parents:
    char["nodes"][parents[0]]["children"].append(node)
else:
    char["scenes"][char.get("scene", 0)]["nodes"].append(node)

if os.path.dirname(os.path.realpath(char_path)) != out_dir:
    sys.exit("write OUT.gltf beside CHARACTER.gltf, so the character's buffer and textures resolve")
json.dump(char, open(out_path, "w"))
print(f"{out_path}: added {hair_name} ({len(mesh['primitives'])} primitive)")
