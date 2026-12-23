# Reel 83 — "ROBLOX HORROR GAMES YOU CAN'T PLAY ALONE #9" (23 Dec), #9 of the new run (74-80, 82 = #1-#8): bells on the roof on
# christmas eve. Lily thinks it's santa; there's a sleigh bell for every step he takes. #2's exact format, look, music and slot
# lengths, cut fast; the v176 winter house and the Lodger with the holly in his hatband and the bells on his lantern (the game's own).
#   hook (105)  a huge moon behind our snowy roof: a tall man in a top hat walks the ridge with a lantern
#   card (120)  the living room by the fire: the stockings, the tree, the cookies we left out
#   72  "christmas eve: lily heard bells on the roof."  his shoes in the snow on the ridge | over her lit window, bent down to it
#   33  "so we left cookies out."            the plate, the milk, her letter: Dear Santa
#   90  "he ate them all. then he wrote back."  him bent over the little table by the fire | crumbs | "Thank you, Lily."
#   60  "then the bells came upstairs."      from the top of the stairs: his lantern, the hat | his shoes on the treads
#   60  "one jingle. every step."            down the upstairs hall | my door, light coming along under it
#   60  "then they stopped. at my door."     two shoes' shadows in the light under it | it opens, a hand's width
#   75  "that's not santa."                  him in the doorway, stooped under it; the lantern goes out, nobody there... his face, 22.15 s
#   30  "RUN."                               the upstairs hall, him after you
# python3 scene.py [preview]. Writes spec.json, frames_in.json (tools/creature/skin_frames.luau with FESTIVE=1), shots.json.
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../tools"))
from xmas import *
R = Reel(); shot = R.shot
RIDGE = 43.2                                                                 # the snow on the roof's ridge (along x, z 0)
BULBS, FIRE = tree_bulbs(), fire()
_n0 = len(extras); MX, MY = -13.0, 168.0
ex({"shape": "ball", "pos": [MX, MY, 330], "s": [172, 172, 172], "col": [226, 222, 206], "emissive": [236, 226, 200], "ei": 0.85, "rough": 1.0})
for dx, dy, r in ((-22, 26, 34), (24, -2, 40), (-10, -24, 26), (30, 36, 20), (-44, -4, 20)): ex({"shape": "ball", "pos": [MX + dx, MY + dy, 330 - math.sqrt(86 ** 2 - dx * dx - dy * dy) + 5], "s": [r, r * 0.9, 14], "col": [186, 180, 168], "emissive": [196, 186, 168], "ei": 0.62, "rough": 1.0})
MOONB = group(_n0)
_n0 = len(extras)                                                            # Lily's window from outside, lit
for dx in (-1.5, 1.5): ex({"pos": [26 + dx, 23.7, 30.14], "s": [2.7, 2.7, 0.05], "col": [120, 70, 30], "emissive": [255, 150, 70], "ei": 0.75})
LILYW = group(_n0)
UNDER = [ex({"pos": [-8.35, U + 0.07, 24.0], "s": [0.12, 0.12, 4.7], "col": [255, 170, 90], "emissive": [255, 150, 64], "ei": 1.5})]      # the light under my door
SHOE = [ex({"pos": [-8.42, U + 0.07, z], "s": [0.14, 0.16, 0.62], "col": [4, 4, 5]}) for z in (23.35, 24.55)]
FANGLE = lambda i: 0.0
HIDE = JUNK + BIG
def H(*more): return HIDE + [x for m in more for x in m]
WOOD = {"near": [-38.6, -4.6], "r": 2.4, "names": ["BasketWeave", "Basket", "BasketFill", "BlanketRoll"]}
LIVING = {"center": [-24, 6, -14], "radius": 40, "lampRadius": 0, "maxLamps": 0}
ROOML = [{"p": [-24, U + 8.5, 28.6], "col": MOON, "b": 3.4, "r": 24, "decay": 1.0}, {"p": [-38.5, U + 8, 12], "col": MOON, "b": 2.2, "r": 18}]
HALLL = [{"p": [2, U + 10, 27], "col": MOON, "b": 2.4, "r": 30, "decay": 1.1}, {"p": [2, U + 10, -27], "col": MOON, "b": 2.4, "r": 28, "decay": 1.1}, {"p": [-5.4, U + 6.4, -18.4], "col": FLAME, "b": 6, "r": 18}]
SHOTS = {
    "roof": {"center": [-6, 30, 0], "radius": 130, "lampRadius": 0, "maxLamps": 0, "lights": [{"p": [-10, 30, -70], "col": PALE, "b": 5.0, "r": 120, "decay": 0.7}], "hide": H(["WireSeg", "Transformer", "Crossarm", "Insulator"])},
    "ridge": {"center": [-6, 40, 0], "radius": 40, "lampRadius": 0, "maxLamps": 0, "lights": [{"p": [6, 58, -20], "col": PALE, "b": 7.0, "r": 60, "decay": 0.9}], "hide": H()},
    "lilyw": {"center": [26, 22, 30], "radius": 60, "lampRadius": 0, "maxLamps": 0, "lights": [{"p": [6, 34, 62], "col": PALE, "b": 7.0, "r": 80, "decay": 0.8}, {"p": [26, 23, 32.5], "col": WARM, "b": 3.4, "r": 13}], "hide": H(GLOWS)},
    "cosy": dict(LIVING, lights=FIREL + TREEL + WINL, hide=H(["Crumb", "AnswerLetter"])),
    "plate": dict(LIVING, lights=FIREL + [{"p": [-31.0, 7.0, -5.8], "col": "#ffe2bd", "b": 6.0, "r": 14}], hide=H(["Crumb", "AnswerLetter"], [WOOD])),
    "eating": dict(LIVING, lights=FIREL + WINL, hide=H(EATEN, GLOWS, ["AnswerLetter"])),
    "crumbs": dict(LIVING, lights=FIREL + [{"p": [-30.8, 6.2, -5.6], "col": "#e8dccb", "b": 7.0, "r": 13}], hide=H(EATEN, GLOWS, ["WordsLetter"], [WOOD])),
    "stairs": {"center": [-2, 12, 6], "radius": 40, "lampRadius": 0, "maxLamps": 0, "lights": HALLL[:1] + [{"p": [2, 9, -10], "col": COLD, "b": 2.5, "r": 24}], "hide": H(GLOWS)},
    "hall": {"center": [2, U + 5, 0], "radius": 50, "lampRadius": 0, "maxLamps": 0, "lights": HALLL, "hide": H(GLOWS)},
    "room": {"center": [-18, U + 5, 20], "radius": 36, "lampRadius": 0, "maxLamps": 0, "door": JDOOR, "lights": ROOML + [{"p": [-4.5, U + 5.0, 24], "col": FLAME, "b": 9.0, "r": 20, "sh": 1, "dyn": 1}], "hide": H(GLOWS)},
}
ROOF = {"ambient": 0.10, "bg": 0x0d1526, "fog": [400, 2600], "exposure": 1.7, "snow": {"n": 4200, "b": 0.8}}
def cosy(i, sh="cosy", bulbs=True, **o):
    return dict(dict(DARK, shot=sh, ambient=0.05, exposure=1.35, xli=dict({"0": flick(i), "1": flick(i, 2)}, **({} if sh in ("cosy", "eating") else {"0": 0.35 * flick(i)})), show=FIRE + (BULBS if bulbs else []), extrasOver=fire_move(i, FIRE)), **o)

# hook / the end card's background: he walks our roof
def s_hook(i, k):
    p = [lerp([-19.5], [-7.5], k)[0], RIDGE, 0.0]
    return dict(ROOF, shot="roof", lantern=60, glow=0, cam=cam(lerp([-13, 22.5, -64], [-13, 22.5, -58], ease(k)), [-13, 30.6, 0], 46, i, 0.6), show=MOONB), him(p, -math.pi / 2, "Walk", phase=k * 3.5 * TAU, t=i / FPS)
shot("hook", 105, s_hook)
def s_card(i, k):
    return cosy(i, cam=cam(lerp([-19.5, 7.0, -7.6], [-23.5, 6.6, -8.4], ease(k)), [-36.6, 5.4, -9.6], 62, i)), None
shot("card", 120, s_card)
# 1. "christmas eve: lily heard bells on the roof."
def s_shoes(i, k):
    p = [-6.6 + 4.6 * k, RIDGE, 0.0]
    return dict(ROOF, shot="ridge", lantern=34, glow=0, exposure=1.8, snow={"n": 2600, "b": 0.7}, cam=cam([-3.4, RIDGE + 2.3, -8.0], [-4.0, RIDGE + 1.7, 0], 54, i), show=()), him(p, -math.pi / 2, "Walk", phase=(0.2 + k * 1.6) * TAU, t=i / FPS)
shot("shoes", 36, s_shoes)
def s_over(i, k):
    c = cam(lerp([19.5, 9.0, 55], [20.4, 10.0, 52], ease(k)), [25.6, 28.2, 30], 44, i)
    p = [25.0, 29.0, 31.0]
    return dict(ROOF, shot="lilyw", lantern=20, glow=1.0, exposure=1.8, snow={"n": 2600, "b": 0.7}, cam=c, show=LILYW), him(p, facing(p, [23, 0, 60]), "Stare", t=1 + i / FPS, Duck=0.6 + 0.9 * ease(k * 1.3), Look=[0.0, -0.5])
shot("over", 36, s_over)
# 2. "so we left cookies out."
def s_plate(i, k):
    return cosy(i, "plate", False, cam=cam(lerp([-31.4, 5.5, -8.6], [-32.0, 5.0, -8.0], ease(k)), [-34.35, 3.25, -6.65], 40, i, 0.3)), None
shot("plate", 33, s_plate)
# 3. "he ate them all. then he wrote back."
def s_eating(i, k):
    c = cam(lerp([-17.8, 5.6, -10.4], [-19.0, 5.6, -10.0], ease(k)), [-33.2, 5.6, -8.0], 44, i)
    p = [-31.2, G, -7.6]
    return cosy(i, "eating", False, cam=c, lantern=14, glow=0.0, ambient=0.08, exposure=1.5), him(p, facing(p, [-34.4, 0, -6.7]), "Bow", t=1 + i / FPS, K=0.55, Look=[0.0, -0.3] if i < 19 else [2.4 * ease((i - 19) / 5), -0.1])
shot("eating", 30, s_eating)
def s_crumbs(i, k):
    return cosy(i, "crumbs", False, cam=cam(lerp([-32.5, 5.0, -7.8], [-32.9, 4.6, -7.6], ease(k)), [-34.5, 3.2, -6.85], 40, i, 0.3), exposure=1.45), None
shot("crumbs", 30, s_crumbs)
def s_answer(i, k):
    return cosy(i, "crumbs", False, cam=cam(lerp([-32.3, 4.3, -6.6], [-32.55, 4.12, -6.55], ease(k)), [-34.09, 3.42, -6.33], 38, i, 0.3), exposure=1.45), None
shot("answer", 30, s_answer)
# 4. "then the bells came upstairs."
def stair(z): return 2.1 + (z + 5.3) / 1.6 * 1.0
def s_top(i, k):
    z = -1.0 + 6.4 * k; p = [-5.0, stair(z), z]
    c = cam([-4.4, U + 5.6, 18.6], lerp([-5, 9.4, 2], [-5, 11.4, 5], k), 52, i)
    return dict(DARK, shot="stairs", exposure=1.8, lantern=20, glow=0.5, cam=c), him(p, facing(p, c["pos"]), "Walk", phase=k * 1.4 * TAU, t=i / FPS, Look=[0, 0.35])
shot("top", 30, s_top)
def s_tread(i, k):
    z = 4.0 + 3.4 * k; p = [-5.0, stair(z), z]
    return dict(DARK, shot="stairs", exposure=1.7, lantern=28, glow=0.0, cam=cam([-6.6, 15.9, 12.2], [-5.0, 9.9, 5.6], 50, i, 0.3)), him(p, math.pi, "Walk", phase=(0.1 + k * 0.9) * TAU, t=i / FPS)
shot("tread", 30, s_tread)
# 5. "one jingle. every step."
def s_hall(i, k):
    c = cam([1.6, U + 5.4, 14.0], [1.6, U + 5.2, -10], 48, i)
    p = [1.8, U, -13.0 + 9.0 * k]
    return dict(DARK, shot="hall", exposure=1.7, lantern=16, glow=0.6, xli={"2": flick(i)}, cam=c), him(p, facing(p, c["pos"]), "Walk", phase=k * 1.8 * TAU, t=i / FPS)
shot("hall", 30, s_hall)
def under(i, on, shoes=False, **o): return dict(dict(DARK, shot="room", exposure=1.7, door=0.0, xli={"2": 0}, show=(UNDER if on else []) + (SHOE if shoes else [])), **o)
def s_sweep(i, k):
    x = -8.35; z = 21.7 + 2.3 * ease(k * 1.2)                                  # the light comes along the gap
    w = 4.7 * max(0.05, ease(k * 1.2))
    return under(i, True, cam=cam(lerp([-24.5, U + 3.4, 21.0], [-23.0, U + 3.2, 21.4], ease(k)), [-8, U + 1.3, 24], 50, i), extrasOver={str(UNDER[0]): {"pos": [x, U + 0.07, z]}}), None
shot("sweep", 30, s_sweep)
# 6. "then they stopped. at my door."
def s_stop(i, k):
    return under(i, True, True, cam=cam(lerp([-18.5, U + 2.0, 22.6], [-16.6, U + 1.7, 23.0], ease(k)), [-8, U + 0.55, 24], 46, i, 0.3), ambient=0.12, extrasOver={str(UNDER[0]): {"pos": [-8.35, U + 0.07, 24.0]}}), None
shot("stop", 30, s_stop)
def s_ajar(i, k):
    return dict(DARK, shot="room", exposure=1.7, door=-0.42 * ease((i - 3) / 24), xli={"2": flick(i)}, cam=cam(lerp([-12.4, U + 4.9, 28.4], [-12.0, U + 4.9, 28.2], k), [-8, U + 5.0, 25.0], 62, i)), None
shot("ajar", 30, s_ajar)
# 7. "that's not santa." him in the doorway; the lantern goes out; nobody there... and his face on frame 39 (slot frame 64, 22.15 s)
DP = [-6.4, U, 24.0]
def s_him(i, k):
    c0 = [-22.0, U + 4.6, 21.2]
    return dict(DARK, shot="room", exposure=1.8, door=-1.5, lantern=9, glow=1.4, xli={"2": 0.35}, cam=cam(lerp(c0, [-20.6, U + 4.7, 21.5], ease(k)), [-7.4, U + 5.4, 24], 48, i)), him(DP, facing(DP, c0), "Bow", t=1 + i / FPS, K=0.0, Duck=0.5, Look=[0.0, 0.0])
shot("him", 25, s_him)
def s_face(i, k):
    c0 = [-20.6, U + 4.7, 21.5]
    if i < 24:
        out = i in (14, 16, 17) or i > 20
        return dict(DARK, shot="room", exposure=1.8, door=-1.5, lantern=0 if out else 9, glow=0 if out else 1.4, xli={"2": 0 if out else 0.35}, cam=cam(lerp(c0, [-19.8, U + 4.8, 21.7], ease(i / 24)), [-7.4, U + 5.6, 24], 46, i)), \
            him(DP, facing(DP, c0), "Bow", t=1.8 + i / FPS, K=0.75 * ease(i / 13), Duck=0.5)
    if i < 39: return dict(DARK, shot="room", exposure=1.5, door=-1.5, lantern=0, glow=0, xli={"2": 0.0}, cam=cam([-19.8, U + 4.8, 21.7], lerp([-7.4, U + 5.0, 24], [-9.0, U + 4.6, 22.5], ease((i - 24) / 15)), 48, i, 0.8)), None
    j = i - 39
    p = [-16.6, U, 22.0]; c = [-20.6 + 0.16 * math.sin(i * 1.9), U + 4.8 + 0.16 * math.sin(i * 1.9), 21.2 + 0.22 * math.sin(i * 2.3)]
    return dict(DARK, shot="room", exposure=1.3, door=-1.5, lantern=12, glow=0.6, xli={"2": 0.0}, cam={"pos": c, "look": [-17.0, U + 8.75, 21.9 + 0.2 * math.sin(i * 2.9)], "fov": 58 - 22 * min(1, 0.35 + j / 9), "roll": 0.08 * math.sin(i * 2.1)},
                flash={"i": 1.7, "pos": [c[0] - 0.6, U + 4.0, 20.2], "target": [-16.4, U + 7.4, 22], "angle": 0.6}), \
        him(p, facing(p, c), "Reach", t=1 + i / FPS, Scream=min(1, 0.35 + j * 0.22), Duck=0.55, Look=[0, -0.15])
shot("face", 50, s_face)
# RUN: down the upstairs hall, looking back
def s_run(i, k):
    c = [1.7 + 0.3 * math.sin(i * 1.7), U + 5.4 + 0.22 * math.sin(i * 2.3), 9.0 - 17.0 * k]
    p = [1.7, U, 23.5 - 20.0 * k]
    return dict(DARK, shot="hall", exposure=1.9, lantern=12, glow=1.2, cam={"pos": c, "look": [1.7, U + 5.4, p[2]], "fov": 60, "roll": 0.06 * math.sin(i * 0.9)}), him(p, facing(p, c), "Chase", phase=k * 4.0 * TAU, t=i / FPS)
shot("run", 30, s_run)
R.write(SHOTS, texts=[{"n": "AnswerLetter", "of": "WordsLetter", "t": "Thank you,\nLily.", "font": "Garamond", "col": [30, 26, 30]}])
