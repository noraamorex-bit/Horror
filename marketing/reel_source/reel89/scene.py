# Reel 89 — "ROBLOX HORROR GAMES YOU CAN'T PLAY ALONE #15" (28 Dec): the snowman (the game's own: every act it stands nearer the house). The
# viewer can check it from shot to shot: which way it faces, where it stands, how many there are. #2's exact format, look, music and slot
# lengths, cut fast. World: stage.py (a snowman at every place it gets to; each shot hides the others).
#   hook (105)  our house in the snow at night, one lit window upstairs; the snowman on the lawn, looking at it
#   card (120)  the lawn from the upstairs window, snow coming down
#   72  "night 33: we built a snowman."    dusk: the two of us either side of it, grinning | the same shot, night, nobody
#   33  "it faced the road."               from my window: its back
#   90  "night 34: it was facing us."      from my window: its face | closer | from behind it: our window, me in it
#   60  "night 35: it was closer."         from my window: half way over the lawn | big shoe prints in the snow, up to it
#   60  "so we knocked it down."           what's left of it | its hat
#   60  "tonight there were two."          from my window: two of them | the tall one
#   75  "only one was snow."               side by side: a snowman, and him, white with snow, his head coming round | the window: one... behind you, 22.15 s
#   30  "RUN."                             over the lawn, him after you
# python3 scene.py [preview]. events.json: frames for audio.py.
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../tools"))
from xmas import *
R = Reel(); shot = R.shot
C, Y0 = f"{S}/avcache", 0.5                                                    # the snow on the lawn
MEN = {"road": (-22.0, -58.0), "house": (-20.0, -57.4), "near": (-18.4, -46.5), "two": (-23.0, -50.0)}
HISPOT = [-16.6, Y0, -50.6]
KEYS = list(MEN)
def men(*on):
    """hide every snowman but these (told apart by where they stand)"""
    return [{"near": list(MEN[k]), "r": 0.9} for k in KEYS if k not in on]
BASE = JUNK + BIG + ["WireSeg", "Transformer", "Crossarm", "Insulator", "Pole"]
# our window from outside, lit; and me in it
n0 = len(extras)
for dx in (-1.5, 1.5):
    for dy in (-1.35, 1.35): ex({"pos": [-16 + dx, 21.2 + dy, -29.86], "s": [2.62, 2.5, 0.05], "col": [120, 70, 30], "emissive": [255, 150, 70], "ei": 0.7})
LITW = group(n0)
# what's left of it: lumps, a coal or two, the carrot, the hat
n0 = len(extras)
import random
_r = random.Random(5); NX, NZ = MEN["near"]
SN, SNO = [232, 238, 246], {"rough": 0.95}
ex({"shape": "ball", "pos": [NX, Y0 + 0.25, NZ], "s": [4.6, 1.5, 4.0], "col": SN, **SNO})
for _ in range(26):
    a, q, r = _r.random() * TAU, 0.8 + 2.4 * _r.random(), 0.35 + 0.8 * _r.random()
    ex({"shape": "ball", "pos": [NX + math.cos(a) * q, Y0 + 0.62 * max(0, 1 - q / 2.6) + r * 0.3, NZ + math.sin(a) * q], "s": [r, r * 0.8, r * 0.95], "col": SN, **SNO})
ex({"shape": "ball", "pos": [NX - 1.0, Y0 + 0.75, NZ - 2.2], "s": [1.45, 1.3, 1.4], "col": SN, **SNO})              # its head, on its side, still smiling
for dx, dy in ((-0.28, 0.24), (0.16, 0.34), (-0.36, -0.12), (-0.18, -0.24), (0.05, -0.26), (0.24, -0.14)): ex({"shape": "ball", "pos": [NX - 1.0 + dx, Y0 + 0.75 + dy, NZ - 2.2 - math.sqrt(max(.02, .49 - dx * dx - dy * dy)) + .0], "s": [0.13, 0.13, 0.1], "col": [14, 14, 16]})
ex({"shape": "cyl", "pos": [NX - 1.05, Y0 + 0.78, NZ - 3.1], "s": [0.17, 0.75, 0.17], "rot": [1.45, 0, 0.1], "col": [220, 116, 40]})
HX, HZ = NX + 2.0, NZ - 2.7
ex({"shape": "cyl", "pos": [HX, Y0 + 0.40, HZ], "s": [1.7, 0.09, 1.7], "rot": [0.35, 0, 0.30], "col": [22, 22, 26]})
ex({"shape": "cyl", "pos": [HX - 0.14, Y0 + 0.86, HZ + 0.16], "s": [1.1, 0.95, 1.1], "rot": [0.35, 0, 0.30], "col": [22, 22, 26]})
ex({"shape": "cyl", "pos": [HX - 0.07, Y0 + 0.60, HZ + 0.08], "s": [1.13, 0.22, 1.13], "rot": [0.35, 0, 0.30], "col": [120, 22, 28]})
HEAP = group(n0)
# shoe prints up to where it stands now: long, narrow, a heel apart; from the road
n0 = len(extras)
for j in range(9):
    k = j / 8; x, z = lerp([-22.0], [NX + 0.2], k)[0], -66.5 + 16.2 * k; side = 0.42 if j % 2 else -0.42
    for dz, w, l in ((0.32, 0.52, 0.95), (-0.5, 0.42, 0.42)): ex({"shape": "cyl", "pos": [x + side, Y0 + 0.052, z + dz], "s": [w, 0.03, l], "rot": [0, -0.2, 0], "col": [92, 108, 140], "rough": 1.0})
PRINTS = group(n0)
# the snow that's settled on him while he stood there
n0 = len(extras)
hx, _, hz = HISPOT
for dx, dy, dz, sx, sy, sz in ((-0.95, 7.62, 0, 0.95, 0.30, 0.9), (0.95, 7.62, 0, 0.95, 0.30, 0.9), (0, 7.72, 0.25, 1.2, 0.26, 0.6)): ex({"shape": "ball", "pos": [hx + dx, Y0 + dy, hz + dz], "s": [sx, sy, sz], "col": SN, **SNO})
SETTLED = group(n0)
FILL = [{"p": [-34, 40, -96], "col": PALE, "b": 9.0, "r": 120, "decay": 0.7}, {"p": [20, 30, -70], "col": PALE, "b": 4.0, "r": 90, "decay": 0.8}]
FRONT = {"p": [-12, 24, -33], "col": "#a9baea", "b": 9.0, "r": 60, "decay": 0.8, "sh": 1, "dyn": 1}
WGL = {"p": [-16, 21, -34.5], "col": WARM, "b": 6.0, "r": 22}
OUT = {"center": [-14, 8, -50], "radius": 110, "lampRadius": 0, "maxLamps": 0}
SHOTS = {
    "house": dict(OUT, lights=FILL + [FRONT, WGL], hide=BASE + men("house")),
    "yard": dict(OUT, lights=FILL + [WGL], hide=BASE + men("house")),
    "road": dict(OUT, lights=FILL + [FRONT, WGL], hide=BASE + men("road")),
    "dusk": dict(OUT, lights=[{"p": [-30, 34, -92], "col": "#ffd9b0", "b": 20.0, "r": 140, "decay": 0.6}, WGL], hide=BASE + men("road")),
    "near": dict(OUT, lights=FILL + [FRONT], hide=BASE + men("near")),
    "heap": dict(OUT, lights=FILL + [{"p": [-24, 9, -56], "col": "#dfe6ff", "b": 5.0, "r": 24, "sh": 1}], hide=BASE + men()),
    "two": dict(OUT, lights=FILL + [FRONT], hide=BASE + men("two")),
    "side": dict(OUT, lights=FILL + [{"p": [-15, 9, -40], "col": "#c9d6ff", "b": 4.5, "r": 26, "sh": 1, "dyn": 1}], hide=BASE + men("two")),
    "room": {"center": [-18, U + 5, -18], "radius": 36, "lampRadius": 0, "maxLamps": 0, "lights": [{"p": [-16, U + 7, -27.5], "col": MOON, "b": 3.6, "r": 26, "decay": 1.0}, {"p": [-32, U + 7, -26], "col": MOON, "b": 2.0, "r": 22}], "hide": JUNK + BIG + GLOWS + men("two")},
    "lawn": dict(OUT, lights=FILL + [{"p": [-20, 14, -44], "col": WARM, "b": 4.0, "r": 26}], hide=BASE + men("two")),
}
N = dict(NIGHT, lantern=0, glow=0, show=[], av=[])
AVS = [{"pos": [0, -200, 0], "yaw": 0, "scale": sc, "rbx": {"cache": C, "skin": "#d6a07a", "shirt": sh, "pants": pa, "faces": ["144080495", "7074932", "8329421"], "hats": [hat]}}
       for sc, sh, pa, hat in ((1.0, "398633582", "398633811", "1103003368"), (0.84, "382537700", "382537568", "376526888"))]
def kids(i, spots, face=0, wave=True):
    out = []
    for j, (x, z, yaw) in enumerate(spots):
        w = math.sin(i * 0.5 + j * 1.7)
        out.append({"i": j, "pos": [x, Y0 + 3.0 * (1.0, 0.84)[j], z], "yaw": yaw, "face": face,
                    "pose": {"lHip": 0, "rHip": 0, "lKnee": 0, "rKnee": 0, "waist": 0.02 * w, "lShoulder": [2.7 + 0.18 * w, 0, 0.12] if wave and j == 0 else [0.05, 0, 0], "rShoulder": [2.7 - 0.18 * w, 0, -0.12] if wave and j == 1 else [0.05, 0, 0],
                             "lElbow": 0.15, "rElbow": 0.15, "neckX": 0.0, "neckY": 0.0, "neckZ": 0.05 * w}})
    return out

# hook: our house, one window lit, the snowman looking up at it
def s_hook(i, k):
    return dict(N, shot="yard", cam=cam(lerp([-24.4, 3.4, -73.5], [-23.6, 3.4, -69.5], ease(k)), [-16.6, 11.2, -30], 58, i, 0.6), show=LITW), None
shot("hook", 105, s_hook)
WIN = lambda i, k=0.0, look=(-20.0, 1.5, -55.0), fov=46, h=0.4: cam([-14.6 - 0.2 * k, 20.9 - 0.2 * k, -30.9 - 0.7 * k], list(look), fov, i, h)    # from my window, looking down
def s_card(i, k):
    return dict(N, shot="house", snow={"n": 5200, "b": 0.9}, cam=WIN(i, ease(k), (-19.0, 3.0, -62.0), 62)), None
shot("card", 120, s_card)
# 1. "night 33: we built a snowman."
MATCH = lambda i, k: cam(lerp([-21.2, 4.4, -77.0], [-21.3, 4.4, -75.6], ease(k)), [-21.8, 4.9, -58], 52, i, 0.4)
def s_built(i, k):
    return dict(N, shot="dusk", ambient=0.75, bg=0x7f8fb4, fog=[60, 260], exposure=1.15, show=LITW, av=kids(i, ((-18.6, -58.6, 0.1), (-24.8, -58.8, -0.12))), cam=MATCH(i, k)), None
shot("built", 36, s_built)
def s_alone(i, k): return dict(N, shot="road", cam=MATCH(i, k)), None
shot("alone", 36, s_alone)
# 2. "it faced the road."
def s_back(i, k): return dict(N, shot="road", cam=WIN(i, k, (-21.0, 3.2, -57.6), 34)), None
shot("back", 33, s_back)
# 3. "night 34: it was facing us."
def s_turned(i, k): return dict(N, shot="house", cam=WIN(i, k, (-21.0, 3.2, -57.6), 34)), None
shot("turned", 30, s_turned)
def s_close(i, k): return dict(N, shot="house", cam=cam(lerp([-18.8, 5.6, -46.4], [-19.0, 5.4, -48.6], ease(k)), [-20.0, 4.5, -57.4], 34, i, 0.4)), None
shot("close", 30, s_close)
def s_over(i, k): return dict(N, shot="house", cam=cam(lerp([-22.4, 6.6, -64.6], [-22.0, 6.6, -63.8], ease(k)), [-16.6, 13.4, -30], 50, i, 0.4), show=LITW), None
shot("over", 30, s_over)
# 4. "night 35: it was closer."
def s_near(i, k): return dict(N, shot="near", cam=WIN(i, k, (-18.4, 3.0, -47.0), 40)), None
shot("near", 30, s_near)
def s_prints(i, k): return dict(N, shot="near", cam=cam(lerp([-23.8, 2.6, -68.5], [-22.8, 2.4, -65.0], ease(k)), [-18.8, 1.9, -46.5], 46, i, 0.4), show=PRINTS), None
shot("prints", 30, s_prints)
# 5. "so we knocked it down."
def s_heap(i, k): return dict(N, shot="heap", cam=cam(lerp([-19.4, 4.6, -56.0], [-19.2, 4.4, -55.0], ease(k)), [-18.2, 1.0, -46.8], 48, i, 0.4), show=HEAP), None
shot("heap", 30, s_heap)
def s_hat(i, k): return dict(N, shot="heap", cam=cam(lerp([-17.6, 2.4, -53.0], [-17.4, 2.2, -52.4], ease(k)), [-16.7, 1.1, -48.9], 50, i, 0.3), show=HEAP), None
shot("hat", 30, s_hat)
# 6. "tonight there were two."
def still(i, look=(0.0, 0.0), g="Stare", **o): return him(HISPOT, facing(HISPOT, [-16, 0, -28]), g, t=1.0, Look=list(look), **o)
def s_two(i, k): return dict(N, shot="two", cam=WIN(i, k, (-19.6, 3.6, -50.0), 46), show=SETTLED), still(i, (0, -0.1))
shot("two", 30, s_two)
def s_tall(i, k): return dict(N, shot="two", cam=WIN(i, k, lerp([-18.6, 4.6, -50.0], [-16.7, 6.9, -50.4], ease(k * 1.5)), 32 - 12 * ease(k)), show=SETTLED), still(i, (0, -0.1 + 0.95 * ease((i - 9) / 13)))
shot("tall", 30, s_tall)
# 7. "only one was snow."
def s_side(i, k):
    c = [-19.4, 6.0, -35.4]
    return dict(N, shot="side", glow=0.8 * ease((i - 8) / 5), cam=cam(c, [-19.25, 5.6, -50], 62 - 4 * ease(k), i, 0.4), show=SETTLED), still(i, (1.1 * (1 - ease((i - 7) / 6)), 0.1) if i < 14 else (0.0, 0.05))
shot("side", 25, s_side)
MD = [-17.0, U, -20.4]
def s_face(i, k):
    if i < 22: return dict(N, shot="two", cam=WIN(i, i / 22, (-19.6, 3.6, -50.0), 46)), None
    c0 = [-16.4, U + 5.9, -26.2]
    if i < 39: return dict(DARK, shot="room", ambient=0.13, exposure=2.0, lantern=0, glow=0, cam=cam(c0, lerp([-24.0, U + 5.4, -24.5], [-17.0, U + 5.6, -14], ease((i - 22) / 13)), 56, i, 0.8)), None
    j = i - 39; c = [-16.4 + 0.22 * math.sin(i * 2.3), U + 5.9 + 0.16 * math.sin(i * 1.9), -26.2 + 0.1 * math.sin(i * 1.7)]; p = [-16.9, U, -21.8]
    return dict(DARK, shot="room", exposure=1.35, lantern=12, glow=0.6, cam={"pos": c, "look": [-16.9 + 0.2 * math.sin(i * 2.9), U + 8.75, -22.0], "fov": 58 - 22 * min(1, 0.35 + j / 9), "roll": 0.08 * math.sin(i * 2.1)},
                flash={"i": 1.7, "pos": [-15.2, U + 4.4, -26.4], "target": [-16.9, U + 7.4, -21.8], "angle": 0.6}), \
        him(p, facing(p, c), "Reach", t=1 + i / FPS, Scream=min(1, 0.35 + j * 0.22), Duck=0.55, Look=[0, -0.15])
shot("face", 50, s_face)
def s_run(i, k):
    c = [-12.0 + 0.3 * math.sin(i * 1.7), 5.6 + 0.24 * math.sin(i * 2.3), -57.5 - 14.0 * k]
    p = [-13.0, Y0, -41.0 - 19.0 * k]
    return dict(N, shot="lawn", lantern=14, glow=1.1, exposure=1.8, show=LITW, cam={"pos": c, "look": [p[0] - 0.8, 6.4, p[2]], "fov": 60, "roll": 0.06 * math.sin(i * 0.9)}), him(p, facing(p, c), "Chase", phase=k * 4.0 * TAU, t=i / FPS)
shot("run", 30, s_run)
R.write(SHOTS, avatars=AVS)
