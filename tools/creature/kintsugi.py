#!/usr/bin/env python3
"""kintsugi.py <head.json> <out.json> — (v174) the gold mends on the lodger's porcelain face: jagged crack lines drawn in the
face's front view (x to his right, y up, in the head mesh's own units: 195 x 297 x 245, facing -Z) and laid onto the sculpt by
casting each point back onto it. head.json = { pos, idx } of mesh 9095451951 (tools/assets/mesh.mjs decodeMesh).
Out: [ [x1,y1,z1, x2,y2,z2, thickness], ... ], read by make_lodger.luau."""
import json
import random
import sys

import numpy as np

m = json.load(open(sys.argv[1]))
p = np.array(m["pos"]).reshape(-1, 3)
t = np.array(m["idx"]).reshape(-1, 3)
A, B, C = p[t[:, 0]], p[t[:, 1]], p[t[:, 2]]
rng = random.Random(11)


def cast(x, y):
    d = (B[:, 1] - C[:, 1]) * (A[:, 0] - C[:, 0]) + (C[:, 0] - B[:, 0]) * (A[:, 1] - C[:, 1])
    d = np.where(abs(d) < 1e-9, 1e-9, d)
    u = ((B[:, 1] - C[:, 1]) * (x - C[:, 0]) + (C[:, 0] - B[:, 0]) * (y - C[:, 1])) / d
    v = ((C[:, 1] - A[:, 1]) * (x - C[:, 0]) + (A[:, 0] - C[:, 0]) * (y - C[:, 1])) / d
    w = 1 - u - v
    ok = (u >= 0) & (v >= 0) & (w >= 0)
    z = (u * A[:, 2] + v * B[:, 2] + w * C[:, 2])[ok]
    return float(z.min()) if len(z) else None


def crack(pts, thick, jag, step=9.0):
    """a jagged line through pts, thinning towards its end"""
    line = [pts[0]]
    for a, b in zip(pts, pts[1:]):
        n = max(1, int(np.hypot(b[0] - a[0], b[1] - a[1]) / step))
        for i in range(1, n + 1):
            k = i / n
            j = jag if i < n else 0
            line.append((a[0] + (b[0] - a[0]) * k + rng.uniform(-j, j), a[1] + (b[1] - a[1]) * k + rng.uniform(-j, j)))
    out = []
    for i, (a, b) in enumerate(zip(line, line[1:])):
        za, zb = cast(*a), cast(*b)
        if za is None or zb is None or abs(za - zb) > 14:
            continue
        w = thick * (1 - 0.55 * i / len(line))
        out.append([round(v, 2) for v in (a[0], a[1], za - 0.3, b[0], b[1], zb - 0.3, w)])
    return out


segs = []
# the blow: high on his left temple (model -x), down through the brow and the eye, over the cheek to the jaw
segs += crack([(-30, 128), (-38, 96), (-26, 66), (-34, 40), (-33, 27)], 4.4, 3.4)
segs += crack([(-34, 9), (-42, -14), (-33, -36), (-44, -58), (-38, -78)], 4.0, 3.2)
# its branches
segs += crack([(-38, 96), (-58, 84), (-70, 62)], 3.0, 2.6)
segs += crack([(-26, 66), (-6, 74), (14, 66), (26, 78)], 3.2, 2.8)
segs += crack([(14, 66), (20, 48)], 2.2, 1.8)
segs += crack([(-42, -14), (-60, -8), (-68, 6)], 2.6, 2.2)
segs += crack([(-33, -36), (-20, -44), (-16, -52)], 2.4, 1.6)
segs += crack([(-44, -58), (-58, -52)], 2.0, 1.5)
# an old one on the other side, from the hairline
segs += crack([(48, 112), (54, 88), (46, 70)], 2.6, 2.4)
json.dump(segs, open(sys.argv[2], "w"))
print("kintsugi:", len(segs), "segments")
