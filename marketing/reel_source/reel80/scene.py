# Reel 80 — "ROBLOX HORROR GAMES YOU CAN'T PLAY ALONE #7" (22 Dec), #7 of the new run (74-79 = #1-#6): Christmas. One line of bare
# footprints in the snow, up to our wall and none away; a fifth stocking for a family of four; the tree turns itself on... and
# he's behind it. #2's exact format, look, music and slot lengths, cut fast; the v172 winter house and his v156 body.
#   hook (105)  our house in the falling snow, the lights along the eaves
#   card (120)  the living room in the dark, a slow push to the unlit tree
#   72  "night 21: footprints in the snow."    from the upstairs window: one line of prints | low, along them, the torch
#   33  "barefoot."                            close: a long bare print, the toes
#   90  "they stop at our wall."               along the line to the house | the last print, at the wall | up the wall: him in the
#                                              dark window above, pulling back
#   60  "none of them lead away."              the whole lawn, one line | inside: the attic hatch, shut
#   60  "night 22: five stockings. we're four." along the mantel | the fifth: big, brown, nobody's
#   60  "christmas eve: the tree turned itself on."  the dark room, it flickers on | closer, the presents
#   75  "there's someone behind it."           a push to the tree | he rises up behind it, leans out... and comes at you on 22.15 s
#   30  "RUN."                                 out of the front door into the snow, him after you
# python3 scene.py [preview]. Writes spec.json, frames_in.json (tools/creature/skin_frames.luau), shots.json.
import json, math, os, sys
PREVIEW = len(sys.argv) > 1 and sys.argv[1] == "preview"
FPS = 30
G, U, L = 1.0, 15.0, 0.5          # floors; the lawn's top
EYE = 5.6
TAU = math.tau
S = os.environ["REEL_SCRATCH"]

def lerp(a, b, k): return [a[i] + (b[i] - a[i]) * k for i in range(len(a))]
def ease(k): k = max(0.0, min(1.0, k)); return k * k * (3 - 2 * k)
def facing(frm, to): return math.atan2(-(to[0] - frm[0]), -(to[2] - frm[2]))
def hand(i, amt=1.0):
    return [0.05 * amt * math.sin(i * 0.11), 0.04 * amt * math.sin(i * 0.17 + 1), 0.03 * amt * math.sin(i * 0.07 + 2)]
def add(a, b): return [a[j] + b[j] for j in range(3)]
def stop(i, fps=13): return math.floor(i * fps / 30) / fps
def him(pos, yaw, gait="Stare", phase=0.0, t=0.0, **opts):
    return {"pos": {"x": pos[0], "y": pos[1], "z": pos[2]}, "yaw": yaw, "gait": gait, "phase": phase, "t": t, "seed": 4, "opts": opts}

COLD, MOON, WARM, PALE = "#3d4f7a", "#6f86c4", "#ffb766", "#93a6d6"
FDOOR = {"near": [2.0, 5.7, -30.0], "r": 3.2, "names": ["Panel", "Inset", "Knob"], "hinge": [-0.43, 0, -30.0], "axis": "y"}
HATCH = {"near": [6.0, 28.0, 11.0], "r": 4.5, "names": ["HatchPanel"], "hinge": [6.0, 28.15, 8.05], "axis": "x"}
MOONS = [{"p": [-14, 26, -66], "col": PALE, "b": 7.0, "r": 90, "decay": 0.8}, {"p": [44, 24, -62], "col": PALE, "b": 6.0, "r": 80, "decay": 0.8}]
PORCH = [{"p": [2, 10, -39], "col": WARM, "b": 3.0, "r": 22, "decay": 1.1}]
INSIDE = [{"p": [2, G + 9, -20], "col": COLD, "b": 1.0, "r": 18}, {"p": [2, G + 6, -34], "col": MOON, "b": 2.2, "r": 18, "decay": 1.1}]
HALL = [{"p": [2, U + 11, 24], "col": MOON, "b": 2.0, "r": 30, "decay": 1.1}, {"p": [4, U + 8, 4], "col": COLD, "b": 1.2, "r": 16}]
ROOM = [{"p": [-34, G + 8, -27.0], "col": MOON, "b": 6.0, "r": 34, "decay": 0.9}, {"p": [-15, G + 9, -25], "col": MOON, "b": 5.0, "r": 26, "decay": 0.9}]
TREE = [{"p": [-13.8, G + 5.2, -12.4], "col": "#ffbe7a", "b": 4.0, "r": 17, "decay": 1.1}, {"p": [-13.2, G + 2.0, -10.6], "col": "#ff7a5a", "b": 1.6, "r": 9}]
FIRE = [{"p": [-34.4, G + 1.6, -12], "col": "#ff8a3c", "b": 3.4, "r": 15, "decay": 1.1}, {"p": [-33.0, G + 8.5, -11], "col": "#ffcf9a", "b": 1.6, "r": 12}]
LAWN = {"center": [16, 8, -46], "radius": 80, "lampRadius": 0, "maxLamps": 0}
SHOTS = {
    "house": {"center": [2, 8, -44], "radius": 95, "lampRadius": 26, "maxLamps": 6, "lights": MOONS + PORCH},
    "lawn": dict(LAWN, lights=MOONS),
    "guest": {"center": [26, U + 3, -40], "radius": 60, "lampRadius": 0, "maxLamps": 0, "lights": MOONS},
    "hallShut": {"center": [5, U + 6, 14], "radius": 30, "lampRadius": 0, "maxLamps": 0, "door": HATCH, "lights": HALL},
    "dark": {"center": [-24, G + 5, -14], "radius": 30, "lampRadius": 0, "maxLamps": 0, "lights": ROOM},
    "mantel": {"center": [-28, G + 5, -14], "radius": 30, "lampRadius": 0, "maxLamps": 0, "lights": FIRE},
    "tree": {"center": [-20, G + 5, -14], "radius": 34, "lampRadius": 0, "maxLamps": 0, "lights": TREE},
    "openDoor": {"center": [0, G + 6, -26], "radius": 60, "lampRadius": 0, "maxLamps": 0, "door": FDOOR, "lights": INSIDE + MOONS + PORCH},
}
for _s in SHOTS.values(): _s["hide"] = _s.get("hide", []) + ["CandyWrap", "CandyBody", "SnowPrint", "MailFlag", "MailTop", "MailBody", "MailArm", "MailPost"]   # (our own, rounder prints below)
NIGHT = {"ambient": 0.05, "bg": 0x0a0f1c, "fog": [40, 150], "exposure": 1.7, "snow": {"n": 4200, "b": 0.85}}
DARK = {"ambient": 0.02, "bg": 0x05070c}

# --- props (film2 extras): his footprints (the game's line, server WinterService: x 18 z -61 to x 26 z -34.4), the tree's lights
extras = []
def ex(group, e):
    group.append(len(extras)); extras.append(e)
PRINTS, BULBS = [], []
P0, P1 = [18.0, L, -61.0], [26.0, L, -35.0]
LEN = math.hypot(P1[0] - P0[0], P1[2] - P0[2])
FWD = [(P1[0] - P0[0]) / LEN, (P1[2] - P0[2]) / LEN]
RIGHT = [-FWD[1], FWD[0]]
PYAW = math.atan2(-FWD[0], -FWD[1])
STEPS = []
def footprint(c, side):
    # (across, along, width, length): heel, arch, ball, five toes; the big toe on the inside
    for a, d, w, l in ((0.0, -0.62, 0.40, 0.46), (0.05 * side, -0.16, 0.34, 0.8), (0.0, 0.34, 0.52, 0.52),
                       (-0.19 * side, 0.73, 0.17, 0.27), (-0.04 * side, 0.78, 0.12, 0.23), (0.07 * side, 0.74, 0.11, 0.2), (0.17 * side, 0.67, 0.1, 0.17), (0.25 * side, 0.58, 0.09, 0.14)):
        x = c[0] + RIGHT[0] * a + FWD[0] * d; z = c[2] + RIGHT[1] * a + FWD[1] * d
        ex(PRINTS, {"shape": "ball", "pos": [x, L + 0.004, z], "s": [w + 0.05, 0.035, l + 0.05], "rot": [0, PYAW, 0], "col": [138, 150, 176], "rough": 0.95})
        ex(PRINTS, {"shape": "ball", "pos": [x, L + 0.012, z], "s": [w, 0.036, l], "rot": [0, PYAW, 0], "col": [84, 96, 124], "rough": 1.0})
        ex(PRINTS, {"shape": "ball", "pos": [x, L + 0.02, z], "s": [w * 0.72, 0.037, l * 0.78], "rot": [0, PYAW, 0], "col": [58, 68, 94], "rough": 1.0})
d, n_ = 0.0, 0
while d <= LEN + 0.01:
    side = -1 if n_ % 2 == 0 else 1
    c = [P0[0] + FWD[0] * d + RIGHT[0] * 0.5 * side, L, P0[2] + FWD[1] * d + RIGHT[1] * 0.5 * side]
    STEPS.append(c); footprint(c, side)
    d += LEN / 10; n_ += 1
TREEC = [-11.35, -11.7]
COLS = [([255, 84, 66],), ([90, 230, 120],), ([255, 205, 96],), ([110, 160, 255],)]
for j in range(46):
    t = j / 46
    a = j * 2.4
    r = 2.1 * (1 - t) + 0.16
    col = COLS[j % 4][0]
    ex(BULBS, {"shape": "ball", "pos": [TREEC[0] + math.cos(a) * r, G + 1.7 + 6.3 * t, TREEC[1] + math.sin(a) * r], "s": [0.15, 0.15, 0.15], "col": col, "emissive": col, "ei": 0.8})
ALL = set(range(len(extras)))
def only(*groups):
    keep = set().union(*[set(g) for g in groups]) if groups else set()
    return sorted(ALL - keep)

frames, crs, shots = [], [], []
f = 0
def shot(name, n, fn):
    global f
    shots.append({"name": name, "start": f, "n": n})
    dense = dict((d_.split(":")[0], d_.split(":")[1:]) for d_ in os.environ.get("DENSE", "").split(",") if d_)
    if name in dense:
        a = dense[name]
        idx = list(range(int(a[1]) if len(a) > 1 else 0, n, int(a[0]) if a else 8))
    else:
        idx = [0, n // 2, n - 1]
    for i in (idx if PREVIEW else range(n)):
        k = i / max(1, n - 1)
        fr, cr = fn(i, k)
        fr["f"] = f + i
        fr["creature"] = cr is not None
        fr.setdefault("hideIdx", only(PRINTS))
        frames.append(fr)
        if cr: cr["f"] = f + i; crs.append(cr)
    f += n
def fl(cam, tgt, i=13.0, angle=0.36):
    return {"i": i, "pos": [cam[0] + 0.4, cam[1] - 0.6, cam[2]], "target": tgt, "angle": angle}

# hook: our house in the falling snow, the lights along the eaves
def s_hook(i, k):
    cam = add(lerp([6.0, L + 5.6, -78.0], [5.0, L + 5.8, -69.0], ease(k)), hand(i, 0.6))
    return (dict(NIGHT, shot="house", cam={"pos": cam, "look": [2.0, L + 12.5, -34.0], "fov": 62}, lamps=1, exposure=1.8), None)
shot("hook", 105, s_hook)
# card: the living room in the dark, a slow push to the unlit tree
def s_card(i, k):
    cam = add(lerp([-27.0, G + 6.2, -19.0], [-22.0, G + 5.8, -14.6], ease(k)), hand(i, 0.5))
    return (dict(DARK, shot="dark", cam={"pos": cam, "look": [-11.6, G + 4.6, -11.9], "fov": 58}, exposure=3.6, hideIdx=only()), None)
shot("card", 120, s_card)

# 1a. "night 21: footprints in the snow." from the upstairs window: one line across the lawn
def s_win(i, k):
    cam = add(lerp([25.4, U + 6.9, -29.4], [25.4, U + 7.0, -30.4], ease(k)), hand(i, 0.3))
    return (dict(NIGHT, shot="guest", cam={"pos": cam, "look": [22.6, L, -47.0], "fov": 62}, exposure=1.9), None)
shot("win", 36, s_win)
# 1b. low, along them, the torch
def s_low(i, k):
    a = lerp([STEPS[1][0], 0, STEPS[1][2]], [STEPS[3][0], 0, STEPS[3][2]], k)
    cam = add([a[0] - 0.6, L + 2.6, a[2] - 1.2], hand(i, 0.6))
    tg = [cam[0] + FWD[0] * 9, L, cam[2] + FWD[1] * 9]
    return (dict(NIGHT, shot="lawn", cam={"pos": cam, "look": [tg[0], L + 1.2, tg[2]], "fov": 60}, exposure=1.4, flash=fl(cam, tg, 9.0, 0.5)), None)
shot("low", 36, s_low)

# 2. "barefoot." close: a long bare print, the toes
def s_bare(i, k):
    c = STEPS[5]
    cam = add([c[0] - 0.6 + 0.3 * k, L + 3.5 - 0.7 * ease(k), c[2] - 2.0 + 0.4 * k], hand(i, 0.4))
    return (dict(NIGHT, shot="lawn", cam={"pos": cam, "look": [c[0], L, c[2] + 0.15], "fov": 44, "roll": -0.12}, exposure=1.3, snow={"n": 2200, "b": 0.6},
                 flash=fl(cam, [c[0] + 0.3, L, c[2] + 0.2], 3.2, 0.42)), None)
shot("bare", 33, s_bare)

# 3a. "they stop at our wall." along the line to the house
def s_along(i, k):
    a = lerp(STEPS[4], STEPS[7], k)
    cam = add([a[0] - 0.9, L + 5.2 + 0.12 * math.sin(i * 0.5), a[2] - 2.5], hand(i, 0.8))
    return (dict(NIGHT, shot="lawn", cam={"pos": cam, "look": [26.0, L + 1.6, -31.0], "fov": 62}, exposure=1.4, flash=fl(cam, [26.0, L + 0.6, -35.0], 13.0, 0.42)), None)
shot("along", 30, s_along)
# 3b. the last print, right at the wall
def s_last(i, k):
    c = STEPS[10]
    cam = add(lerp([c[0] - 2.2, L + 4.4, c[2] - 4.0], [c[0] - 1.7, L + 3.6, c[2] - 3.1], ease(k)), hand(i, 0.4))
    return (dict(NIGHT, shot="lawn", cam={"pos": cam, "look": [c[0] - 0.2, L + 0.7, c[2] + 1.2], "fov": 54}, exposure=1.3, snow={"n": 2200, "b": 0.6},
                 flash=fl(cam, [c[0], L + 0.4, c[2] + 0.6], 5.0, 0.45)), None)
shot("last", 30, s_last)
# 3c. up the wall: him in the dark window above it, pulling back
def s_up(i, k):
    cam = add([22.0, L + 4.6, -44.0], hand(i, 0.6))
    look = lerp([26.0, L + 4.0, -31.0], [26.2, U + 7.4, -30.0], ease((i + 1) / 11))
    b = ease((i - 17) / 10)
    p = [24.9, U, -27.6 + 3.6 * b]
    return (dict(NIGHT, shot="lawn", cam={"pos": cam, "look": look, "fov": 44}, exposure=1.9, snow={"n": 3200, "b": 0.7}, glow=5.0 * (1 - 0.85 * b),
                 flash=fl(cam, lerp([26, L + 1, -34], [26.2, U + 7.0, -30], ease((i + 1) / 11)), 6.0, 0.3)),
            him(p, facing(p, cam), "Stare", t=2.0 + stop(i), Duck=0.75, Look=[0.0, -0.45]))
shot("up", 30, s_up)

# 4a. "none of them lead away." the whole lawn: one line, going in
def s_lawn(i, k):
    cam = add(lerp([13.0, L + 13.0, -72.0], [14.0, L + 12.0, -69.0], ease(k)), hand(i, 0.6))
    return (dict(NIGHT, shot="house", cam={"pos": cam, "look": [21.5, L + 3.0, -43.0], "fov": 52}, lamps=0, exposure=2.0), None)
shot("lawn", 30, s_lawn)
# 4b. inside: the attic hatch, shut
def s_hatch(i, k):
    cam = add(lerp([5.4, U + 4.8, 21.5], [5.8, U + 5.0, 18.8], ease(k)), hand(i, 0.4))
    return (dict(DARK, shot="hallShut", cam={"pos": cam, "look": [6.0, 28.0, 11.4], "fov": 56}, exposure=2.6, door=0.0, flash=fl(cam, [6.0, 28.0, 11.0], 6.0, 0.36), hideIdx=only()), None)
shot("hatch", 30, s_hatch)

# 5a. "night 22: five stockings. we're four." along the mantel
def s_mantel(i, k):
    z = -9.4 - 2.0 * ease(k)
    cam = add([-28.4, G + 6.6, z], hand(i, 0.4))
    return (dict(DARK, shot="mantel", cam={"pos": cam, "look": [-36.9, G + 6.4, z - 0.7], "fov": 60}, exposure=1.9, xl=1 + 0.1 * math.sin(i * 1.1), hideIdx=only()), None)
shot("mantel", 30, s_mantel)
# 5b. the fifth: big, brown, nobody's
def s_fifth(i, k):
    cam = add(lerp([-30.4, G + 6.7, -12.6], [-31.6, G + 6.6, -13.1], ease(k)), hand(i, 0.3))
    return (dict(DARK, shot="mantel", cam={"pos": cam, "look": [-36.8, G + 6.3, -13.9], "fov": 50}, exposure=1.9, xl=1 + 0.1 * math.sin(i * 1.1),
                 flash=fl(cam, [-36.8, G + 6.2, -14.5], 5.0, 0.4), hideIdx=only()), None)
shot("fifth", 30, s_fifth)

# 6a. "christmas eve: the tree turned itself on." the dark room; it flickers on by itself
def on(i): return i in (11, 12, 15) or i >= 18
def s_treeon(i, k):
    cam = add(lerp([-23.0, G + 5.9, -15.0], [-22.6, G + 5.8, -14.8], k), hand(i, 0.5))
    lit = on(i)
    return (dict(DARK, shot="tree", cam={"pos": cam, "look": [-11.5, G + 4.9, -11.8], "fov": 58}, exposure=2.0 if lit else 3.2, xl=1.0 if lit else 0.05, ambient=0.02 if lit else 0.2,
                 hideIdx=only(BULBS) if lit else only()), None)
shot("treeon", 30, s_treeon)
# 6b. closer: the lights, the presents
def s_gifts(i, k):
    cam = add(lerp([-17.6, G + 3.4, -14.2], [-17.0, G + 3.5, -13.8], ease(k)), hand(i, 0.4))
    return (dict(DARK, shot="tree", cam={"pos": cam, "look": [-11.8, G + 2.9, -11.8], "fov": 54}, exposure=1.8, hideIdx=only(BULBS)), None)
shot("gifts", 30, s_gifts)

# 7a. "there's someone behind it." a push to the tree
BEHIND = [-9.6, G, -11.2]
def s_push(i, k):
    cam = add(lerp([-22.0, G + 5.8, -13.8], [-20.4, G + 5.8, -13.2], ease(k)), hand(i, 0.5))
    return (dict(DARK, shot="tree", cam={"pos": cam, "look": [-11.4, G + 5.6, -11.6], "fov": 46}, exposure=1.8, hideIdx=only(BULBS), glow=0.6),
            him(add(BEHIND, [0.5, -6.2 + 0.9 * ease(k), 0]), facing(BEHIND, cam), "Stare", t=1.0 + stop(i), Duck=0.1, Look=[0.0, 0.0]))
shot("push", 25, s_push)
# 7b. he rises up behind it, leans out... and comes at me on frame 39 of this shot (slot frame 64, 22.15 s)
def s_lean(i, k):
    cam = add([-19.2, G + 5.8, -12.9], hand(i, 0.4))
    e = ease((i - 14) / 16)
    up = ease((i - 1) / 17)
    p = add(BEHIND, [0.5 - 1.4 * e, -5.3 * (1 - up), 1.8 * e])
    duck = 0.1 + 0.9 * e
    if i < 39:
        fr = dict(DARK, shot="tree", cam={"pos": cam, "look": [-11.0, G + 5.7 + 2.0 * e, -11.4 + 1.1 * e], "fov": 46 - 8 * ease((i - 14) / 24)}, exposure=1.8, hideIdx=only(BULBS), glow=0.6 + 1.8 * e)
        return (fr, him(p, facing(p, cam), "Stare", t=2.0 + stop(i), Duck=duck, Look=[0.0, -0.1], Scream=0.15 * ease((i - 30) / 9)))
    w = ease((i - 39) / 4)
    p2 = lerp(p, [cam[0] + 5.0, G, cam[2] + 0.9], w)
    camw = add(add(cam, [0, 0.9 * w, 0]), [0.12 * math.sin(i * 2.1), 0.1 * math.sin(i * 1.7), 0.08 * math.sin(i * 2.6)])
    look = lerp([-11.0, G + 7.7, -10.3], [p2[0] - 1.6, G + 7.2, p2[2] - 0.3], w)
    fr = dict(DARK, shot="tree", cam={"pos": camw, "look": look, "fov": 38 + 17 * w, "roll": 0.05 * math.sin(i * 1.9) * w}, exposure=1.9, hideIdx=only(BULBS), glow=4.0,
              flash=fl(camw, look, 5.0, 0.5))
    return (fr, him(p2, facing(p2, cam), "Stare", t=2.0 + stop(i), Duck=1.0, Scream=1.0, Look=[0.0, -0.2]))
shot("lean", 50, s_lean)

# RUN: out of the front door into the snow, looking back: him through it after me
def s_run(i, k):
    cam = [2.0 + 0.25 * math.sin(i * 1.7), 1.0 + 4.6 + 0.2 * math.sin(i * 2.3), -40.0 - 8.0 * k]
    hp = lerp([2.0, G, -26.0], [2.0, 1.0, -36.5], k)
    return (dict(NIGHT, shot="openDoor", cam={"pos": cam, "look": [hp[0], hp[1] + 3.2, hp[2]], "fov": 62, "roll": 0.05 * math.sin(i * 0.9)}, door=1.45, exposure=1.8, glow=6,
                 flash=fl(cam, [hp[0] + 0.6 * math.sin(i * 1.3), G + 3.2, hp[2]], 14.0, 0.36)),
            him(hp, facing(hp, cam), "Chase", phase=k * 4.5 * TAU, t=i / FPS))
shot("run", 30, s_run)

W, H = (360, 640) if PREVIEW else (1080, 1920)
json.dump(crs, open("frames_in.json", "w"))
json.dump({"W": W, "H": H, "shots": SHOTS, "frames": frames, "avatars": [], "extras": extras,
           "neon": 0.55, "props": {"cache": f"{S}/xc"}, "skinCache": f"{S}/mc"}, open("spec.json", "w"))
json.dump(shots, open("shots.json", "w"))
print("ok", f, "frames", round(f / FPS, 2), "s;", "preview" if PREVIEW else "full")
