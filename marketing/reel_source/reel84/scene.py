# Reel 84 — "ROBLOX HORROR GAMES YOU CAN'T PLAY ALONE #10" (23 Dec), #10 of the new run (74-80, 82, 83 = #1-#9): the last present.
# One more present under the tree than we put there: a photo of me, asleep, taken last night. Then we see the big one (the game's
# own: World/Frost bigPresent). #2's exact format, look, music and slot lengths, cut fast; the v176 winter house and the Lodger.
#   hook (105)  the dark living room, the tree, a present as tall as you... its lid lifts by itself, a light inside, and drops
#   card (120)  the tree and the fire on christmas morning, no big box
#   72  "christmas morning: one more present."   the presents under the tree | the one in front, a tag: To Jamie, from me
#   33  "wrapped in our own wallpaper."          it, on the hall console, against the hall's wall
#   90  "inside: a photo. of me, asleep."        the box open | the photo | closer: he's in it
#   60  "it was taken last night."               my bed, from where he stood: the photo held up in front of it | the bed, empty
#   60  "then we saw the big one."               the room at night, it stands beside the tree | its tag: To all of you, from me
#   60  "it was breathing."                      the lid, up and down | the gap, close: two embers
#   75  "don't open it."                         the lid goes up by itself | a hat, holly, he stands up out of it, looks... 22.15 s
#   30  "RUN."                                   out of the living room, him after you
# python3 photo.py first, then scene.py [preview]. Writes spec.json, frames_in.json (skin_frames.luau with FESTIVE=1), shots.json.
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../tools"))
from xmas import *
R = Reel(); shot = R.shot
FANS, PHOTO = "124437509434024", f"{S}/reel84photo/photo.png"
RED, CREAM = [112, 16, 24], [236, 228, 206]
BULBS, FIRE = tree_bulbs(), fire()
def gift(x, y, z, yaw, w=1.35, h=1.0, tag="To: Jamie\nFrom: me", lid=True):
    """a present wrapped like the big one; its front (the tag) towards yaw"""
    n0 = len(extras); fx, fz = -math.sin(yaw), -math.cos(yaw); rx, rz = -fz, fx
    def at(r, up, f): return [x + rx * r + fx * f, y + up, z + rz * r + fz * f]
    ex({"pos": at(0, h / 2, 0), "s": [w, h, w], "rot": [0, yaw, 0], "col": [18, 58, 48], "wrap": FANS, "wrapS": [1.5, 1.5]})
    if lid:
        ex({"pos": at(0, h / 2, 0), "s": [0.17, h + 0.03, w + 0.03], "rot": [0, yaw, 0], "col": RED, "rough": 0.45})
        ex({"pos": at(0, h / 2, 0), "s": [w + 0.03, h + 0.03, 0.17], "rot": [0, yaw, 0], "col": RED, "rough": 0.45})
        for a in range(4): ex({"shape": "ball", "pos": at(0.2 * math.cos(a * 1.571 + 0.6), h + 0.13, 0.2 * math.sin(a * 1.571 + 0.6)), "s": [0.42, 0.22, 0.17], "rot": [0, yaw - a * 1.571 - 0.6, 0.35], "col": RED, "rough": 0.45})
        ex({"shape": "ball", "pos": at(0, h + 0.12, 0), "s": [0.17] * 3, "col": [96, 12, 20], "rough": 0.45})
        ex({"pos": at(0.3, h * 0.52, w / 2 + 0.035), "s": [0.62, 0.42, 0.015], "rot": [0.04, yaw, -0.08], "col": CREAM, "text": {"t": tag, "col": [40, 30, 32]}})
    return group(n0)
UNDER = gift(-14.6, G, -9.6, 1.85)                                            # in front of the others, towards the room
CONS = gift(-6.45, 18.12, -15.9, -math.pi / 2)                                # on the upstairs hall's console, its front to the hall
OPEN = gift(-24.0, 3.12, -21.0, math.pi, h=0.62, lid=False)                    # on the coffee table, open: dark inside, the photo in it
_n0 = len(extras)
ex({"pos": [-24, 3.12 + 0.63, -21], "s": [1.2, 0.02, 1.2], "col": [150, 20, 28], "rough": 0.95})
for j in range(9): ex({"pos": [-24 + 0.42 * math.cos(j * 2.4), 3.12 + 0.66, -21 + 0.42 * math.sin(j * 2.4)], "s": [0.42, 0.02, 0.3], "rot": [0.3 * math.sin(j), j * 1.3, 0.25], "col": [168, 26, 34], "rough": 0.95})
ex({"pos": [-24, 3.12 + 0.76, -21], "s": [0.78, 1.0, 0.012], "rot": [math.pi / 2, 0.12, 0], "col": [240, 238, 230], "text": {"t": "sleep\nwell.", "col": [40, 30, 32]}})
OPEN += group(_n0)
NEARP = [ex({"pos": [0, -50, 0], "s": [1.2, 1.6, 0.012], "col": [240, 238, 230], "rough": 0.55, "img": PHOTO})]   # the photo held up (placed per shot)
# inside the big one: its glow under the lid, two embers in the gap
GLOW = [ex({"pos": box_at(0, 4.02, 0), "s": [4.0, 0.06, 4.0], "rot": [0, facing([0, 0, 0], BF), 0], "col": [120, 60, 20], "emissive": [255, 120, 40], "ei": 0.55})]
FACE = [ex({"shape": "ball", "pos": box_at(0, 4.2, 1.45), "s": [1.15, 1.7, 0.8], "rot": [0, facing([0, 0, 0], BF), 0], "col": [226, 220, 208], "emissive": [120, 100, 84], "ei": 0.16, "rough": 0.4})] + [ex({"shape": "ball", "pos": box_at(r, 4.38, 1.78), "s": [0.32, 0.26, 0.2], "rot": [0, facing([0, 0, 0], BF), 0], "col": [3, 3, 4]}) for r in (-0.24, 0.24)]
EMBER = FACE + [ex({"shape": "ball", "pos": box_at(r, 4.38, 1.88), "s": [0.07] * 3, "col": [255, 90, 30], "emissive": [255, 80, 20], "ei": 1.8}) for r in (-0.24, 0.24)]
LIVING = {"center": [-22, 6, -14], "radius": 42, "lampRadius": 0, "maxLamps": 0}
INBOX = {"p": box_at(0, 3.4, 0), "col": FLAME, "b": 9.0, "r": 16, "sh": 1, "dyn": 1}
TREEDIM = [dict(TREEL[0], b=3.4), TREEL[1]]
LAMPN = [{"p": [-4.0, U + 6.6, -17.4], "col": "#ffd9a6", "b": 6.0, "r": 16}, {"p": [2, U + 9, -10], "col": COLD, "b": 2.0, "r": 24}]
MORN = [{"p": [-24, 10, -27.5], "col": "#b7c4e2", "b": 24.0, "r": 46, "decay": 0.9}, {"p": [-20, 9, -20], "col": "#cdd4e6", "b": 2.0, "r": 26}]
NOLETTER = EATEN + ["WordsLetter", "Letter", "Glass"]
SHOTS = {
    "big": dict(LIVING, door=LIDRIG, lights=TREEDIM + WINL + [INBOX, {"p": [-23.5, 9.5, -7.0], "col": "#7f93c8", "b": 15.0, "r": 26}], hide=JUNK + ["Crumb"]),
    "morn": dict(LIVING, lights=TREEL + MORN + FIREL, hide=JUNK + BIG + NOLETTER),
    "console": {"center": [0, U + 5, -16], "radius": 30, "lampRadius": 0, "maxLamps": 0, "lights": LAMPN, "hide": JUNK + BIG},
    "table": dict(LIVING, lights=[{"p": [-24.8, 7.6, -23.4], "col": "#e6e2ea", "b": 7.0, "r": 18, "sh": 1}] + MORN[:1], hide=JUNK + BIG + ["Mug", "Book", "BookPages", "Coaster"]),
    "bed": {"center": [-30, U + 5, 18], "radius": 26, "lampRadius": 0, "maxLamps": 0, "lights": [{"p": [-24, U + 8.5, 28.0], "col": "#b7c4e2", "b": 8.0, "r": 34, "decay": 1.0}, {"p": [-33.4, U + 9.2, 21.0], "col": "#e6e2ea", "b": 3.0, "r": 12}], "hide": JUNK + BIG},
}
def night(i, **o): return dict(dict(DARK, shot="big", ambient=0.05, exposure=1.6, lantern=0, glow=0, door=0.0, xli={"4": 0}, show=BULBS), **o)
def lift(i, a, show=(), **o):                                                    # the lid a little up: the light inside spills out
    return night(i, door=a, xli={"4": min(1.0, a / 0.06) * flick(i)}, show=BULBS + (GLOW if a > 0.004 else []) + list(show), **o)

def s_hook(i, k):
    a = 0.075 * (ease((i - 34) / 14) - ease((i - 66) / 4)) + 0.11 * ease((i - 80) / 14)
    return lift(i, a, cam=cam(lerp([-28.5, 6.4, -14.6], [-24.6, 6.0, -12.4], ease(k)), [-12.7, 1.4, -8.2], 60, i)), None
shot("hook", 105, s_hook)
def s_card(i, k):
    return dict(DARK, shot="morn", ambient=0.10, exposure=1.3, lantern=0, show=BULBS + UNDER, cam=cam(lerp([-22.6, 6.2, -10.4], [-20.2, 5.8, -10.6], ease(k)), [-11.6, 4.9, -11.4], 60, i)), None
shot("card", 120, s_card)
# 1. "christmas morning: one more present."
def s_under(i, k):
    return dict(DARK, shot="morn", ambient=0.10, exposure=1.3, lantern=0, show=BULBS + UNDER, cam=cam(lerp([-20.6, 4.6, -13.2], [-19.6, 4.2, -12.4], ease(k)), [-12.8, 2.4, -10.8], 54, i)), None
shot("under", 36, s_under)
def s_tag(i, k):
    return dict(DARK, shot="morn", ambient=0.10, exposure=1.3, lantern=0, show=BULBS + UNDER, cam=cam(lerp([-17.9, 3.1, -9.9], [-17.0, 2.8, -9.6], ease(k)), [-14.6, 1.05, -9.75], 46, i, 0.3)), None
shot("tag", 36, s_tag)
# 2. "wrapped in our own wallpaper."
def s_wall(i, k):
    return dict(DARK, shot="console", ambient=0.10, exposure=1.35, lantern=0, show=CONS, cam=cam(lerp([-2.0, 20.6, -15.4], [-2.7, 20.3, -15.6], ease(k)), [-7.6, 18.75, -16.1], 54, i, 0.3)), None
shot("wall", 33, s_wall)
# 3. "inside: a photo. of me, asleep."
def s_open(i, k):
    return dict(DARK, shot="table", ambient=0.08, exposure=1.3, lantern=0, show=OPEN, cam=cam(lerp([-24.3, 7.2, -23.6], [-24.1, 6.2, -22.6], ease(k)), [-24, 3.8, -20.95], 42, i, 0.3)), None
shot("open", 30, s_open)
PFACE = [0.37, -0.33]                                                          # (what brings his face in the photo to the middle)
def held(i, d, fov, shot_, base, look, dx=0.0, dy=0.0, tilt=0.03, **o):
    """the photo held up in front of the camera, d studs out"""
    c = cam(base, look, fov, i, 0.3); f = [look[j] - c["pos"][j] for j in range(3)]; n = math.sqrt(sum(v * v for v in f)); f = [v / n for v in f]
    yaw = math.atan2(-f[0], -f[2]); pitch = math.asin(f[1]); r = [math.cos(yaw), 0, -math.sin(yaw)]
    up = [r[1] * f[2] - r[2] * f[1], r[2] * f[0] - r[0] * f[2], r[0] * f[1] - r[1] * f[0]]
    p = [c["pos"][j] + f[j] * d + r[j] * dx + up[j] * dy for j in range(3)]
    return dict(DARK, shot=shot_, ambient=0.10, exposure=2.0 if shot_ == "bed" else 1.1, lantern=0, cam=c, show=NEARP, extrasOver={str(NEARP[0]): {"pos": p, "rot": [-pitch, yaw + math.pi, tilt + 0.012 * math.sin(i * 0.2)]}}, **o), None
def s_photo(i, k): return held(i, 2.5 - 0.3 * ease(k), 44, "table", [-24.2, 6.6, -24.6], [-24.0, 4.0, -19.0])
shot("photo", 30, s_photo)
def s_glove(i, k): return held(i, 1.25 - 0.5 * ease(k), 40, "table", [-24.2, 6.6, -24.6], [-24.0, 4.0, -19.0], dx=PFACE[0], dy=PFACE[1], tilt=0.05)
shot("glove", 30, s_glove)
# 4. "it was taken last night." the photo against my bed, from where he stood | my bed
PC, PL = [-27.6, 25.0, 13.8], [-36.4, 20.9, 18.0]
def s_match(i, k): return held(i, 2.6 + 0.5 * ease(k), 58, "bed", PC, PL, dy=-0.2, tilt=0.02, flash={"i": 6.0, "pos": [PC[0] + 0.6, PC[1] + 1.2, PC[2] - 0.6], "target": PL, "angle": 0.5})
shot("match", 30, s_match)
def s_bed(i, k):
    return dict(DARK, shot="bed", ambient=0.12, exposure=2.1, lantern=0, show=(), cam=cam(lerp(PC, [-28.6, 24.4, 14.4], ease(k)), PL, 56, i)), None
shot("bed", 30, s_bed)
# 5. "then we saw the big one."
def s_big(i, k): return night(i, cam=cam(lerp([-26.6, 6.4, -9.4], [-24.4, 6.2, -9.0], ease(k)), [-12.6, 4.9, -7.9], 64, i)), None
shot("big", 30, s_big)
def s_bigtag(i, k):
    a, b = box_at(1.0, 4.4, 6.2), box_at(0.95, 4.1, 5.0)
    return night(i, cam=cam(lerp(a, b, ease(k)), box_at(0.6, 3.5, 2.2), 46, i, 0.3), flash={"i": 1.6, "pos": box_at(-1.5, 6, 8), "target": box_at(0.6, 3.4, 2), "angle": 0.5}), None
shot("bigtag", 30, s_bigtag)
EYE = 8.68                                                                      # (his eyes, over his feet)
# 6. "it was breathing."
def breath(i): return 0.055 * (0.5 - 0.5 * math.cos(i / 30 * TAU * 1.05))
def s_breath(i, k): return lift(i, breath(i), cam=cam(lerp(box_at(-2.2, 5.8, 9.6), box_at(-1.8, 5.6, 8.6), ease(k)), box_at(0, 3.7, 0), 50, i)), None
shot("breath", 30, s_breath)
def s_gap(i, k):
    a = 0.02 + 0.16 * ease(i / 18); c = cam(lerp(box_at(0.4, 4.5, 6.0), box_at(0.15, 4.42, 4.9), ease(k)), box_at(0, 4.42, 1), 34, i, 0.3)
    p = box_at(0, 4.42 - EYE - 2.6 * (1 - ease((i - 2) / 13)), 0.55)
    return night(i, door=a, xli={"4": 0.05}, flash={"i": 0.8 * ease((i - 6) / 8), "pos": box_at(0.5, 4.45, 3.1), "target": box_at(0, 4.42, 1), "angle": 0.35}, cam=c) | {"glow": 0.4}, him(p, facing(p, c["pos"]), "Bow", t=1 + i / FPS, K=0.0)
shot("gap", 30, s_gap)
# 7. "don't open it." it opens itself; he stands up out of it... and his face on frame 39 of the second shot (slot frame 64, 22.15 s)
def s_lid(i, k):
    a = 1.95 * ease((i - 2) / 17)
    return lift(i, max(a, 0.02), cam=cam(lerp([-24.4, 6.2, -10.6], [-23.4, 6.3, -10.2], ease(k)), [-13.0, 5.8, -5.8], 50, i)), None
shot("lid", 25, s_lid)
def s_rise(i, k):
    c0 = [-23.4, 6.3, -10.2]
    if i < 30:
        u = math.floor(i / 3) * 3; h = -8.6 + 8.6 * ease(u / 21)
        p = [BOX[0], G + h, BOX[2]]
        return lift(i, 1.95, cam=cam(lerp(c0, [-22.4, 6.3, -9.8], ease(i / 30)), lerp([-13.0, 5.8, -5.8], [-13.0, 7.8, -5.8], ease(i / 22)), 50 - 6 * ease((i - 18) / 12), i), ) | {"lantern": 14, "glow": 1.0}, \
            him(p, facing(p, c0), "Bow", t=1 + i / FPS, K=0.0, Look=[0.5 * (1 - ease((i - 20) / 6)), -0.1])
    if i < 39: return night(i, shot="big", door=1.95, exposure=0.5, show=(), xli={"0": 0, "1": 0, "4": 0}, cam=cam([-22.4, 6.3, -9.8], [-13.0, 7.8, -5.8], 44, i, 0.6)), None
    j = i - 39
    p = [-18.3, G, -8.1]; c = [-22.4 + 0.14 * math.sin(i * 1.9), 5.8 + 0.16 * math.sin(i * 1.9), -9.7 + 0.22 * math.sin(i * 2.3)]
    return night(i, exposure=1.3, show=(), door=1.95, xli={"0": 0.25, "1": 0, "4": 0}, cam={"pos": c, "look": [-18.7, 9.75, -8.25 + 0.2 * math.sin(i * 2.9)], "fov": 58 - 22 * min(1, 0.35 + j / 9), "roll": 0.08 * math.sin(i * 2.1)},
                 flash={"i": 1.7, "pos": [c[0] - 0.4, 5.0, -11.4], "target": [-18.2, 8.4, -8.1], "angle": 0.6}) | {"lantern": 12, "glow": 0.6}, \
        him(p, facing(p, c), "Reach", t=1 + i / FPS, Scream=min(1, 0.35 + j * 0.22), Duck=0.55, Look=[0, -0.15])
shot("rise", 50, s_rise)
# RUN: out of the living room into the hall
def s_run(i, k):
    c = [-14.0 + 15.0 * k, 6.4 + 0.22 * math.sin(i * 2.3), -20.2 + 0.3 * math.sin(i * 1.7)]
    p = [-29.0 + 19.0 * k, G, -18.8 - 1.4 * ease(k * 1.4)]
    return night(i, door=1.95, exposure=1.9, cam={"pos": c, "look": [p[0], 6.4, p[2]], "fov": 60, "roll": 0.06 * math.sin(i * 0.9)}) | {"lantern": 13, "glow": 1.2}, him(p, facing(p, c), "Chase", phase=k * 4.0 * TAU, t=i / FPS)
shot("run", 30, s_run)
R.write(SHOTS)
