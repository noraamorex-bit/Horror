# Reel 81 (22 Dec) — a new format, the owner: "Try making a reel based on this flow" (a hotel horror trailer: slow, dreamy, near-still
# shots of beautiful empty rooms on a liminal track, one serif line each, one sudden rush, an end card). Our own house, our own words:
# the v174 house and the Lodger (the gentleman with the lantern). Cuts sit on the music's bars (77 frames = 2.567 s).
#   ext    87  the house in the snow, one window lit upstairs           A NEW ROBLOX HORROR GAME
#   hall   77  the front hall, candlelight on the marble                 YOU'RE HOME ALONE FOR THE NIGHT
#   bath   77  the long pale bathroom; a warm light grows in the door    YOUR ONLY TASK: SURVIVE THE NIGHT
#   dolls  39  under the open hatch: him, bending over the edge                   DON'T GO UP TO THE ATTIC
#   light  38  his lantern crossing the upstairs hall                    DON'T FOLLOW THE LIGHT
#   bow    77  he's at the end of the hall; he bows... and he runs       AND IF HE BOWS TO YOU... 
#   calm   39  a hard cut: his back, on the marble, the lantern          RUN
#   table  38  at the head of our table                                  HE THINKS YOU'RE FAMILY
#   face   77  the porcelain face in the lantern's light                 (the name)
#   snow   70  him in the snow before the house, looking up              FREE ON ROBLOX · PLAY IT WITH FRIENDS
#   end    84  the end card (comp.py draws it)
# python3 scene.py [preview]. Writes spec.json, frames_in.json, shots.json.
import json, math, os, sys
PREVIEW = len(sys.argv) > 1 and sys.argv[1] == "preview"
FPS, G, U, A, L = 30, 1.0, 15.0, 29.2, 0.5
TAU = math.tau
S = os.environ["REEL_SCRATCH"]
def lerp(a, b, k): return [a[i] + (b[i] - a[i]) * k for i in range(len(a))]
def ease(k): k = max(0.0, min(1.0, k)); return k * k * (3 - 2 * k)
def facing(frm, to): return math.atan2(-(to[0] - frm[0]), -(to[2] - frm[2]))
def hand(i, amt=1.0): return [0.04 * amt * math.sin(i * 0.06), 0.03 * amt * math.sin(i * 0.09 + 1), 0.02 * amt * math.sin(i * 0.04 + 2)]
def add(a, b): return [a[j] + b[j] for j in range(3)]
def him(pos, yaw, gait="Stare", phase=0.0, t=0.0, **o):
    return {"pos": {"x": pos[0], "y": pos[1], "z": pos[2]}, "yaw": yaw, "gait": gait, "phase": phase, "t": t, "seed": 4, "opts": o}
def flick(i, s=0.0): return 1 + 0.05 * math.sin(i * 0.9 + s) + 0.04 * math.sin(i * 2.3 + s * 2)

FLAME, WARM, PALE, COLD = "#ffa454", "#ffb766", "#93a6d6", "#4a5f92"
MOONS = [{"p": [-14, 26, -66], "col": PALE, "b": 7.0, "r": 90, "decay": 0.8}, {"p": [44, 24, -62], "col": PALE, "b": 5.0, "r": 80, "decay": 0.8}]
WINDOW = [{"p": [-24, U + 7, -20], "col": WARM, "b": 60, "r": 30}, {"p": [2, G + 8, -22], "col": WARM, "b": 26, "r": 24}]
PORCH = [{"p": [2, 10, -39], "col": WARM, "b": 3.0, "r": 22, "decay": 1.1}]
HATCH = {"near": [6.0, 28.0, 11.0], "r": 4.5, "names": ["HatchPanel"], "hinge": [6.0, 28.15, 8.05], "axis": "x"}
OPEN = math.pi / 2
LADDER = []
C1 = {"p": [4.4, 7.4, 11.6], "col": FLAME, "b": 16, "r": 26, "sh": True}      # the candelabra on the front hall console
C2 = {"p": [-6.5, 21.4, -18.4], "col": FLAME, "b": 16, "r": 26, "sh": True}   # and the upstairs hall's
TABLE = {"p": [-15, 7.0, 17.5], "col": FLAME, "b": 20, "r": 26, "sh": True}
SHOTS = {
    "ext": {"center": [2, 8, -44], "radius": 110, "lampRadius": 26, "maxLamps": 5, "lights": MOONS + PORCH + WINDOW},
    "snow": {"center": [2, 8, -44], "radius": 110, "lampRadius": 26, "maxLamps": 5, "lights": MOONS + PORCH + WINDOW},
    "hall": {"center": [1.5, 6, -10], "radius": 60, "lampRadius": 70, "maxLamps": 16, "shadowLamps": 2, "mirror": {"y": 1, "k": 0.4}, "lights": []},
    "bath": {"center": [-22, U + 5, 6], "radius": 40, "lampRadius": 0, "maxLamps": 0, "mirror": {"y": 15, "k": 0.35},
             "lights": [{"p": [-26, 24.6, 6], "col": "#ffeccc", "b": 34, "r": 44, "sh": True}]},
    "dolls": {"center": [6, 27, 10], "radius": 40, "lampRadius": 0, "maxLamps": 0, "door": HATCH, "lights": [{"p": [2, U + 8, -2], "col": COLD, "b": 9, "r": 40}, {"p": [2, U + 10, 24], "col": COLD, "b": 6, "r": 30}]},
    "light": {"door": HATCH, "center": [0, U + 5, -4], "radius": 60, "lampRadius": 0, "maxLamps": 0, "mirror": {"y": 15, "k": 0.22}, "lights": [{"p": [2, U + 11, -34], "col": COLD, "b": 9, "r": 40}, {"p": [2, U + 9, -4], "col": COLD, "b": 5, "r": 26}]},
    "bow": {"center": [1.5, 6, -4], "radius": 60, "lampRadius": 0, "maxLamps": 0, "mirror": {"y": 1, "k": 0.4}, "lights": [C1, {"p": [2, 10, 27], "col": COLD, "b": 4, "r": 30}]},
    "calm": {"center": [1.5, 6, -8], "radius": 60, "lampRadius": 0, "maxLamps": 0, "mirror": {"y": 1, "k": 0.45}, "lights": [C1, {"p": [2, 10, -27], "col": COLD, "b": 5, "r": 34}]},
    "table": {"center": [-15, 5, 17], "radius": 40, "lampRadius": 0, "maxLamps": 0, "mirror": {"y": 1, "k": 0.25}, "lights": [TABLE, {"p": [-30, 9, 22], "col": COLD, "b": 4, "r": 30}]},
    "face": {"center": [1.5, 6, -4], "radius": 60, "lampRadius": 0, "maxLamps": 0, "lights": [C1, {"p": [-2.5, 7.4, -7.5], "col": "#ffbe82", "b": 9, "r": 16}, {"p": [6.5, 11, 1.5], "col": COLD, "b": 14, "r": 14}]},
}
for s in SHOTS.values(): s["hide"] = ["Cord", "CordHandle", "CandyWrap", "CandyBody", "MailFlag", "MailTop", "MailBody", "MailArm", "MailPost"]
NIGHT = {"ambient": 0.10, "bg": 0x0c1322, "fog": [50, 190], "exposure": 1.7, "snow": {"n": 4200, "b": 0.8}}
DARK = {"ambient": 0.10, "bg": 0x04060a, "lamps": 0, "glow": 0.35, "lantern": 24}

extras = []
def pane(x, y, h, ei, w=6.0):
    for dx in (-w / 4 - 0.02, w / 4 + 0.02):
        for dy in (-h / 4, h / 4):
            extras.append({"pos": [x + dx, y + dy, -29.82], "s": [w / 2 - 0.35, h / 2 - 0.3, 0.05], "col": [120, 70, 30], "emissive": [255, 128, 38], "ei": ei})
    return list(range(len(extras) - 4, len(extras)))
UP = pane(2, 21.2, 5.5, 0.75)          # the upstairs hall window over the porch
LOW = pane(-14, 7.2, 5.5, 0.5) + pane(-34, 7.2, 5.5, 0.5) + pane(26, 7.2, 5.5, 0.22)
WIN = UP + LOW
TOP, BOT = [9.2, 28.2], [14.3, U]     # the folding ladder (z, y): on the hatch frame, on the floor
_l, _rx = math.hypot(TOP[0] - BOT[0], TOP[1] - BOT[1]), -math.atan2(BOT[0] - TOP[0], TOP[1] - BOT[1])
for x in (5.1, 6.9): LADDER.append(len(extras)); extras.append({"pos": [x, (TOP[1] + BOT[1]) / 2, (TOP[0] + BOT[0]) / 2], "s": [0.22, _l, 0.45], "rot": [_rx, 0, 0], "col": [150, 118, 80]})
for j in range(1, 12):
    LADDER.append(len(extras)); extras.append({"pos": [6.0, BOT[1] + (TOP[1] - BOT[1]) * j / 12, BOT[0] + (TOP[0] - BOT[0]) * j / 12], "s": [1.8, 0.16, 0.5], "rot": [_rx, 0, 0], "col": [150, 118, 80]})
frames, crs, shots, f = [], [], [], 0
def shot(name, n, fn):
    global f
    shots.append({"name": name, "start": f, "n": n})
    dense = dict((d.split(":")[0], d.split(":")[1:]) for d in os.environ.get("DENSE", "").split(",") if d)
    if name in dense: a = dense[name]; idx = list(range(int(a[1]) if len(a) > 1 else 0, n, int(a[0]) if a else 8))
    elif os.environ.get("DENSE"): idx = []
    else: idx = [0, n // 2, n - 1]
    for i in (idx if PREVIEW else range(n)):
        fr, cr = fn(i, i / max(1, n - 1))
        fr["f"] = f + i; fr["creature"] = cr is not None; fr["shot"] = name; fr.setdefault("hideIdx", WIN); fr["hideIdx"] = fr["hideIdx"] + ([] if name == "dolls" else LADDER)
        frames.append(fr)
        if cr: cr["f"] = f + i; crs.append(cr)
    f += n
def cam(p, look, fov, i=0, h=0.6, roll=0.0): return {"pos": add(p, hand(i, h)), "look": look, "fov": fov, "roll": roll}

def s_ext(i, k):
    return dict(NIGHT, cam=cam(lerp([0.5, 7.0, -89], [0.8, 7.0, -81], k), [2, 15.0, -34], 60, i), lamps=1, hideIdx=[]), None
shot("ext", 87, s_ext)
def s_hall(i, k):
    return dict(ambient=0.12, lamps=1, bg=0x05070c, exposure=1.0, cam=cam(lerp([1.6, 5.4, -28.6], [1.6, 5.6, -25.6], k), [1.6, 6.6, 6], 74, i)), None
shot("hall", 77, s_hall)
def s_bath(i, k):
    return dict(ambient=0.18, lamps=0, bg=0x05070c, exposure=1.15, cam=cam(lerp([-10.8, U + 5.4, 9.3], [-13.2, U + 5.3, 9.0], k), [-36, U + 4.6, 4.8], 78, i)), None
shot("bath", 77, s_bath)
def s_dolls(i, k):
    # under the open hatch: only his light up there... then him, bending over the edge to look down at you
    e = ease((i - 8) / 24)
    c = cam([5.9, U + 5.2, lerp([15.2], [14.4], k)[0]], [6.0, 28.6, 10.4], 56, i)
    p = lerp([6.0, A, 4.2], [6.0, A, 6.5], e)
    return dict(DARK, exposure=1.5, lantern=20, glow=0.9 * e, door=OPEN, cam=c, hideIdx=WIN), \
        him(p, facing(p, c["pos"]), "Stare", t=2 + i / FPS, Duck=0.5 + 1.0 * e, Look=[0.0, -0.5 - 0.5 * e])
shot("dolls", 39, s_dolls)
def s_light(i, k):
    p = lerp([-6.2, U, 14], [3.6, U, 14], 0.12 + 0.7 * k)
    return dict(DARK, exposure=1.5, lantern=34, door=0, cam=cam(lerp([1.2, U + 5.0, -20], [1.2, U + 5.0, -18.6], k), [0.4, U + 5.0, 14], 58, i)), \
        him(p, facing(p, [20, 0, 14]), "Walk", phase=k * 1.1 * TAU, t=i / FPS)
shot("light", 38, s_light)
BP = [1.4, G, 4.0]
def s_bow(i, k):
    c0 = [1.6, 5.6, -21.0]
    if i < 50:
        e = ease((i - 6) / 26)
        return dict(DARK, exposure=1.35, lantern=26, glow=2.2, xl=flick(i), cam=cam(lerp(c0, [1.6, 5.6, -18.6], i / 50), [1.5, 6.3, 4], 47 - 6 * ease(i / 50), i)), \
            him(BP, facing(BP, c0), "Bow", t=1 + i / FPS, K=e)
    j = i - 50                                            # the lights go; he's running
    if j < 5: return dict(DARK, exposure=0.02, lantern=0, xl=0, cam=cam([1.6, 5.6, -19.8], [1.5, 6.4, 4], 56, i, 0)), None
    m = (j - 5) / 21
    e = min(1, m * 1.5)
    p = lerp([1.4, G, -1.0], [1.55, G, -16.0], e ** 1.25)
    sh = 0.25 * e
    c = [1.6 + sh * math.sin(i * 2.3), 5.8 + sh * 0.7 * math.sin(i * 1.9), -20.4]
    hold = max(0, (m - 0.62) / 0.38)
    if hold > 0:                                          # his face an arm's length away, the porcelain splitting open
        return dict(DARK, exposure=1.25, lantern=12, glow=0.6, xl=0.5, cam={"pos": c, "look": [1.5 + 0.2 * math.sin(i * 2.9), 9.55, -16.4], "fov": 56 - 24 * min(1, hold * 1.3), "roll": 0.07 * math.sin(i * 2.1)},
                    flash={"i": 1.7, "pos": [0.2, 5.0, -21], "target": [1.5, 8.4, -16], "angle": 0.6}), \
            him(p, facing(p, c), "Reach", t=1 + i / FPS, Scream=min(1, hold * 3), Duck=0.55, Look=[0, -0.15])
    return dict(DARK, exposure=1.5, lantern=30, glow=1.2, xl=1, cam={"pos": c, "look": [1.5, 6.6, -4], "fov": 60, "roll": 0.04 * math.sin(i * 1.7)}), \
        him(p, facing(p, c), "Chase", phase=e * 2.4 * TAU + 0.6, t=i / FPS)
shot("bow", 77, s_bow)
def s_calm(i, k):
    p = [2.2, G, -6.5]
    return dict(DARK, exposure=1.35, lantern=26, xl=flick(i), cam=cam(lerp([0.6, 3.4, -26], [0.7, 3.4, -24.6], k), [2.0, 6.0, -4], 56, i)), him(p, math.pi, "Idle", t=2 + i / FPS)
shot("calm", 39, s_calm)
SEAT = [-15.0, G, 10.0]
def s_table(i, k):
    return dict(DARK, exposure=1.3, lantern=10, xl=flick(i), cam=cam(lerp([-13.2, 6.6, 26.6], [-13.4, 6.5, 25.6], k), [-14.9, 6.0, 10], 54, i)), him(SEAT, math.pi, "Sit", t=3 + i / FPS)
shot("table", 38, s_table)
FP = [1.5, G, -1.0]
def s_face(i, k):
    c = lerp([0.3, 8.7, -8.6], [0.6, 8.9, -7.0], ease(k))
    return dict(DARK, exposure=1.35, lantern=26, glow=0.8, xl=flick(i), cam=cam(c, [1.45, 9.35, -1.6], 44, i)), him(FP, facing(FP, [1.0, 0, -9]), "Stare", t=1.0 + i / FPS * 0.8)
shot("face", 77, s_face)
SP = [1.0, L, -62.0]
def s_snow(i, k):
    # (the upstairs light goes out while he watches)
    out = i >= 38
    return dict(NIGHT, exposure=1.8, lamps=1, lantern=60, glow=0, hideIdx=UP if out else [], cam=cam(lerp([3.4, 4.2, -84], [3.4, 4.4, -87], k), [0.4, 13.0, -40], 60, i)), \
        him(SP, facing(SP, [-24, 0, -30]), "Idle", t=5 + i / FPS, Look=[0.1, 0.5])
shot("snow", 70, s_snow)

W, H = (360, 640) if PREVIEW else (1080, 1920)
json.dump(crs, open("frames_in.json", "w"))
json.dump({"W": W, "H": H, "shots": SHOTS, "frames": frames, "avatars": [], "extras": extras, "fx": {"on": 1}, "neon": 1.2,
           "props": {"cache": f"{S}/xc"}, "skinCache": f"{S}/mon"}, open("spec.json", "w"))
json.dump(shots, open("shots.json", "w"))
print("ok", f, "frames", round(f / FPS, 2), "s")
