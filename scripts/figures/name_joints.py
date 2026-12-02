#!/usr/bin/env python3
"""Give a converted skeleton readable joint paths.

usdcat names glTF joints by node number ("n68/n64/n63"), and RealityKit identifies joints by those
paths, so the app could only find them by position. This rewrites each path from the skeleton's own
jointNames ("root/pelvis"), dropping any ancestor that is not itself a joint.

Usage: name_joints.py FILE.usda   (edits the file in place)
"""
import re
import sys

path = sys.argv[1]
text = open(path).read()
names_m = re.search(r'(uniform token\[\] jointNames = \[)(.*?)\]', text)
joints_m = re.search(r'(uniform token\[\] joints = \[)(.*?)\]', text)
if not names_m or not joints_m:
    sys.exit(f"{path}: no skeleton joints found")
names = re.findall(r'"([^"]+)"', names_m.group(2))
joints = re.findall(r'"([^"]+)"', joints_m.group(2))
if len(names) != len(joints) or len(set(names)) != len(names):
    sys.exit(f"{path}: {len(names)} names for {len(joints)} joints, or duplicate names")
by_node = {j.split("/")[-1]: n for j, n in zip(joints, names)}
renamed = ["/".join(by_node[s] for s in j.split("/") if s in by_node) for j in joints]
# Every joint keeps its own name last, and its parent stays a joint that came before it.
for j, r, n in zip(joints, renamed, names):
    assert r.split("/")[-1] == n, (j, r)
    parent = r.rsplit("/", 1)[0] if "/" in r else None
    assert parent is None or parent in renamed[:renamed.index(r)], (j, r)
new = joints_m.group(1) + ", ".join(f'"{r}"' for r in renamed) + "]"
text = text[:joints_m.start()] + new + text[joints_m.end():]
open(path, "w").write(text)
print(f"{path}: named {len(renamed)} joints")
