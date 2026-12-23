# Reel 85 — "ROBLOX HORROR GAMES YOU CAN'T PLAY ALONE #11" (23 Dec): someone plays our piano at night. #2's exact format, look, music and
# slot lengths, cut fast; the v179 house and its piano scare.
#   hook (105)  our piano, its candles lit, nobody there... the keys go down by themselves; the light stutters: he's sitting at it
#   card (120)  the house in the snow, one candle moving behind the living-room window
#   72  "night 28: someone was playing our piano."   my dark ceiling and the light under my door | the top of the stairs, a glow from below
#   33  "none of us can play."                       morning, the lamps on: the piano, the stool pushed back
#   90  "so we locked it. he played it anyway."      the key board shut, a chain and a lock | at night | it's open, the lock on the floor
#   60  "tonight he set out four chairs."            the dining table, no chairs | four chairs in a row, facing the piano
#   60  "one had my name on it."                     along the backs: DAD, MOM, LILY | JAMIE
#   60  "the others were already taken."             three people sitting quite still, him playing | past their heads
#   75  "then he stopped playing."                   his back; the hands stop; the head comes right round... dark... his face, 22.15 s
#   30  "RUN."                                       out of the living room, him after you through the chairs
# python3 scene.py [preview]. Worlds: stage.py (st_a: the house; st_b: the chairs in their row; ST_B lists its shots).
import json, math, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "tools"))
from xmas import *
R = Reel()
C = f"{S}/avcache"
SEAT = [-15.6, G, -2.25]
CANDLE = {"p": [-13.9, 8.7, -0.5], "col": FLAME, "b": 7, "r": 25, "sh": 1}
HIDE = JUNK + GLOWS + ["Stool"]
KITCH = {"p": [-24, 9, 12], "col": COLD, "b": 3.0, "r": 30}
WINDOW = {"p": [-32, 9, -27], "col": PALE, "b": 4.0, "r": 36, "decay": 0.9}
def room(*more, **o):
    return dict({"center": [-20, 5, -8], "radius": 50, "lampRadius": 0, "maxLamps": 0, "mirror": {"y": 1, "k": 0.25}, "hide": HIDE, "lights": [dict(CANDLE), KITCH, WINDOW] + list(more)}, **o)

CHAIN, LOCKED, OPENED, CARDS, PANES = [], [], [], [], []
# the lid shut over the keys, a chain round it, a brass padlock
STEEL = {"col": [168, 168, 176], "rough": 0.28, "metal": 0.75}; BRASS = {"col": [196, 150, 66], "rough": 0.3, "metal": 0.6}
n0 = len(extras)
ex({"pos": [-15.6, 4.43, -0.46], "s": [4.74, 0.1, 0.66], "rot": [-0.05, 0, 0], "col": [92, 34, 26], "rough": 0.32})
ex({"pos": [-15.6, 4.29, -0.79], "s": [4.74, 0.36, 0.08], "col": [84, 30, 23], "rough": 0.32})
N = 27
for j in range(N):
    k = j / (N - 1); flat = j % 2 == 0
    ex(dict(STEEL, shape="ring", tube=0.11, pos=[-13.2 - 4.8 * k, 4.3 - 0.52 * math.sin(k * math.pi), -0.93], s=[0.3, 0.21, 0.3], rot=[0 if flat else 1.4, 0, (0.34 * math.cos(k * math.pi)) if flat else 0]))
ex(dict(STEEL, shape="ring", tube=0.09, pos=[-15.6, 3.66, -0.99], s=[0.4, 0.5, 0.5]))
ex(dict(BRASS, pos=[-15.6, 3.32, -0.99], s=[0.56, 0.5, 0.2]))
ex({"shape": "cyl", "pos": [-15.6, 3.36, -1.1], "s": [0.12, 0.03, 0.12], "rot": [1.57, 0, 0], "col": [20, 16, 12]})
ex({"pos": [-15.6, 3.25, -1.1], "s": [0.05, 0.16, 0.03], "col": [20, 16, 12]})
LOCKED = group(n0)
# afterwards: the chain in a heap on the floor, the padlock open beside it
n0 = len(extras)
a = 0.6
for j in range(46):                                                                         # (one chain, coiled where it fell)
    r = 0.34 + 0.062 * a; a += 0.185 / r
    ex(dict(STEEL, shape="ring", tube=0.11, pos=[-17.9 + math.cos(a) * r * 1.15, G + 0.08 + 0.05 * abs(math.sin(j * 0.9)), -4.1 + math.sin(a) * r * 0.85], s=[0.3, 0.21, 0.3], rot=[1.5 if j % 2 else 0.25, -a - 1.571, 0]))
ex(dict(BRASS, pos=[-17.0, G + 0.12, -5.3], s=[0.56, 0.2, 0.5], rot=[0, 0.5, 0]))
ex(dict(STEEL, shape="ring", tube=0.09, pos=[-16.76, G + 0.13, -4.95], s=[0.4, 0.5, 0.5], rot=[1.57, 0.95, 0]))
OPENED = group(n0)
# the name cards on the backs of the chairs, in his hand
ROW = [-23.4, -20.6, -17.8, -15.0]; NAMES = ["DAD", "MOM", "JAMIE", "LILY"]; CZ = -10.36
n0 = len(extras)
for x, t in zip(ROW, NAMES):
    ex({"pos": [x, 4.95, CZ], "s": [1.42, 0.74, 0.03], "rot": [0, 0, 0.05 * math.sin(x)], "col": [226, 214, 188], "text": {"t": t, "col": "40,14,12", "font": "hand"}})
CARDS = group(n0)
n0 = len(extras)
for x in (-34, -14):
    for dx in (-1.35, 1.35):
        for dy in (-1.3, 1.3): ex({"pos": [x + dx, 6.6 + dy, -29.8], "s": [2.4, 2.35, 0.05], "col": [120, 70, 30], "emissive": [255, 128, 38], "ei": 0.55 if x == -14 else 0.22})
PANES = group(n0)
STAIRGLOW = {"p": [-5, 5, -9], "col": FLAME, "b": 9, "r": 26, "sh": 1}
SHOTS = {
    "piano": room(),
    "keys": room({"p": [-17.4, 6.4, -2.6], "col": FLAME, "b": 1.8, "r": 9}),
    "ext": {"center": [-10, 8, -44], "radius": 110, "lampRadius": 0, "maxLamps": 0, "hide": HIDE, "lights": MOONS + [{"p": [-14, 7, -33], "col": WARM, "b": 5, "r": 16}]},
    "bed": {"center": [-20, U + 4, 22], "radius": 34, "lampRadius": 0, "maxLamps": 0, "hide": HIDE, "door": dict(JDOOR), "lights": [{"p": [-3, U + 4, 21], "col": FLAME, "b": 9, "r": 24, "sh": 1}, {"p": [-30, U + 9, 27], "col": COLD, "b": 4, "r": 30}]},
    "stairs": {"center": [-4, 10, 2], "radius": 50, "lampRadius": 0, "maxLamps": 0, "hide": HIDE, "lights": [STAIRGLOW, {"p": [2, U + 9, 12], "col": COLD, "b": 3.2, "r": 28}]},
    "day": {"center": [-18, 5, -8], "radius": 50, "lampRadius": 50, "maxLamps": 10, "shadowLamps": 2, "hide": JUNK, "mirror": {"y": 1, "k": 0.25}, "lights": [{"p": [-14, 8, -26], "col": "#dfe8ff", "b": 5, "r": 40, "decay": 0.9}]},
    "lock": room({"p": [-17.2, 6.6, -4.6], "col": FLAME, "b": 4, "r": 14}),
    "table": {"center": [-15, 5, 17], "radius": 40, "lampRadius": 0, "maxLamps": 0, "hide": HIDE, "lights": [{"p": [-15, 8.2, 17.5], "col": FLAME, "b": 9, "r": 24, "sh": 1}, {"p": [-27, 7, 9], "col": "#8ea2da", "b": 13, "r": 34, "decay": 0.9}]},
    "row": room({"p": [-29, 6.5, -16.5], "col": "#8ea2da", "b": 9, "r": 30, "decay": 0.9}),
    "faces": room({"p": [-19, 8, -3.0], "col": FLAME, "b": 5, "r": 18}, {"p": [-30, 10, -16], "col": COLD, "b": 3, "r": 26}),
    "names": room({"p": [-19, 8.6, -15.5], "col": "#ffd9a0", "b": 4.4, "r": 16}),
    "face": room({"p": [-20, 9, -14], "col": COLD, "b": 2.6, "r": 26}),
    "hall": {"center": [-6, 5, -16], "radius": 60, "lampRadius": 0, "maxLamps": 0, "mirror": {"y": 1, "k": 0.35}, "hide": HIDE, "lights": [dict(CANDLE, p=[-13, 8, -12], b=9), {"p": [2, 9, -8], "col": COLD, "b": 4.5, "r": 34}]},
}
ST_B = ["table", "row", "names", "name", "taken", "heads", "stop", "turn", "run"]          # rendered in the world with the chairs in their row
D = dict(DARK, ambient=0.06, exposure=1.8, lantern=0, glow=0.0)
def cd(i): return {"0": flick(i, 1.0)}

# --- the family, sitting quite still (real Roblox avatars)
AVS = [{"pos": [0, -200, 0], "yaw": 0, "scale": sc, "rbx": {"cache": C, "skin": "#d6a07a", "shirt": sh, "pants": pa, "faces": ["144080495"], "hats": hats}}
       for sc, sh, pa, hats in ((1.24, "144076357", "382537568", ["63690008"]), (1.14, "398633582", "398633811", ["63690008"]), (0.92, "144076357", "398633811", ["63690008"]))]
def sitting(i, still=0.0):
    out = []
    for j, (x, sc, tilt) in enumerate(((ROW[0], 1.24, 0.0), (ROW[1], 1.14, 0.0), (ROW[3], 0.92, 0.0))):
        pose = {"lHip": 1.5, "rHip": 1.5, "lKnee": -1.5, "rKnee": -1.5, "waist": 0.0, "lShoulder": [0.42, 0, 0], "rShoulder": [0.42, 0, 0], "lElbow": 0.5, "rElbow": 0.5,
                "neckX": -0.32 if j == 0 else -0.2, "neckY": 0.0, "neckZ": (0.0, 0.3, -0.34)[j]}
        out.append({"i": j, "pos": [x, G + 2.35 + 0.72 * sc, -8.9], "yaw": math.pi, "pose": pose, "face": 0})
    return out

# hook: the piano, its candles, nobody there; the keys; the light stutters and he's at it
def s_hook(i, k):
    c = cam(lerp([-18.4, 6.5, -15.0], [-17.4, 6.1, -11.4], ease(k)), lerp([-15.9, 4.6, 0], [-15.7, 5.0, 0], k), 58, i)
    out = i in (57, 58, 62, 63, 64)
    here = i >= 62
    f = 0.06 if out else 1.0
    return dict(D, shot="piano", xli={"0": flick(i, 1.0) * f}, cam=c), (him(SEAT, math.pi, "Piano", t=1 + i / FPS) if here else None)
R.shot("hook", 105, s_hook)
def s_ext(i, k):
    return dict(NIGHT, shot="ext", cam=cam(lerp([-6, 7.0, -84], [-7, 7.0, -73], k), [-8, 12.6, -34], 56, i), lamps=0, exposure=2.0, xli={"2": flick(i, 0)}, show=PANES), None
R.shot("card", 120, s_ext)
# 1. "night 28: someone was playing our piano."
def s_bed(i, k):
    return dict(D, shot="bed", ambient=0.12, exposure=3.0, door=-0.34, xli={"0": flick(i, 2)}, cam=cam(lerp([-30.5, U + 3.9, 20.2], [-29.6, U + 4.0, 20.4], ease(k)), [-9, U + 4.2, 23.4], 56, i)), None
R.shot("bed", 36, s_bed)
def s_stairs(i, k):
    return dict(D, shot="stairs", ambient=0.07, exposure=1.9, xli={"0": flick(i, 3)}, cam=cam(lerp([-4.8, U + 5.6, 17.6], [-4.8, U + 5.3, 14.6], ease(k)), [-4.9, 7.6, -4], 62, i)), None
R.shot("stairs", 36, s_stairs)
# 2. "none of us can play."
def s_day(i, k):
    return dict(shot="day", ambient=0.2, bg=0xb9c4d2, lamps=1, xl=1, exposure=1.05, glow=0, lantern=0, cam=cam(lerp([-20.4, 5.8, -11.6], [-19.4, 5.6, -9.6], ease(k)), [-15.5, 4.0, 0], 56, i)), None
R.shot("day", 33, s_day)
# 3. "so we locked it. he played it anyway."
def s_lock(i, k):
    return dict(shot="day", ambient=0.2, bg=0xb9c4d2, lamps=1, xl=1, exposure=1.05, glow=0, lantern=0, show=LOCKED, cam=cam(lerp([-17.4, 5.9, -5.6], [-16.8, 5.5, -4.6], ease(k)), [-15.6, 3.45, -0.9], 46, i, 0.3)), None
R.shot("lock", 30, s_lock)
def s_locked(i, k):
    return dict(D, shot="lock", show=LOCKED, xli={"0": flick(i, 1), "3": flick(i, 4)}, cam=cam(lerp([-17.2, 6.6, -10.2], [-16.5, 6.2, -8.4], ease(k)), [-15.7, 4.2, 0], 54, i)), None
R.shot("locked", 30, s_locked)
def s_open(i, k):
    c = [lerp([-19.6, 3.5, -7.6], [-19.2, 3.3, -6.8], ease(k)), [-16.6, 2.5, -2.4]]
    return dict(D, shot="lock", show=OPENED, exposure=2.3, xli={"0": flick(i, 1), "3": flick(i, 4)}, cam=cam(c[0], c[1], 54, i, 0.3)), None
R.shot("open", 30, s_open)
# 4. "tonight he set out four chairs."
def s_table(i, k):
    return dict(D, shot="table", exposure=1.7, xli={"0": flick(i, 2)}, cam=cam(lerp([-24.4, 6.4, 8.6], [-23.4, 6.2, 9.8], ease(k)), [-15, 3.0, 17.6], 58, i)), None
R.shot("table", 30, s_table)
def s_row(i, k):
    return dict(D, shot="row", xli=cd(i), cam=cam(lerp([-28.6, 7.4, -15.6], [-27.4, 7.0, -14.8], ease(k)), [-18.2, 3.6, -4.6], 60, i)), None
R.shot("row", 30, s_row)
# 5. "one had my name on it."
def s_names(i, k):
    x = lerp([-24.4], [-19.4], ease(k))[0]
    return dict(D, shot="names", show=CARDS, xli=cd(i), cam=cam([x, 5.6, -14.6], [x + 1.4, 4.8, -10.3], 46, i, 0.3)), None
R.shot("names", 30, s_names)
def s_name(i, k):
    return dict(D, shot="names", show=CARDS, xli=cd(i), cam=cam(lerp([-17.9, 5.3, -13.4], [-17.8, 5.15, -12.5], ease(k)), [-17.8, 4.95, -10.3], 48, i, 0.3)), None
R.shot("name", 30, s_name)
# 6. "the others were already taken."
def s_taken(i, k):
    return dict(D, shot="row", show=CARDS, xli=cd(i), av=sitting(i), exposure=2.1, cam=cam(lerp([-19.0, 7.0, -19.6], [-18.8, 6.7, -18.0], ease(k)), [-18.6, 4.9, -6], 60, i)), him(SEAT, math.pi, "Piano", t=4 + i / FPS)
R.shot("taken", 30, s_taken)
def s_heads(i, k):                                              # from beside the piano, back at them: smiling, the chair in the middle empty
    return dict(D, shot="faces", exposure=1.9, xli=cd(i), av=sitting(i), cam=cam(lerp([-28.8, 6.0, -2.6], [-27.8, 5.9, -3.0], ease(k)), [-20.6, 5.0, -8.9], 56, i, 0.4)), None
R.shot("heads", 30, s_heads)
# 7. "then he stopped playing." his face on frame 39 of the second shot (slot frame 64, 22.15 s)
EYE0 = [-17.7, 5.9, -11.6]
def s_stop(i, k):
    t = 8 + min(i, 15) / FPS
    return dict(D, shot="face", xli=cd(i), av=sitting(i), cam=cam(lerp(EYE0, [-17.5, 5.9, -10.4], ease(k)), [-15.8, 6.0, -2], 46, i, 0.4)), him(SEAT, math.pi, "Piano", t=t)
R.shot("stop", 25, s_stop)
def s_turn(i, k):
    if i < 29:
        step = min(5, i // 5)                                     # round in five jerks, like the game's own
        yaw = -math.pi * 0.93 * step / 5
        dark = i in (24, 26, 27)
        return dict(D, shot="face", xli={"0": 0.15 if dark else flick(i, 1)}, glow=0.7, av=sitting(i), cam=cam(lerp([-17.5, 5.9, -10.4], [-17.0, 6.0, -8.4], ease(i / 29)), [-15.7, 6.7, -2], 42 - 5 * ease(i / 29), i, 0.4)), \
            him(SEAT, math.pi, "Piano", t=8.5, Look=[yaw, 0.0])
    if i < 39: return dict(D, shot="face", exposure=0.6, xl=0.4, xli={"0": 0}, av=sitting(i), cam=cam([-17.0, 6.0, -8.4], [-15.7, 6.7, -2], 38, i, 0.3)), None
    j = i - 39
    p = [-16.6, G, -5.6]; c = [-16.9 + 0.22 * math.sin(i * 2.3), 5.9 + 0.16 * math.sin(i * 1.9), -10.0]
    return dict(D, shot="face", exposure=1.3, lantern=12, glow=0.6, xl=0.5, cam={"pos": c, "look": [-16.65 + 0.2 * math.sin(i * 2.9), 9.75, -6.0], "fov": 58 - 22 * min(1, 0.35 + j / 9), "roll": 0.08 * math.sin(i * 2.1)},
                flash={"i": 1.7, "pos": [-18.0, 5.0, -10.6], "target": [-16.6, 8.4, -5.6], "angle": 0.6}), \
        him(p, facing(p, c), "Reach", t=1 + i / FPS, Scream=min(1, 0.35 + j * 0.22), Duck=0.55, Look=[0, -0.15])
R.shot("turn", 50, s_turn)
# RUN: down the front hall, him out of the living room after you
def s_run(i, k):
    c = [1.4 + 0.3 * math.sin(i * 1.7), 5.5 + 0.22 * math.sin(i * 2.3), -15.0 - 12.0 * k]
    a = min(1, k / 0.35)
    p = lerp([-11.0, G, -13.5], [-3.6, G, -11.5], a) if k < 0.35 else lerp([-3.6, G, -11.5], [1.0, G, -18.6], (k - 0.35) / 0.65)
    return dict(D, shot="hall", exposure=1.9, lantern=11, glow=1.2, cam={"pos": c, "look": [p[0] * 0.8, 5.8, p[2]], "fov": 66, "roll": 0.06 * math.sin(i * 0.9)}), him(p, facing(p, c), "Chase", phase=k * 4.0 * TAU, t=i / FPS)
R.shot("run", 30, s_run)
R.write(SHOTS, avatars=AVS)
json.dump(ST_B, open("st_b_shots.json", "w"))
