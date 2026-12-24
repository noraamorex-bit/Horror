# Reel 87 — "ROBLOX HORROR GAMES YOU CAN'T PLAY ALONE #13" (24 Dec): our family photo. Every night there's someone in it, closer. #2's exact
# format, look, music and slot lengths, cut fast. photo.py makes the prints first (the four of us on the sofa, the dark arch behind us).
#   hook (105)  the photo in the upstairs hall, a slow push: four smiles, and in the dark behind them...
#   card (120)  the hall at night, the photo at the end of it
#   72  "night 31: someone was in our family photo."  the photo | him, in the arch
#   33  "he wasn't there before."                     by day, the way it was: just us
#   90  "night 32: he was closer."                    the photo | him | Lily's smile
#   60  "so we burned it."                            in the fire | it curls black, him last
#   60  "in the morning it was back."                 by day, on its wall | his hand on Lily's shoulder
#   60  "tonight he wasn't in it."                    the photo: just us | the empty arch
#   75  "then i saw the glass."                       his reflection coming up in it | turn round: nobody... his face, 22.15 s
#   30  "RUN."                                        the hall, him after you
# python3 photo.py; python3 scene.py [preview].
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../tools"))
from xmas import *
R = Reel(); shot = R.shot
PH = f"{S}/reel87photo"
P0, PW, PHH = [2.0, U + 6.7, 29.2], 3.3, 4.4                                 # the photo's middle, its size
OLD = {"near": [2.0, 29.35], "r": 2.2, "names": ["Canvas", "Mat", "PictureFrame"]}
HIDE = JUNK + BIG + GLOWS + [OLD]
PIC = [ex({"pos": P0, "s": [PW, PHH, 0.03], "col": [240, 236, 226], "rough": 0.35, "img": f"{PH}/p{n}.png"}) for n in range(10)]
n0 = len(extras)
for dx, dy, w, h in ((0, PHH / 2 + .2, PW + .8, .4), (0, -PHH / 2 - .2, PW + .8, .4), (PW / 2 + .2, 0, .4, PHH), (-PW / 2 - .2, 0, .4, PHH)):
    ex({"pos": [P0[0] + dx, P0[1] + dy, 29.18], "s": [w, h, 0.26], "col": [150, 108, 48], "rough": 0.4})
    ex({"pos": [P0[0] + dx * .93, P0[1] + dy * .945, 29.1], "s": [w - .3 if h == .4 else .1, .1 if h == .4 else h, 0.28], "col": [196, 150, 74], "rough": 0.35})
FRAME = group(n0)
FIRE = fire()
LOGS = FIRE[-3:]                                                                # (the flames themselves are drawn in post.py)
BURN = [ex({"pos": [-37.3, G + 2.35, -12.0], "s": [1.5, 2.0, 0.03], "rot": [0.16, -math.pi / 2, 0.0], "col": [240, 236, 226], "rough": 0.7, "img": f"{PH}/p{n}.png"}) for n in (1, 10)]
CAND = {"p": [5.0, U + 7.0, 22.6], "col": "#ffcf9c", "b": 7.5, "r": 22, "decay": 1.1, "sh": 1}
NHALL = [CAND, {"p": [2, U + 10, 8], "col": MOON, "b": 2.6, "r": 30, "decay": 1.1}, {"p": [2, U + 10, -27], "col": MOON, "b": 2.4, "r": 28, "decay": 1.1}]
SHOTS = {
    "hall": {"center": [2, U + 5, 8], "radius": 50, "lampRadius": 0, "maxLamps": 0, "lights": NHALL, "hide": HIDE},
    "day": {"center": [2, U + 5, 20], "radius": 40, "lampRadius": 30, "maxLamps": 6, "shadowLamps": 1, "lights": [{"p": [5.0, U + 9.5, 18.0], "col": "#dfe8ff", "b": 9, "r": 40, "decay": 0.9}], "hide": JUNK + BIG + [OLD]},
    "fire": {"center": [-30, 5, -12], "radius": 34, "lampRadius": 0, "maxLamps": 0, "lights": FIREL + [{"p": [-33.4, 4.6, -10.6], "col": "#ffb070", "b": 2.6, "r": 10}], "hide": JUNK + BIG},
}
D = dict(DARK, ambient=0.05, exposure=1.7, lantern=0, glow=0)
DAY = dict(shot="day", ambient=0.16, bg=0xb9c4d2, lamps=1, xl=1, exposure=1.0, glow=0, lantern=0)
def at(d, u, v, fy, fov=50, i=0, side=0.0, h=0.3, dy=0.0):
    """a camera d studs off the wall that puts the photo's point (u, v) in the middle, fy down the screen"""
    x, y = P0[0] - (u - .5) * PW, P0[1] + (.5 - v) * PHH
    y -= (.5 - fy) * 2 * d * math.tan(math.radians(fov / 2))
    c = add([x + side, y + dy, 29.18 - d], hand(i, h)); return {"pos": c, "look": [x, y, 29.18], "fov": fov, "roll": 0.0}
def on(n): return [PIC[n]] + FRAME
def pic(name, frames, n, a, b, base=None, sh="hall", **o):
    def fn(i, k):
        e = ease(k); q = [a[j] + (b[j] - a[j]) * e for j in range(4)]
        bs = dict(D, xli={"0": flick(i)}) if sh == "hall" else dict(DAY)
        return dict(bs, shot=sh, show=on(n), cam=at(*q, i=i, side=o.get("side", 0.0) * (1 - e * .5))), None
    shot(name, frames, fn)
# where he is in each print (u, v), and the others
ARCH, NEAR, BEHIND, LILY, US = (.575, .40), (.545, .33), (.63, .28), (.63, .585), (.5, .52)
pic("hook", 105, 0, (8.4, *US, .27), (4.6, .53, .43, .24), side=0.6)
def s_card(i, k):
    return dict(D, shot="hall", show=on(0), xli={"0": flick(i)}, cam=cam(lerp([2.6, U + 5.7, 4.0], [2.2, U + 5.8, 13.0], ease(k)), [1.9, U + 5.6, 29], 54, i)), None
shot("card", 120, s_card)
# 1. "night 31: someone was in our family photo."
pic("night1", 36, 0, (7.4, *US, .40), (6.2, *US, .40), side=0.8)
pic("arch", 36, 0, (3.0, *ARCH, .42), (2.2, *ARCH, .40))
# 2. "he wasn't there before."
pic("before", 33, 3, (6.0, *US, .40), (5.0, *US, .40), sh="day", side=-0.5)
# 3. "night 32: he was closer."
pic("night2", 30, 1, (6.8, *US, .40), (5.8, *US, .40), side=-0.8)
pic("near", 30, 1, (2.8, *NEAR, .42), (2.0, *NEAR, .38))
pic("smile", 30, 1, (2.6, *LILY, .42), (2.1, *LILY, .42), side=0.3)
# 4. "so we burned it."
def s_fire(n, c0, c1, look, fov):
    def fn(i, k):
        o = {}
        o[str(BURN[n])] = {"pos": [-37.3, G + 2.35 - .25 * k * n, -12.0], "rot": [0.16 + .25 * k * n, -math.pi / 2, 0.05 * n * math.sin(i * .5)]}
        return dict(DARK, shot="fire", ambient=0.05, exposure=1.35, xli={"0": .55 * flick(i), "1": flick(i, 2), "2": flick(i, 3)}, show=LOGS + [BURN[n]], extrasOver=o, cam=cam(lerp(c0, c1, ease(k)), look, fov, i, .3)), None
    return fn
shot("burn", 30, s_fire(0, [-30.2, 4.6, -11.0], [-31.4, 4.3, -11.3], [-37.3, 2.9, -12], 40))
shot("ash", 30, s_fire(1, [-32.8, 3.9, -12.3], [-33.4, 3.7, -12.2], [-37.3, 2.8, -12], 40))
# 5. "in the morning it was back."
pic("back", 30, 2, (9.0, *US, .38), (7.6, *US, .38), sh="day", side=0.8)
pic("hand", 30, 2, (3.4, .63, .36, .42), (2.6, .63, .36, .42), sh="day")
# 6. "tonight he wasn't in it."
pic("gone", 30, 3, (6.8, *US, .40), (5.8, *US, .40), side=0.6)
pic("empty", 30, 3, (3.0, *ARCH, .42), (2.3, *ARCH, .42))
# 7. "then i saw the glass."
CE = (5.2, .5, .42, .44)
def s_glass(i, k):
    n = 3 if i < 5 else 4 + min(5, int((i - 5) / 3.4))
    return dict(D, shot="hall", show=on(n), xli={"0": (1 - .4 * ease((i - 3) / 18)) * flick(i)}, cam=at(CE[0] - .5 * ease(k), *CE[1:], i=i)), None
shot("glass", 25, s_glass)
def s_turn(i, k):
    c0 = at(CE[0] - .5, *CE[1:], i=i)["pos"]; c0 = [c0[0], U + 5.8, c0[2]]
    if i < 39:
        t = ease((i - 5) / 13); a = math.pi * t                                    # (from the wall round to the hall, over my left shoulder)
        look = [c0[0] + 8 * math.sin(a), lerp([U + 6.6], [U + 5.4], t)[0], c0[2] + 8 * math.cos(a)]
        return dict(D, shot="hall", exposure=2.6, show=on(9), xli={"0": .45 * flick(i)}, cam={"pos": c0, "look": look, "fov": 54 - 4 * ease((i - 20) / 18), "roll": 0.05 * math.sin(math.pi * t)}), None
    j = i - 39; c = [c0[0] + 0.2 * math.sin(i * 2.3), c0[1] - .4 + 0.16 * math.sin(i * 1.9), c0[2]]
    p = [c0[0] - .2, U, c0[2] - 4.4]
    return dict(D, shot="hall", exposure=1.3, lantern=12, glow=0.6, show=on(9), xli={"0": 0.2}, cam={"pos": c, "look": [p[0] + 0.2 * math.sin(i * 2.9), U + 8.85, p[2] + .4], "fov": 58 - 22 * min(1, 0.35 + j / 9), "roll": 0.08 * math.sin(i * 2.1)},
                flash={"i": 1.7, "pos": [c[0] + 1.2, U + 4.2, c[2]], "target": [p[0], U + 7.4, p[2]], "angle": 0.6}), \
        him(p, facing(p, c), "Reach", t=1 + i / FPS, Scream=min(1, 0.35 + j * 0.22), Duck=0.55, Look=[0, -0.15])
shot("turn", 50, s_turn)
def s_run(i, k):
    c = [1.7 + 0.3 * math.sin(i * 1.7), U + 5.4 + 0.22 * math.sin(i * 2.3), 9.0 - 17.0 * k]
    p = [1.7, U, 23.5 - 20.0 * k]
    return dict(D, shot="hall", exposure=1.9, lantern=12, glow=1.2, show=on(3), cam={"pos": c, "look": [1.7, U + 5.4, p[2]], "fov": 60, "roll": 0.06 * math.sin(i * 0.9)}), him(p, facing(p, c), "Chase", phase=k * 4.0 * TAU, t=i / FPS)
shot("run", 30, s_run)
R.write(SHOTS)
