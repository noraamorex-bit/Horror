# Reel 88 — "ROBLOX HORROR GAMES YOU CAN'T PLAY ALONE #14" (28 Dec): New Year's Eve. We count down from ten; so does someone upstairs. At
# midnight the lights go (the game's v183 event: the blackout on the countdown's last second) and every firework outside shows him closer.
# #2's exact format, look, music and slot lengths, cut fast. tv.py makes the TV's pictures first; the sky's fireworks are post.py's.
#   hook (105)  fireworks over our snowy roof, and a tall man in a top hat standing up there, watching them
#   card (120)  the dark living room, their colours coming in through the windows
#   72  "new year's eve: we counted down from ten."   Lily and me on the sofa, the TV's light on us | the TV: 10, 9, 8
#   33  "someone counted with us."                    we both look up at the ceiling
#   90  "from upstairs. three. two. one."             the top of the stairs, a light coming | his shoes on the treads | the TV: 3, 2, 1
#   60  "at midnight the lights went out."            HAPPY NEW YEAR, and then nothing | the dark sofa in a red flash
#   60  "the fireworks lit up the hall."              the marble hall: red, nobody | blue, nobody
#   60  "he was in every flash."                      gold: by the front door | red: under the stairs
#   75  "closer every time."                          green: a few steps off, bowing | dark. dark... his face, 22.15 s
#   30  "RUN."                                        the hall, him after you, the sky going off behind him
# python3 scene.py [preview]. flashes.json: the frames the fireworks land on (audio.py, post.py).
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../tools"))
from xmas import *
R = Reel(); shot = R.shot
C, TVD = f"{S}/avcache", f"{S}/reel88tv"
HIDE = JUNK + BIG + GLOWS + ["HallCandle", "HallFlame", "Candle", "Flame"]
BULBS, FIRE = tree_bulbs(), fire()
SCR = {n: ex({"pos": [-24, 5.55, -28.40], "rot": [0, math.pi, 0], "s": [6.14, 3.38, 0.02], "col": [4, 5, 8], "emissive": [255, 255, 255], "ei": 0.95, "rough": 0.6, "img": f"{TVD}/{n}.png"}) for n in [f"n{q}" for q in range(10, 0, -1)] + ["year"]}
GOLD, RED, BLUE, GREEN, WHITE = "#ffc060", "#ff4a3c", "#5aa0ff", "#58e88a", "#fff0dc"
FL = {}                                                                         # shot -> [[frame, colour]]
def boom(i, at, tau=7.0):
    """how bright the sky is at frame i: a burst flares, stutters, dies (at = [[frame, colour], ...])"""
    out, col = 0.0, WHITE
    for a, c in at:
        if i < a: continue
        q = i - a; e = math.exp(-q / tau) * (1 - 0.35 * math.exp(-((q - 3) / 1.2) ** 2)) * (1.0 if q else 0.75)
        if e > out: out, col = e, c
    return out, col
def sky(e, col, base=(9, 14, 26)):
    c = [int(col[j:j + 2], 16) for j in (1, 3, 5)]
    v = [min(255, int(b + (q * 0.55 - b) * min(1, e * 0.6))) for b, q in zip(base, c)]
    return v[0] << 16 | v[1] << 8 | v[2]

LIVING = {"center": [-24, 6, -14], "radius": 40, "lampRadius": 0, "maxLamps": 0}
TVL = {"p": [-24, G + 4.6, -26.2], "col": "#9db6ff", "b": 17.0, "r": 30, "decay": 1.1, "sh": 1}
SHOTS = {
    "roof": {"center": [-6, 30, 0], "radius": 130, "lampRadius": 0, "maxLamps": 0, "lights": [{"p": [-10, 30, -70], "col": PALE, "b": 4.0, "r": 120, "decay": 0.7}], "hide": HIDE + ["WireSeg", "Transformer", "Crossarm", "Insulator"]},
    "cosy": dict(LIVING, lights=FIREL + TREEL + [TVL], hide=HIDE),
    "dark": dict(LIVING, lights=[{"p": [-34, G + 8, -27], "col": COLD, "b": 1.6, "r": 34, "decay": 0.9}, {"p": [-15, G + 9, -26], "col": COLD, "b": 1.2, "r": 26, "decay": 0.9}], hide=HIDE),
    "stairs": {"center": [-2, 12, 6], "radius": 40, "lampRadius": 0, "maxLamps": 0, "lights": [{"p": [2, U + 10, 27], "col": MOON, "b": 2.4, "r": 30, "decay": 1.1}, {"p": [2, 9, -10], "col": COLD, "b": 2.5, "r": 24}], "hide": HIDE},
    "hall": {"center": [1.5, 6, -4], "radius": 62, "lampRadius": 0, "maxLamps": 0, "mirror": {"y": 1, "k": 0.45}, "lights": [{"p": [2, 10, 26], "col": COLD, "b": 1.8, "r": 30}, {"p": [2, 11, -27], "col": COLD, "b": 1.6, "r": 26}], "hide": HIDE},
}
AVS = [{"pos": [0, -200, 0], "yaw": 0, "scale": sc, "rbx": {"cache": C, "skin": "#d6a07a", "shirt": sh, "pants": pa, "faces": ["144080495", "7074932", "8329421"], "hats": [hat]}}
       for sc, sh, pa, hat in ((1.0, "398633582", "398633811", "1103003368"), (0.84, "382537700", "382537568", "376526888"))]
def kids(i, up=0.0, face=0, turn=0.0):
    out = []
    for j, (x, sc) in enumerate(((-22.8, 1.0), (-25.2, 0.84))):
        w = 0.03 * math.sin(i * 0.23 + j * 2); arm = 0.16
        out.append({"i": j, "pos": [x, G + 2.0 + 0.95 * sc, -16.3], "yaw": 0.0, "face": face,
                    "pose": {"lHip": 1.5, "rHip": 1.5, "lKnee": -1.5, "rKnee": -1.5, "waist": 0.0, "lShoulder": [arm + w, 0, 0], "rShoulder": [arm - w, 0, 0], "lElbow": 0.25, "rElbow": 0.25,
                             "neckX": 0.02 + w + 0.27 * up, "neckY": turn * (1 if j else 0.8), "neckZ": (0.06, -0.06)[j]}})
    return out
def cosy(i, tv=None, **o):
    d = dict(DARK, shot="cosy", ambient=0.05, exposure=1.25, glow=0, lantern=0, xli={"0": .55 * flick(i), "1": .55 * flick(i, 2), "4": (1 + .1 * math.sin(i * 1.3)) if tv is not None else 0}, extrasOver=fire_move(i, FIRE), show=FIRE + BULBS + ([SCR[tv]] if tv else []))
    d.update(o); return d
def lit(shot_, i, at, name, pos, target, k=1.0, **o):
    """a dark room, and the sky's light in it"""
    if name: FL[name] = at
    e, col = boom(i, at)
    d = dict(DARK, shot=shot_, ambient=0.03 + 0.05 * e, exposure=1.7, glow=0.15 + 0.4 * e, lantern=0, bg=sky(e, col), burst={"pos": pos, "col": col, "i": 26 * k * e, "r": 60},
             flash={"i": 7.0 * k * e, "pos": pos, "target": target, "angle": 0.85, "color": col})
    d.update(o); return d

# hook / the end card's background: up on our roof, watching the fireworks
RIDGE = 43.2
HK = [[-9, GOLD], [17, RED], [31, BLUE], [44, GOLD], [57, GREEN], [66, RED], [79, GOLD], [92, BLUE]]
def s_hook(i, k):
    FL["hook"] = HK; e, col = boom(i, HK, 10)
    p = [-13.4, RIDGE, 0.0]
    return dict(NIGHT, shot="roof", fog=[400, 2600], snow={"n": 3000, "b": 0.7}, lantern=50, glow=0, cam=cam(lerp([-13, 22.5, -66], [-13, 22.5, -60], ease(k)), [-13, 30.6, 0], 46, i, 0.6), show=[],
                burst={"pos": [-13, 80, -34], "col": col, "i": 250 * e, "r": 170}), him(p, facing(p, [30, 0, 40]) , "Stare", t=1 + i / FPS, Look=[0.0, 0.35])
shot("hook", 105, s_hook)
# card: the living room, dark, their colours through the windows
CK = [[2, BLUE], [20, GOLD], [38, RED], [56, GOLD], [74, GREEN], [92, RED], [108, GOLD]]
def s_card(i, k):
    return lit("dark", i, CK, "card", [-27, 9.5, -27.5], [-24, 2, -8], 0.8, cam=cam(lerp([-15.0, 6.6, -6.4], [-17.4, 6.4, -8.6], ease(k)), [-27.5, 5.2, -24], 62, i), show=[]), None
shot("card", 120, s_card)
# 1. "new year's eve: we counted down from ten."
def s_sofa(i, k):
    return cosy(i, "n10", av=kids(i), cam=cam(lerp([-24.0, 6.6, -26.6], [-24.0, 6.3, -25.2], ease(k)), [-24.0, 5.0, -15.8], 52, i, 0.4)), None
shot("sofa", 36, s_sofa)
def s_ten(i, k):
    return cosy(i, ("n10", "n9", "n8")[min(2, i // 12)], av=kids(i), cam=cam(lerp([-24.0, 8.5, -8.6], [-24.0, 8.4, -10.0], ease(k)), [-24.0, 4.9, -28.4], 44, i, 0.4)), None
shot("ten", 36, s_ten)
# 2. "someone counted with us."
def s_up(i, k):
    u = ease((i - 5) / 9)
    return cosy(i, "n6", av=kids(i, u, 1 if i > 6 else 0), cam=cam(lerp([-24.0, 5.4, -25.0], [-24.0, 5.2, -24.0], ease(k)), [-24.0, 5.3, -15.8], 50, i, 0.4)), None
shot("up", 33, s_up)
# 3. "from upstairs. three. two. one."
def stair(z): return 2.1 + (z + 5.3) / 1.6 * 1.0
def s_top(i, k):                                                                # from the hall below: his light coming down the stairwell
    z = 14.6 - 5.0 * k; p = [-5.0, stair(z), z]
    return dict(DARK, shot="stairs", exposure=1.8, lantern=24, glow=0.2, cam=cam([-3.6, 6.2, -10.4], [-5, 13.0, 8], 50, i)), him(p, 0.0, "Walk", phase=k * 1.3 * TAU, t=i / FPS)
shot("top", 30, s_top)
def s_tread(i, k):
    z = 7.4 - 3.4 * k; p = [-5.0, stair(z), z]
    return dict(DARK, shot="stairs", exposure=1.7, lantern=28, glow=0.0, cam=cam([-3.2, 6.6, -4.2], [-5.0, 8.4, 5.2], 50, i, 0.3)), him(p, 0.0, "Walk", phase=(0.1 + k * 0.9) * TAU, t=i / FPS)
shot("tread", 30, s_tread)
def s_three(i, k):
    return cosy(i, ("n3", "n2", "n1")[min(2, i // 10)], cam=cam(lerp([-24.0, 5.8, -17.4], [-24.0, 5.7, -18.6], k), [-24.0, 5.3, -28.4], 50, i, 0.3)), None
shot("three", 30, s_three)
# 4. "at midnight the lights went out."
def s_year(i, k):
    on = i < 15
    c = cam([-24.0, 5.8, -16.9], [-24.0, 5.3, -28.4], 52, i, 0.3)
    if on: return cosy(i, "year", cam=c), None
    return dict(DARK, shot="dark", ambient=0.02, exposure=1.5, glow=0, lantern=0, cam=c, show=[]), None
shot("year", 30, s_year)
def s_red(i, k):
    return lit("dark", i, [[5, RED], [18, GOLD]], "red", [-24, 9.0, -28.0], [-24, 4.5, -15.5], 1.0, av=kids(i, 0, 2, 1.0 * ease((i - 8) / 8)), cam=cam(lerp([-24.0, 5.8, -25.6], [-24.0, 5.6, -24.8], ease(k)), [-24.0, 5.0, -15.8], 52, i, 0.4), show=[]), None
shot("red", 30, s_red)
# 5. "the fireworks lit up the hall."      6. "he was in every flash."      7. "closer every time."
DOOR, INWARD = [2.0, 9.4, -28.2], [1.6, 1.5, 4]
def hall(i, name, at, c, cr=None, k=1.0, **o): return lit("hall", i, at, name, DOOR, INWARD, 1.25 * k, cam=c, show=[], **o), cr
HC = lambda i, k, z=12.0: cam([1.7, 5.9, z - 1.2 * k], [1.7, 5.2, -24], 54, i, 0.5)
def s_h1(i, k): return hall(i, "h1", [[4, RED]], HC(i, k, 12.0))
shot("h1", 30, s_h1)
def s_h2(i, k): return hall(i, "h2", [[2, BLUE], [15, WHITE]], HC(i, k, 10.8))
shot("h2", 30, s_h2)
def stand(name, at, z, i, k, z0, gait="Stare", x=1.8, **o):
    c = HC(i, k, z0); p = [x, G, z]; e, col = boom(i, at)
    o["_f"] = {"i": 5.5 * e, "pos": [-2.4, 8.6, z + 9.0], "target": [x, 7.4, z], "angle": 0.5, "color": col}     # (and off the ceiling onto him)
    fl = o.pop("_f")
    return hall(i, name, at, c, him(p, facing(p, c["pos"]), gait, t=1 + i / FPS, **o), flash=fl)
shot("h3", 30, lambda i, k: stand("h3", [[4, GOLD]], -24.0, i, k, 9.6))
shot("h4", 30, lambda i, k: stand("h4", [[3, RED], [17, RED]], -13.5, i, k, 9.0))
def s_h5(i, k): return stand("h5", [[3, GREEN]], -4.0, i, k, 9.0, "Bow", K=0.95 * ease((i - 3) / 10))
shot("h5", 25, s_h5)
def s_face(i, k):
    c0 = [1.7, 5.9, 7.8]
    if i < 39:
        at = [[6, WHITE]]                                                       # one more: an empty hall. then nothing at all
        return hall(i, "face", at, cam(c0, lerp([1.7, 5.2, -24], [1.7, 5.4, -20], ease(i / 38)), 54 - 4 * ease(i / 38), i, 0.6), None, 0.8)
    j = i - 39; p = [1.7, G, 3.6]; c = [1.7 + 0.22 * math.sin(i * 2.3), 6.0 + 0.16 * math.sin(i * 1.9), 7.9]
    e, col = boom(j, [[0, GOLD]], 14)
    return dict(DARK, shot="hall", exposure=1.35, lantern=12, glow=0.6, bg=sky(e, col), show=[], burst={"pos": DOOR, "col": col, "i": 26 * e, "r": 60}, cam={"pos": c, "look": [1.7 + 0.2 * math.sin(i * 2.9), 9.75, 3.4], "fov": 58 - 22 * min(1, 0.35 + j / 9), "roll": 0.08 * math.sin(i * 2.1)},
                flash={"i": 1.7, "pos": [0.4, 5.2, 8.2], "target": [1.7, 8.4, 3.6], "angle": 0.6, "color": "#fff0dc"}), \
        him(p, facing(p, c), "Reach", t=1 + i / FPS, Scream=min(1, 0.35 + j * 0.22), Duck=0.55, Look=[0, -0.15])
shot("face", 50, s_face)
RK = [[0, GOLD], [8, RED], [15, BLUE], [22, GOLD]]
def s_run(i, k):
    c = [1.7 + 0.3 * math.sin(i * 1.7), 6.2 + 0.22 * math.sin(i * 2.3), 2.0 + 15.0 * k]
    p = [1.7, G, -13.5 + 18.5 * k]
    return hall(i, "run", RK, {"pos": c, "look": [1.7, 6.2, p[2]], "fov": 60, "roll": 0.06 * math.sin(i * 0.9)}, him(p, facing(p, c), "Chase", phase=k * 4.0 * TAU, t=i / FPS), 0.9, glow=1.0, lantern=10)
shot("run", 30, s_run)
R.write(SHOTS, avatars=AVS)
json.dump(FL, open("flashes.json", "w"))
