# Reel 86 — "ROBLOX HORROR GAMES YOU CAN'T PLAY ALONE #12" (24 Dec): he knocks. The Lodger is polite (the game: he knocks at your hiding
# spot, and v182, at a door you've slammed on him). #2's exact format, look, music and slot lengths, cut fast.
#   hook (105)  my door at night, a light under it: three knocks, the door jumping in its frame each time
#   card (120)  the upstairs hall: a tall man with a lantern, standing quite still in front of one of the doors
#   72  "night 29: someone knocked on my door."   from my bed | close on the knob
#   33  "nobody was there."                       it swings open on the empty hall
#   90  "night 30: he knocked on every door."     Lily's: he bows to it | mom's: he bows | he comes along to mine
#   60  "he waits for someone to answer."         at my door, from the hall, his head bent to it | two shoes in the light under it
#   60  "so we stopped answering."                Lily and me on my bed, looking at it | the light goes away
#   60  "tonight the knocking was closer."        my door, dark, not a movement | the other way: my wardrobe
#   75  "it was coming from my closet."           three knocks, its doors jumping | one creaks open: black... his face, 22.15 s
#   30  "RUN."                                    the upstairs hall, him after you
# python3 scene.py [preview]. knocks.json: the frames the knocks land on (audio.py).
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../tools"))
from xmas import *
R = Reel(); shot = R.shot
C = f"{S}/avcache"
HIDE = JUNK + BIG + GLOWS + ["HallCandle", "HallFlame"]
WARD = {"near": [-18.6, U + 4.5, 26.4], "r": 2.3, "names": ["WardrobeLeaf", "Handle", "HandlePlate", "DoorPanel", "PanelInset", "PanelMoulding"], "hinge": [-19.4, 0, 26.47], "axis": "y"}
UNDER = [ex({"pos": [-8.35, U + 0.07, 24.0], "s": [0.12, 0.12, 4.7], "col": [255, 170, 90], "emissive": [255, 150, 64], "ei": 1.5})]
SHOE = [ex({"pos": [-8.42, U + 0.07, z], "s": [0.14, 0.16, 0.62], "col": [4, 4, 5]}) for z in (23.35, 24.55)]
ROOML = [{"p": [-24, U + 8.5, 28.6], "col": MOON, "b": 3.4, "r": 24, "decay": 1.0}, {"p": [-38.5, U + 8, 12], "col": MOON, "b": 2.2, "r": 18}, {"p": [-14, U + 8, 14], "col": COLD, "b": 1.4, "r": 16}]
HALLL = [{"p": [2, U + 10, 27], "col": MOON, "b": 2.4, "r": 30, "decay": 1.1}, {"p": [2, U + 10, -27], "col": MOON, "b": 2.4, "r": 28, "decay": 1.1}, {"p": [3, U + 9, 2], "col": COLD, "b": 2.4, "r": 26}]
SHOTS = {
    "hall": {"center": [2, U + 5, 0], "radius": 50, "lampRadius": 0, "maxLamps": 0, "door": JDOOR, "lights": HALLL, "hide": HIDE},
    "room": {"center": [-18, U + 5, 20], "radius": 36, "lampRadius": 0, "maxLamps": 0, "door": JDOOR, "door2": WARD, "hide": HIDE,
             "lights": ROOML + [{"p": [-4.5, U + 5.0, 24], "col": FLAME, "b": 9.0, "r": 20, "sh": 1, "dyn": 1}, {"p": [-10.4, U + 0.7, 24], "col": FLAME, "b": 2.6, "r": 13}]},
}
KN = {}                                                                     # shot -> the frames he knocks on
def jump(name, i, at, amt=0.016):
    KN[name] = at
    return -sum(amt * math.exp(-(i - a) / 1.6) * math.cos((i - a) * 1.9) for a in at if i >= a)
def room(i, lit=True, shoes=False, door=0.0, door2=0.0, **o):
    f = flick(i) if lit else 0
    return dict(dict(DARK, shot="room", exposure=1.75, lantern=0, glow=0, door=door, door2=door2, xli={"3": 0, "4": f}, show=(UNDER if lit else []) + (SHOE if shoes else [])), **o)

# hook: my door. knock, knock, knock
def s_hook(i, k):
    return room(i, True, True, jump("hook", i, [22, 34, 46, 78, 88, 98]), cam=cam(lerp([-24.5, U + 4.4, 20.6], [-20.0, U + 4.1, 21.8], ease(k)), lerp([-8, U + 4.4, 24], [-8, U + 3.6, 24], k), 56, i)), None
shot("hook", 105, s_hook)
# card: the hall, him at a door
MINE = [-5.4, U, 24.0]
def s_card(i, k):
    c = cam(lerp([4.6, U + 5.8, -9.0], [4.2, U + 5.7, -4.0], ease(k)), [-3.6, U + 4.7, 22], 50, i)
    return dict(DARK, shot="hall", exposure=1.75, lantern=18, glow=0.4, cam=c), him(MINE, math.pi / 2, "Stare", t=1 + i / FPS, Look=[0.0, -0.1])
shot("card", 120, s_card)
# 1. "night 29: someone knocked on my door."
def s_bed(i, k):
    return room(i, True, False, jump("bed", i, [6, 15, 24]), cam=cam(lerp([-29.6, U + 5.6, 17.4], [-28.4, U + 5.5, 17.9], ease(k)), [-8, U + 3.4, 23.8], 44, i, 0.4)), None
shot("bed", 36, s_bed)
def s_knob(i, k):
    j = jump("knob", i, [5, 14, 23], 0.022)
    return room(i, True, False, j, exposure=2.5, cam=cam(lerp([-15.4, U + 2.9, 21.6], [-14.2, U + 2.9, 22.2], ease(k)), [-8, U + 3.0, 24.9], 48, i, 0.3 + 6 * abs(j))), None
shot("knob", 36, s_knob)
# 2. "nobody was there."
def s_open(i, k):
    return room(i, False, door=-1.5 * ease((i + 3) / 16), xli={"3": 0.55 * flick(i), "4": 0}, exposure=2.8, cam=cam(lerp([-16.6, U + 5.4, 22.6], [-14.4, U + 5.4, 23.2], ease(k)), [-6, U + 5.0, 24.2], 60, i)), None
shot("open", 33, s_open)
# 3. "night 30: he knocked on every door."
def bows(name, pos, yaw, c0, c1, look, fov=50):
    def fn(i, k):
        return dict(DARK, shot="hall", exposure=1.75, lantern=20, glow=0.4, cam=cam(lerp(c0, c1, ease(k)), look, fov, i)), him(pos, yaw, "Bow", t=1 + i / FPS, K=0.95 * ease((i - 2) / 13))
    shot(name, 30, fn)
bows("lily", [8.6, U, 20.0], -math.pi / 2, [0.0, U + 5.6, 5.5], [0.6, U + 5.5, 7.0], [7.6, U + 5.0, 20])
bows("mom", [-4.6, U, -10.0], math.pi / 2, [6.6, U + 5.7, 3.5], [6.0, U + 5.6, 2.0], [-3.4, U + 5.0, -10])
def s_next(i, k):
    c = cam([4.4, U + 5.6, 27.0], [-0.6, U + 5.0, 6], 54, i)
    p = [1.8 - 2.2 * k, U, 1.0 + 9.5 * k]
    return dict(DARK, shot="hall", exposure=1.75, lantern=18, glow=0.5, cam=c), him(p, facing(p, [-3.0, 0, 22.0]), "Walk", phase=k * 1.8 * TAU, t=i / FPS)
shot("next", 30, s_next)
# 4. "he waits for someone to answer."
def s_wait(i, k):
    c = cam(lerp([3.4, U + 5.0, 16.4], [2.6, U + 5.1, 17.4], ease(k)), [-5.6, U + 5.8, 24], 50, i, 0.4)
    return dict(DARK, shot="hall", exposure=1.8, lantern=20, glow=0.5, cam=c), him(MINE, math.pi / 2, "Stare", t=1 + i / FPS, Duck=0.25 + 0.3 * ease(k), Look=[0.35, -0.25])
shot("wait", 30, s_wait)
def s_shoes(i, k):
    return room(i, True, True, cam=cam(lerp([-18.5, U + 2.0, 22.6], [-16.4, U + 1.7, 23.0], ease(k)), [-8, U + 0.75, 24], 46, i, 0.3), ambient=0.12), None
shot("shoes", 30, s_shoes)
# 5. "so we stopped answering."
AVS = [{"pos": [0, -200, 0], "yaw": 0, "scale": sc, "rbx": {"cache": C, "skin": sk, "shirt": sh, "pants": pa, "faces": ["7074932", "8329421"], "hats": hats}}
       for sc, sk, sh, pa, hats in ((1.0, "#d6a07a", "398633582", "398633811", ["1103003368"]), (0.8, "#d6a07a", "144076357", "382537568", ["63690008"]))]
def kids(i):
    out = []
    for j, (z, sc, lean) in enumerate(((17.2, 1.0, -0.12), (14.7, 0.86, 0.14))):
        w = 0.03 * math.sin(i * 0.21 + j)
        out.append({"i": j, "pos": [-36.2, U + 3.75 + 0.95 * sc, z], "yaw": facing([-36.2, 0, z], [-8, 0, 23]), "face": j,
                    "pose": {"lHip": 1.5, "rHip": 1.5, "lKnee": -0.25, "rKnee": -0.25, "waist": 0.0, "lShoulder": [0.3 + w, 0, 0], "rShoulder": [0.3 - w, 0, 0], "lElbow": 0.5, "rElbow": 0.5, "neckX": 0.02 + w, "neckY": 0.0, "neckZ": lean}})
    return out
def s_kids(i, k):
    return room(i, True, av=kids(i), exposure=2.3, ambient=0.1, xli={"3": 0, "4": 1.4 * flick(i)}, cam=cam(lerp([-24.6, U + 6.6, 18.6], [-26.0, U + 6.5, 18.2], ease(k)), [-36.4, U + 5.0, 16.0], 44, i, 0.4),
                flash={"i": 5.0, "pos": [-12, U + 3.0, 23.6], "target": [-36.4, U + 5.0, 16], "angle": 0.4, "color": FLAME}), None
shot("kids", 30, s_kids)
def s_gone(i, k):
    on = 1 - ease((i - 9) / 13); z = 24.0 + 2.2 * (1 - on)
    fr = room(i, True, False, xli={"3": 0, "4": on * flick(i)}, cam=cam(lerp([-25.0, U + 4.2, 20.8], [-24.4, U + 4.2, 21.0], ease(k)), [-8, U + 3.6, 24], 48, i))
    fr["extrasOver"] = {str(UNDER[0]): {"pos": [-8.35, U + 0.07, z], "s": [0.12, 0.12, max(0.02, 4.7 * on)]}}
    if on < 0.03: fr["show"] = []
    return fr, None
shot("gone", 30, s_gone)
# 6. "tonight the knocking was closer."
def s_still(i, k):
    KN["still"] = [6, 14, 22]
    return room(i, False, exposure=3.6, cam=cam(lerp([-24.4, U + 5.0, 21.0], [-23.6, U + 5.0, 21.2], ease(k)), [-8, U + 4.0, 24], 50, i)), None
shot("still", 30, s_still)
def s_ward(i, k):
    j = jump("ward", i, [8, 16, 24], 0.02)
    return room(i, False, door2=j, exposure=3.0, cam=cam(lerp([-24.6, U + 5.4, 14.6], [-23.4, U + 5.3, 16.2], ease(k)), [-16.6, U + 4.7, 26.4], 50, i)), None
shot("ward", 30, s_ward)
# 7. "it was coming from my closet." his face on frame 39 of the second shot (slot frame 64, 22.15 s)
def s_close(i, k):
    j = jump("close", i, [3, 10, 17], 0.035)
    return room(i, False, door2=j, exposure=3.6, cam=cam(lerp([-19.6, U + 5.2, 19.0], [-18.8, U + 5.1, 20.2], ease(k)), [-17.0, U + 4.5, 26.4], 48, i, 0.3 + 5 * abs(j))), None
shot("close", 25, s_close)
IN = [-17.9, U - 2.1, 28.3]
def s_leaf(i, k):
    c0 = [-18.4, U + 5.0, 19.8]
    if i < 39:
        a = -1.75 * ease((i - 3) / 26)
        eyes = 0.0 if i < 24 else 0.5 * ease((i - 24) / 12)
        return room(i, False, door2=a, exposure=3.2, glow=eyes, cam=cam(lerp(c0, [-18.2, U + 5.1, 20.8], ease(i / 38)), [-17.8, U + 4.8, 27.0], 46 - 4 * ease(i / 38), i, 0.4)), \
            (him(IN, 0.0, "Stare", t=1 + i / FPS, Duck=1.5, Look=[0.0, 0.25]) if i >= 20 else None)
    j = i - 39
    p = [-18.0, U, 24.6]; c = [-18.6 + 0.22 * math.sin(i * 2.3), U + 5.0 + 0.16 * math.sin(i * 1.9), 20.2]
    return room(i, False, door2=-1.9, exposure=1.3, lantern=12, glow=0.6, cam={"pos": c, "look": [-18.0 + 0.2 * math.sin(i * 2.9), U + 8.85, 24.2], "fov": 58 - 22 * min(1, 0.35 + j / 9), "roll": 0.08 * math.sin(i * 2.1)},
                flash={"i": 1.7, "pos": [-19.8, U + 4.2, 19.8], "target": [-18.0, U + 7.4, 24.6], "angle": 0.6}), \
        him(p, facing(p, c), "Reach", t=1 + i / FPS, Scream=min(1, 0.35 + j * 0.22), Duck=0.55, Look=[0, -0.15])
shot("leaf", 50, s_leaf)
def s_run(i, k):
    c = [1.7 + 0.3 * math.sin(i * 1.7), U + 5.4 + 0.22 * math.sin(i * 2.3), 9.0 - 17.0 * k]
    p = [1.7, U, 23.5 - 20.0 * k]
    return dict(DARK, shot="hall", exposure=1.9, lantern=12, glow=1.2, cam={"pos": c, "look": [1.7, U + 5.4, p[2]], "fov": 60, "roll": 0.06 * math.sin(i * 0.9)}), him(p, facing(p, c), "Chase", phase=k * 4.0 * TAU, t=i / FPS)
shot("run", 30, s_run)
R.write(SHOTS, avatars=AVS)
json.dump(KN, open("knocks.json", "w"))
