# Reel 82 — "ROBLOX HORROR GAMES YOU CAN'T PLAY ALONE #8" (22 Dec), #8 of the new run (74-80 = #1-#7): five candles. The power goes
# out, we light five candles down the hall... and at 3 am there are six. The viewer can count them. The sixth is his lantern.
# #2's exact format, look, music and slot lengths, cut fast; the v174 house (the marble hall) and the Lodger.
#   hook (105)  our front hall in the dark, five candles; at the end of it a sixth light comes on
#   card (120)  the house in the snow with no power, one candle in the window
#   72  "night 24: the power went out."      the lit hall dies, lamp by lamp | the christmas tree goes dark
#   33  "so we lit five candles."            the flames catch, one after another
#   90  "we put them down the hall."         low past the first | from the back of the hall | the whole row
#   60  "3 am. i counted six."               the row, and one more | closer: it hangs in the air
#   60  "the sixth one was moving."          it sways this way | low by the candle: shoes, a coat hem, a lantern
#   60  "then they went out. one by one."    five, four, three | the nearest one, his shoes behind it
#   75  "only his was left."                 him with the lantern; he bows... it goes out... and his face on 22.15 s
#   30  "RUN."                               down the hall for the front door, him after you
# python3 scene.py [preview]. Writes spec.json, frames_in.json (tools/creature/skin_frames.luau), shots.json.
import json, math, os, sys
PREVIEW = len(sys.argv) > 1 and sys.argv[1] == "preview"
FPS, G, U, L = 30, 1.0, 15.0, 0.5
TAU = math.tau
S = os.environ["REEL_SCRATCH"]
def lerp(a, b, k): return [a[i] + (b[i] - a[i]) * k for i in range(len(a))]
def ease(k): k = max(0.0, min(1.0, k)); return k * k * (3 - 2 * k)
def facing(frm, to): return math.atan2(-(to[0] - frm[0]), -(to[2] - frm[2]))
def hand(i, amt=1.0): return [0.05 * amt * math.sin(i * 0.11), 0.04 * amt * math.sin(i * 0.17 + 1), 0.03 * amt * math.sin(i * 0.07 + 2)]
def add(a, b): return [a[j] + b[j] for j in range(3)]
def him(pos, yaw, gait="Stare", phase=0.0, t=0.0, **o):
    return {"pos": {"x": pos[0], "y": pos[1], "z": pos[2]}, "yaw": yaw, "gait": gait, "phase": phase, "t": t, "seed": 4, "opts": o}
FLAME, WARM, PALE, COLD = "#ff9c48", "#ffb766", "#93a6d6", "#4a5f92"

# --- the candles: a brass dish, wax, a flame; five down the hall (0 = the nearest) and a cluster of five for the lighting shot
extras = []
def ex(e): extras.append(e); return len(extras) - 1
def candle(x, z, h, big=1.0, y=G):
    ids = [ex({"shape": "cyl", "pos": [x, y + 0.05, z], "s": [1.0, 0.08, 1.0], "col": [150, 112, 56], "rough": 0.35}),
           ex({"shape": "cyl", "pos": [x, y + 0.08 + h / 2, z], "s": [0.46, h, 0.46], "col": [236, 222, 196], "emissive": [255, 150, 70], "ei": 0.10, "rough": 0.6})]
    top = y + 0.08 + h
    wick = ex({"shape": "cyl", "pos": [x, top + 0.06, z], "s": [0.04, 0.14, 0.04], "col": [30, 24, 20]})
    ember = ex({"shape": "ball", "pos": [x, top + 0.14, z], "s": [0.07, 0.07, 0.07], "col": [255, 70, 20], "emissive": [255, 60, 15], "ei": 1.6})
    fl = [ex({"shape": "ball", "pos": [x, top + 0.34 * big, z], "s": [0.2 * big, 0.52 * big, 0.2 * big], "col": [255, 170, 80], "emissive": [255, 140, 44], "ei": 1.5}),
          ex({"shape": "ball", "pos": [x, top + 0.22 * big, z], "s": [0.19 * big, 0.26 * big, 0.19 * big], "col": [255, 240, 200], "emissive": [255, 226, 160], "ei": 1.6})]
    return {"body": ids + [wick], "ember": ember, "flame": fl, "p": [x, top + 0.5, z], "ph": x * 3 + z}
ROW = [candle(-0.95, -17.8, 1.5, 1.0), candle(4.95, -14.6, 1.2, 1.1), candle(-1.2, -10.2, 1.6, 1.2), candle(4.8, -4.6, 1.3, 1.35), candle(-0.6, 1.6, 1.5, 1.5)]
SIX = [3.1, 5.7, 12.5]                                  # the sixth: nobody to be seen, a flame hanging in the dark
SIXF = [ex({"shape": "ball", "pos": SIX, "s": [0.6, 1.4, 0.6], "col": [255, 170, 80], "emissive": [255, 140, 44], "ei": 1.5}), ex({"shape": "ball", "pos": [SIX[0], SIX[1] - 0.28, SIX[2]], "s": [0.56, 0.72, 0.56], "col": [255, 240, 200], "emissive": [255, 226, 160], "ei": 1.6})]
FIVE = [candle(1.0 + dx, -4.2 + dz, h, 1.0) for dx, dz, h in ((-1.6, 0.3, 1.2), (-0.8, -0.35, 1.9), (0.05, 0.25, 1.5), (0.85, -0.3, 2.2), (1.65, 0.2, 1.35))]
BULBS = []
for j in range(46):                                       # the tree's lights (reel 80)
    t, a = j / 46, j * 2.4; r = 2.1 * (1 - t) + 0.16
    col = ([255, 84, 66], [90, 230, 120], [255, 205, 96], [110, 160, 255])[j % 4]
    BULBS.append(ex({"shape": "ball", "pos": [-11.35 + math.cos(a) * r, G + 1.7 + 6.3 * t, -11.7 + math.sin(a) * r], "s": [0.15] * 3, "col": col, "emissive": col, "ei": 0.8}))
def pane(x, y, h, ei, w=6.0):
    return [ex({"pos": [x + dx, y + dy, -29.82], "s": [w / 2 - 0.35, h / 2 - 0.3, 0.05], "col": [120, 70, 30], "emissive": [255, 128, 38], "ei": ei}) for dx in (-w / 4 - 0.02, w / 4 + 0.02) for dy in (-h / 4, h / 4)]
WIN = pane(2, 21.2, 5.5, 0.6)
ALL = set(range(len(extras)))
def show(row=None, five=None, more=()):
    """the extras to hide: row / five = which of them burn (None: not there at all)"""
    keep = set(more)
    for group, lit in ((ROW, row), (FIVE, five)):
        if lit is None: continue
        for j, c in enumerate(group): keep |= set(c["body"]) | (set(c["flame"]) if j in lit else ({c["ember"]} if group is ROW else set()))
    return sorted(ALL - keep)
def flick(i, ph): return 1 + 0.07 * math.sin(i * 0.9 + ph) + 0.06 * math.sin(i * 2.3 + ph * 2)
def burn(i, group, lit, off=0): return {str(off + j): (flick(i, c["ph"]) if j in lit else 0.0) for j, c in enumerate(group)}
def dance(i, group, lit):
    o = {}
    for j in lit:
        c = group[j]
        for q, e in enumerate(c["flame"]):
            p = extras[e]["pos"]; o[str(e)] = {"pos": [p[0] + 0.02 * math.sin(i * 0.8 + c["ph"] + q), p[1] + 0.02 * math.sin(i * 1.3 + c["ph"]), p[2]], "rot": [0.08 * math.sin(i * 0.6 + c["ph"]), 0, 0.12 * math.sin(i * 0.8 + c["ph"])]}
    return o
A5 = {0, 1, 2, 3, 4}

RL = [{"p": c["p"], "col": FLAME, "b": 9 if j else 8, "r": 19, "sh": j < 3} for j, c in enumerate(ROW)] + [{"p": SIX, "col": FLAME, "b": 7, "r": 14}]
FILL = [{"p": [2, 10, 26], "col": COLD, "b": 3.5, "r": 30}, {"p": [2, 11, -27], "col": COLD, "b": 3.0, "r": 26}]
HALL = {"center": [1.5, 6, -4], "radius": 62, "lampRadius": 0, "maxLamps": 0, "mirror": {"y": 1, "k": 0.4}, "lights": RL + FILL}
MOONS = [{"p": [-14, 26, -66], "col": PALE, "b": 7.0, "r": 90, "decay": 0.8}, {"p": [44, 24, -62], "col": PALE, "b": 5.0, "r": 80, "decay": 0.8}]
TREE = [{"p": [-13.8, G + 5.2, -12.4], "col": "#ffbe7a", "b": 5.0, "r": 20, "decay": 1.1}, {"p": [-13.2, G + 2.0, -10.6], "col": "#ff7a5a", "b": 1.6, "r": 9}, {"p": [-34, G + 8, -27], "col": PALE, "b": 4.0, "r": 34, "decay": 0.9}]
SHOTS = {
    "ext": {"center": [2, 8, -44], "radius": 110, "lampRadius": 0, "maxLamps": 0, "lights": MOONS + [{"p": [2, 21, -33], "col": WARM, "b": 5, "r": 14}]},
    "lit": {"center": [1.5, 6, -10], "radius": 60, "lampRadius": 70, "maxLamps": 16, "shadowLamps": 2, "mirror": {"y": 1, "k": 0.4}, "lights": FILL},
    "tree": {"center": [-20, G + 5, -14], "radius": 34, "lampRadius": 0, "maxLamps": 0, "lights": TREE},
    "five": {"center": [1.5, 6, -4], "radius": 40, "lampRadius": 0, "maxLamps": 0, "mirror": {"y": 1, "k": 0.5}, "lights": [{"p": c["p"], "col": FLAME, "b": 3.4, "r": 15, "sh": j == 2} for j, c in enumerate(FIVE)]},
    "hall": HALL,
    "face": {"center": [1.5, 6, -4], "radius": 60, "lampRadius": 0, "maxLamps": 0, "mirror": {"y": 1, "k": 0.4}, "lights": FILL + [{"p": [3.4, 5.0, -13.5], "col": FLAME, "b": 7, "r": 20}]},
}
for s in SHOTS.values(): s["hide"] = ["Cord", "CordHandle", "CandyWrap", "CandyBody", "MailFlag", "MailTop", "MailBody", "MailArm", "MailPost"]
for n in ("lit", "tree"): SHOTS[n + "Off"] = dict(SHOTS[n], hide=list(SHOTS[n]["hide"]))
# (no power: nothing of the house's own may glow, or the candles can't be counted)
for n, s in SHOTS.items():
    if n not in ("lit", "tree"): s["hide"] += ["Candle", "Bulb", "SconceBulb", "LampBulb", "PendantBulb", "Flame", "TreeBulb", "TreeStar", "FairyBulb", "EaveBulb", "PorchBulb", "CableBoxLED", "ConsoleLED", "StringBulb", "PorchLamp"]
NIGHT = {"ambient": 0.10, "bg": 0x0c1322, "fog": [50, 190], "exposure": 1.7, "snow": {"n": 4200, "b": 0.8}}
DARK = {"ambient": 0.07, "bg": 0x04060a, "lamps": 0, "glow": 0.3, "lantern": 26, "exposure": 1.6}

frames, crs, shots, f = [], [], [], 0
def shot(name, n, fn):
    global f
    shots.append({"name": name, "start": f, "n": n})
    dense = dict((d.split(":")[0], d.split(":")[1:]) for d in os.environ.get("DENSE", "").split(",") if d)
    if name in dense: a = dense[name]; idx = list(range(int(a[1]) if len(a) > 1 else 0, n, int(a[0]) if a else 8))
    elif dense: idx = []
    else: idx = [0, n // 2, n - 1]
    for i in (idx if PREVIEW else range(n)):
        fr, cr = fn(i, i / max(1, n - 1))
        fr["f"] = f + i; fr["creature"] = cr is not None; fr.setdefault("hideIdx", show())
        frames.append(fr)
        if cr: cr["f"] = f + i; crs.append(cr)
    f += n
def cam(p, look, fov, i=0, h=0.5, roll=0.0): return {"pos": add(p, hand(i, h)), "look": look, "fov": fov, "roll": roll}
def row(i, lit, six=False, **o):
    d = dict(DARK, shot="hall", hideIdx=show(row=lit, more=SIXF if six else ()), xli=dict(burn(i, ROW, lit), **{"5": flick(i, 3) if six else 0}), extrasOver=dance(i, ROW, lit)); d.update(o); return d

# hook: five candles in the dark hall; then, at the far end, one more
def s_hook(i, k):
    c = cam(lerp([1.8, 6.4, -28.6], [1.8, 6.2, -26.0], ease(k)), [1.8, 3.9, -3], 60, i)
    p = [2.0, G, lerp([16.0], [11.0], ease((i - 48) / 57))[0]]
    on = ease((i - 50) / 10) * (0.6 if i in (53, 54, 57) else 1)
    return row(i, A5, cam=c, lantern=30 * on, glow=0.0), (him(p, facing(p, c["pos"]), "Walk", phase=k * 2.0 * TAU, t=i / FPS) if i >= 48 else None)
shot("hook", 105, s_hook)
# card: the house in the snow with no power, one candle upstairs
def s_ext(i, k):
    return dict(NIGHT, shot="ext", cam=cam(lerp([0.5, 7.0, -84], [0.8, 7.0, -74], k), [2, 14.0, -34], 58, i), lamps=0, exposure=2.1, xli={"2": flick(i, 0)}, hideIdx=show(more=WIN)), None
shot("card", 120, s_ext)

# 1a. "night 24: the power went out." the lit hall, and it dies
def s_lit(i, k):
    lamps = 1 if i < 13 or i in (15, 16, 19) else 0
    return dict(DARK, shot="lit" if lamps else "litOff", ambient=0.12 if lamps else 0.12, lamps=lamps, xl=0.3 if lamps else 3.4, exposure=1.0 if lamps else 1.8, cam=cam(lerp([1.6, 5.4, -27.5], [1.6, 5.5, -25.0], k), [1.6, 6.2, 6], 70, i)), None
shot("lit", 36, s_lit)
# 1b. the christmas tree goes dark
def s_tree(i, k):
    on = i < 9 or i in (12, 13)
    return dict(DARK, shot="tree" if on else "treeOff", ambient=0.02 if on else 0.14, xli={"0": 1.0 if on else 0, "1": 1.0 if on else 0, "2": 0.6 if on else 3.4}, exposure=2.0 if on else 2.4, hideIdx=show(more=BULBS if on else ()),
                cam=cam(lerp([-23.6, G + 5.8, -15.2], [-22.6, G + 5.7, -14.8], k), [-11.5, G + 4.9, -11.8], 58, i)), None
shot("tree", 36, s_tree)
# 2. "so we lit five candles." the flames catch one after another
def s_five(i, k):
    lit = {j for j, t in zip((2, 0, 3, 1, 4), (0, 5, 10, 15, 20)) if i >= t}
    return dict(DARK, shot="five", exposure=1.25, cam=cam(lerp([1.4, 4.4, -12.6], [1.1, 4.1, -11.6], ease(k)), [1.03, 2.2, -4.2], 49, i, 0.3), hideIdx=show(five=lit), xli=burn(i, FIVE, lit), extrasOver=dance(i, FIVE, lit)), None
shot("five", 33, s_five)
# 3. "we put them down the hall." low past the first | from the back of the hall | the whole row
def s_low(i, k):
    return row(i, A5, cam=cam(lerp([-3.0, 2.2, -23.4], [-2.5, 2.3, -22.2], ease(k)), [1.2, 2.5, -8], 58, i)), None
shot("low", 30, s_low)
def s_back(i, k):
    return row(i, A5, cam=cam(lerp([2.2, 6.4, 13.0], [2.1, 6.0, 11.4], ease(k)), [1.9, 3.4, -14], 60, i)), None
shot("back", 30, s_back)
def s_row(i, k):
    return row(i, A5, cam=cam(lerp([1.8, 6.7, -27.9], [1.8, 6.7, -27.5], ease(k)), [1.8, 3.2, -8], 62, i)), None
shot("row", 30, s_row)
# 4. "3 am. i counted six." the row and one more, higher up | closer: it hangs in the air
def s_six(i, k):
    return row(i, A5, True, cam=cam(lerp([1.8, 6.7, -27.9], [1.8, 6.7, -27.5], ease(k)), [1.8, 3.5, -8], 62, i)), None
shot("six", 30, s_six)
def s_hang(i, k):
    return row(i, A5, True, cam=cam(lerp([1.5, 5.2, -13.4], [1.6, 5.2, -9.4], ease(k)), [2.1, 4.9, 12.5], 42, i)), None
shot("hang", 30, s_hang)
# 5. "the sixth one was moving." it comes this way | low by the candle: shoes, a coat hem, a lantern
def s_sway(i, k):
    c = cam([1.7, 5.4, -20.0], [1.7, 5.0, 6], 46, i)
    p = [1.9 + 0.5 * math.sin(k * 3), G, 11.0 - 7.5 * k]
    return row(i, A5, cam=c, lantern=10, glow=0.2), him(p, facing(p, c["pos"]), "Walk", phase=k * 1.3 * TAU, t=i / FPS)
shot("sway", 30, s_sway)
def s_shoes(i, k):
    c = cam([2.7, 1.9, -6.4], lerp([0.3, 2.5, 1.8], [0.6, 2.7, 0.0], k), 52, i, 0.3)
    p = [1.5, G, 4.5 - 5.0 * k]
    return row(i, A5, cam=c, lantern=24, glow=0.0), him(p, facing(p, [1.5, 0, -20]), "Walk", phase=(0.1 + k * 1.0) * TAU, t=i / FPS)
shot("shoes", 30, s_shoes)
# 6. "then they went out. one by one." five, four, three | the nearest one, his shoes behind it
def s_out(i, k):
    lit = {j for j, t in zip((4, 3, 2), (3, 12, 21)) if i < t} | {0, 1}
    c = cam([1.8, 6.2, -28.0], [1.8, 4.4, -6], 56, i)
    p = [2.0, G, 3.5 - 11.0 * k]
    return row(i, lit, cam=c, lantern=11, glow=0.3), him(p, facing(p, c["pos"]), "Walk", phase=k * 2.0 * TAU, t=i / FPS)
shot("out", 30, s_out)
def s_last(i, k):
    lit = {0} if (i < 15 or i in (17,)) else set()
    c = cam(lerp([0.8, 2.5, -23.0], [0.6, 2.5, -22.6], k), [-0.45, 2.9, -17.8], 46, i, 0.3)
    p = [0.4, G, -12.4 - 1.0 * min(1, k * 1.6)]
    return row(i, lit, cam=c, lantern=16, glow=0.0), him(p, facing(p, [0.2, 0, -30]), "Walk" if k < 0.62 else "Idle", phase=k * 0.9 * TAU, t=i / FPS)
shot("last", 30, s_last)
# 7. "only his was left." him with the lantern; he bows... it goes out... and his face on frame 39 of this shot (slot frame 64, 22.15 s)
BP = [1.6, G, -7.0]
def s_him(i, k):
    c0 = [1.7, 5.6, -25.6]
    return dict(DARK, shot="face", exposure=1.9, lantern=8, glow=1.2, xl=1, cam=cam(lerp(c0, [1.7, 5.6, -24.4], ease(k)), [1.6, 6.3, -7], 48, i)), him(BP, facing(BP, c0), "Bow", t=1 + i / FPS, K=0.0)
shot("him", 25, s_him)
def s_bow(i, k):
    c0 = [1.7, 5.6, -24.2]
    if i < 29:
        return dict(DARK, shot="face", exposure=1.9, lantern=8 * (0.25 if i in (24, 26, 27) else 1), glow=1.2, xli={"2": 0.25 if i in (24, 26, 27) else 1}, cam=cam(lerp(c0, [1.7, 5.6, -22.6], ease(i / 29)), [1.6, 6.1, -7], 46 - 6 * ease(i / 29), i)), \
            him(BP, facing(BP, c0), "Bow", t=1.8 + i / FPS, K=ease(i / 18))
    if i < 39: return dict(DARK, shot="face", exposure=0.5, lantern=0, glow=0, xl=0.5, xli={"2": 0}, cam=cam([1.7, 5.6, -22.6], [1.6, 6.1, -7], 44, i, 0.3)), None
    j = i - 39
    p = [1.55, G, -16.0]; c = [1.6 + 0.22 * math.sin(i * 2.3), 5.8 + 0.16 * math.sin(i * 1.9), -20.4]
    return dict(DARK, shot="face", exposure=1.3, lantern=12, glow=0.6, xl=0.5, cam={"pos": c, "look": [1.5 + 0.2 * math.sin(i * 2.9), 9.75, -16.4], "fov": 58 - 22 * min(1, 0.35 + j / 9), "roll": 0.08 * math.sin(i * 2.1)},
                flash={"i": 1.7, "pos": [0.2, 5.0, -21], "target": [1.5, 8.4, -16], "angle": 0.6}), \
        him(p, facing(p, c), "Reach", t=1 + i / FPS, Scream=min(1, 0.35 + j * 0.22), Duck=0.55, Look=[0, -0.15])
shot("bow", 50, s_bow)
# RUN: for the front door, looking back: him after you, the lantern swinging
def s_run(i, k):
    c = [1.7 + 0.3 * math.sin(i * 1.7), 5.5 + 0.22 * math.sin(i * 2.3), -9.0 - 17.0 * k]
    p = [1.7, G, 6.0 - 20.5 * k]
    return dict(DARK, shot="face", exposure=1.9, lantern=11, glow=1.2, xl=1.5, cam={"pos": c, "look": [1.7, 5.6, p[2]], "fov": 60, "roll": 0.06 * math.sin(i * 0.9)}), him(p, facing(p, c), "Chase", phase=k * 4.0 * TAU, t=i / FPS)
shot("run", 30, s_run)

W, H = (360, 640) if PREVIEW else (1080, 1920)
for fr in frames:
    if fr["shot"] == "face": fr["hideIdx"] = show(row=set())
json.dump(crs, open("frames_in.json", "w"))
json.dump({"W": W, "H": H, "shots": SHOTS, "frames": frames, "avatars": [], "extras": extras, "fx": {"on": 1}, "neon": 1.2,
           "props": {"cache": f"{S}/xc"}, "skinCache": f"{S}/mon"}, open("spec.json", "w"))
json.dump(shots, open("shots.json", "w"))
print("ok", f, "frames", round(f / FPS, 2), "s")
