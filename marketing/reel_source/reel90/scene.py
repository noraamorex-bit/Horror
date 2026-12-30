# Reel 90 — "ROBLOX HORROR GAMES YOU CAN'T PLAY ALONE #16" (30 Dec): somebody keeps sending me photos. An everyday thing turned (the mom's texts
# reel, 115K, is the run's best): a photo from a phone called "Attic", each taken a little closer to me; the only way it can be sent is
# from close by. #2's exact format, look, music and slot lengths, cut fast.
#   hook (105)  the upstairs hall, dark: a camera's flash, nobody; again: a tall man at the far end; again, nearer
#   card (120)  my phone lighting up on my bed
#   72  "night 36: someone sent me a photo."   the phone by my pillow | in my hand: from "Attic"
#   33  "it was our front door."               the photo
#   90  "then our stairs. then my door."       the stairs | my door | my door, from my bed: shut
#   60  "it only works from close by."         the hall from my door: nobody | my own room
#   60  "so i turned it off."                  the switch | the phone, dark
#   60  "tonight one came anyway."             it lights up again | me, asleep
#   75  "the last one was from right now."     me in bed, looking at my phone | I look up: a flash. him, 22.15 s
#   30  "RUN."                                 the hall, his flash going behind me
# python3 photo.py first (the photos and the screens). python3 scene.py [preview]. flashes.json: the flashes' frames (audio.py).
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../tools"))
from xmas import *
R = Reel(); shot = R.shot
PH = f"{S}/reel90photo"
HIDE = JUNK + BIG + GLOWS + ["HallCandle", "HallFlame"]
ROOML = [{"p": [-24, U + 8.5, 28.6], "col": MOON, "b": 3.4, "r": 24, "decay": 1.0}, {"p": [-38.5, U + 8, 12], "col": MOON, "b": 2.2, "r": 18}, {"p": [-14, U + 8, 14], "col": COLD, "b": 1.4, "r": 16}]
HALLL = [{"p": [2, U + 10, 27], "col": MOON, "b": 2.0, "r": 30, "decay": 1.1}, {"p": [2, U + 10, -27], "col": MOON, "b": 2.0, "r": 28, "decay": 1.1}, {"p": [3, U + 9, 2], "col": COLD, "b": 1.6, "r": 26}]
BEDP = [-35.6, U + 4.36, 15.7]                                              # on my duvet
SHOTS = {
    "held": {"center": [-18, U + 5, 20], "radius": 36, "lampRadius": 0, "maxLamps": 0, "door": JDOOR, "lights": ROOML + [{"p": [-33.05, U + 6.05, 16.2], "col": "#b9ccff", "b": 0.10, "r": 1.6}], "hide": HIDE},
    "hall": {"center": [2, U + 5, 0], "radius": 50, "lampRadius": 0, "maxLamps": 0, "door": JDOOR, "lights": HALLL, "hide": HIDE},
    "room": {"center": [-18, U + 5, 20], "radius": 36, "lampRadius": 0, "maxLamps": 0, "door": JDOOR, "lights": ROOML, "hide": HIDE},
    "bed": {"center": [-30, U + 5, 18], "radius": 26, "lampRadius": 0, "maxLamps": 0, "lights": ROOML + [{"p": [BEDP[0], BEDP[1] + 1.3, BEDP[2]], "col": "#a9c2ff", "b": 2.4, "r": 7}], "hide": HIDE},
}
# ---- phones: a body, its screen a hair in front of it (img is drawn on local -Z), a side button; one per screen used
def phone(scr, w, rough=0.25):
    n0 = len(extras); h = w * 2.06
    ex({"pos": [0, -90, 0], "s": [w * 1.05, h * 1.02, w * 0.10], "col": [16, 16, 19], "rough": 0.3})
    ex({"pos": [0, -90, 0], "s": [w, h, 0.002], "col": [255, 255, 255], "img": f"{PH}/scr_{scr}.png", **({"rough": 0.12} if scr == "off" else {"emissive": [255, 255, 255], "ei": 0.62, "rough": 0.5})})
    ex({"pos": [0, -90, 0], "s": [w * 0.03, h * 0.09, w * 0.05], "col": [40, 40, 44], "rough": 0.4})
    return group(n0), w
SK = [214, 160, 122]
def hand_():                                                                # my hand under it: a blocky one, as everybody's here
    n0 = len(extras)
    ex({"pos": [0, -90, 0], "s": [0.17, 0.24, 0.10], "col": SK, "rough": 0.8}); ex({"pos": [0, -90, 0], "s": [0.045, 0.15, 0.05], "col": SK, "rough": 0.8})
    return group(n0)
HAND = hand_()
HW, BW = 0.186, 0.92
INHAND = {n: phone(n, HW) for n in ("s_front", "b_front", "b_stairs", "b_door", "on", "tog", "b_asleep", "b_now", "off")}
ONBED = {n: phone(n, BW) for n in ("off", "s_front", "s_asleep")}
def rotm(yx):                                                               # three's 'YXZ' rotation, columns
    a, b = yx; ca, sa, cb, sb = math.cos(a), math.sin(a), math.cos(b), math.sin(b)
    return lambda v: [ca * v[0] + sa * (sb * v[1] + cb * v[2]), cb * v[1] - sb * v[2], -sa * v[0] + ca * (sb * v[1] + cb * v[2])]
def place(ph, pos, yx):
    ids, w = ph; M = rotm(yx); h = w * 2.06; o = {}
    for e, v in zip(ids, ([0, 0, w * 0.052], [0, 0, 0], [-w * 0.53, h * 0.18, w * 0.05])):
        q = M(v); o[str(e)] = {"pos": add(pos, q), "rot": [yx[1], yx[0], 0]}
    return o
def held(fr, name, i, up=0.0, dist=0.62, fov=50, dx=0.0, zoom=0.0):
    """in my hand, in front of whatever the camera sees (its middle a little over the frame's: the caption's under it)"""
    c = fr["cam"]; d = [c["look"][j] - c["pos"][j] for j in range(3)]; n = math.sqrt(sum(x * x for x in d)); d = [x / n for x in d]
    a = math.atan2(-d[0], -d[2]); b = math.asin(d[1])
    M = rotm((a, b)); D = dist - zoom
    at = add(c["pos"], M([dx + 0.004 * math.sin(i * 0.13), 0.045 + up + 0.004 * math.sin(i * 0.19 + 1), -D]))
    yx = (a + math.pi + 0.05 * math.sin(i * 0.09), -b + 0.10)
    fr["extrasOver"] = place(INHAND[name], at, yx); fr["show"] = list(fr.get("show", [])) + INHAND[name][0] + HAND
    for e, v in zip(HAND, ([0.0, -0.225, -D - 0.115], [0.118, -0.13, -D - 0.03])): fr["extrasOver"][str(e)] = {"pos": add(c["pos"], M([v[0] + dx, v[1] + up, v[2]])), "rot": [b, a, 0]}
    return fr
def lying(fr, name, jig=0.0):
    fr["extrasOver"] = place(ONBED[name], [BEDP[0] + jig, BEDP[1], BEDP[2]], (-math.pi / 2 + 0.22, math.pi / 2)); fr["show"] = ONBED[name][0]; return fr
FL = {}                                                                     # shot -> [(frame, him?)] of the flashes
def pop(i, at): return max([0.0] + [(1.0 if i == a else 0.75 if i == a + 1 else 0.28 if i == a + 2 else 0.08 if i == a + 3 else 0.0) for a in at])
def flash(fr, amt, pos, tgt, i=90, ang=1.0, r=60):
    if amt > 0:
        fr["burst"] = {"pos": pos, "col": "#eef3ff", "i": i * amt, "r": r}
    return fr
ROOM = lambda c, **o: dict(dict(DARK, shot="room", exposure=1.9, lantern=0, glow=0, door=0, cam=c), **o)

# hook: the hall; a flash, and nobody; a flash, and somebody; a flash, nearer
def s_hook(i, k):
    at = [3, 36, 76]; FL["hook"] = at
    c = cam(lerp([2.4, U + 6.0, -24.5], [2.3, U + 5.9, -21.5], ease(k)), [1.9, U - 1.6, 6], 62, i)
    him_ = None
    if i >= 36: p = [1.8, U, 17.0] if i < 76 else [1.6, U, 3.5]; him_ = him(p, facing(p, c["pos"]), "Reach" if i < 76 else "Bow", t=1.0, **({} if i < 76 else {"K": 0.18, "Look": [0, 0.1]}))
    p = [1.0, U + 7.2, 24.0] if i < 36 else [1.0, U + 7.4, 13.5] if i < 76 else [1.2, U + 7.0, -4.0]
    return flash(dict(DARK, shot="hall", exposure=1.75, lantern=0, glow=0.9, cam=c), pop(i, at), p, None, 50 if i < 76 else 38), him_
shot("hook", 105, s_hook)
# card (and the end card): my phone on my bed; it lights up
def onbed(i, name, a, b, fov, k, jig=0.0, lit=1.0): return lying(dict(DARK, shot="bed", exposure=1.9, lantern=0, glow=0, xli={"3": lit * (1 if name != "off" else 0)}, cam=cam(lerp(a, b, ease(k)), [BEDP[0], BEDP[1] + 0.1, BEDP[2]], fov, i, 0.35)), name, jig)
def s_card(i, k): return onbed(i, "s_front", [-31.6, U + 8.4, 17.6], [-32.4, U + 7.8, 17.2], 46, k), None
shot("card", 120, s_card)
# 1. "night 36: someone sent me a photo."
buzz = lambda i, a: 0.02 * math.sin(i * 2.6) if a <= i < a + 9 else 0.0
def s_lit(i, k): return onbed(i, "off" if i < 7 else "s_front", [-32.4, U + 6.9, 16.6], [-32.8, U + 6.6, 16.4], 44, k, buzz(i, 7)), None
shot("lit", 36, s_lit)
INBED = lambda i, look=(-8, U + 4.0, 23.0), fov=50: cam([-33.6, U + 6.4, 15.9], list(look), fov, i, 0.25)
def s_from(i, k): return held(ROOM(INBED(i), shot="held"), "s_front", i, up=-0.03 * (1 - ease(i / 9)), zoom=0.05 * k), None
shot("from", 36, s_from)
# 2. "it was our front door."
def s_front(i, k): return held(ROOM(INBED(i), shot="held"), "b_front", i, zoom=0.05 + 0.13 * ease(k), up=0.0), None
shot("front", 33, s_front)
# 3. "then our stairs. then my door."
def s_stairs(i, k): return held(ROOM(INBED(i), shot="held"), "b_stairs", i, zoom=0.05 + 0.10 * ease(k)), None
shot("stairs", 30, s_stairs)
def s_door(i, k): return held(ROOM(INBED(i), shot="held"), "b_door", i, zoom=0.05 + 0.10 * ease(k)), None
shot("door", 30, s_door)
def s_real(i, k): return ROOM(cam(lerp([-29.6, U + 5.6, 17.4], [-26.4, U + 5.4, 18.4], ease(k)), [-8, U + 4.2, 23.8], 46, i, 0.5), exposure=4.2), None
shot("real", 30, s_real)
# 4. "it only works from close by."
def s_empty(i, k): return dict(DARK, shot="hall", exposure=4.0, lantern=0, glow=0, door=-1.6, cam=cam(lerp([-5.6, U + 5.7, 24.4], [-4.6, U + 5.7, 23.6], ease(k)), [3.4, U + 4.9, -8], 60, i, 0.7)), None
shot("empty", 30, s_empty)
def s_mine(i, k): return ROOM(cam([-32.4, U + 6.0, 16.4], lerp([-15, U + 4.8, 27.6], [-10.4, U + 4.8, 15.0], ease(k)), 60, i, 0.5), exposure=3.8), None
shot("mine", 30, s_mine)
# 5. "so i turned it off."
def s_off(i, k): return held(ROOM(INBED(i), shot="held"), "on" if i < 11 else "tog", i, zoom=0.06 + 0.05 * k), None
shot("off", 30, s_off)
def s_dark(i, k): return onbed(i, "off", [-32.0, U + 7.4, 17.0], [-32.4, U + 7.1, 16.8], 46, k), None
shot("dark", 30, s_dark)
# 6. "tonight one came anyway."
def s_again(i, k): return onbed(i, "off" if i < 8 else "s_asleep", [-32.4, U + 6.7, 16.5], [-33.0, U + 6.3, 16.3], 44, k, buzz(i, 8)), None
shot("again", 30, s_again)
def s_asleep(i, k): return held(ROOM(INBED(i), shot="held"), "b_asleep", i, zoom=0.05 + 0.13 * ease(k)), None
shot("asleep", 30, s_asleep)
# 7. "the last one was from right now." his face on frame 39 of the second shot (slot frame 64, 22.15 s)
def s_now(i, k): return held(ROOM(INBED(i, (-14, U + 5.2, 22.4)), shot="held"), "b_now", i, zoom=0.05 + 0.13 * ease(k)), None
shot("now", 25, s_now)
def s_look(i, k):
    at = [15, 39]; FL["look"] = at; c0 = [-33.6, U + 6.4, 15.9]; far = [-14.0, U + 5.6, 22.6]
    if i < 39:
        fr = ROOM(cam(c0, far, 50, i, 0.4), exposure=3.6)
        if i < 14: held(fr, "b_now", i, zoom=0.18, up=-0.52 * ease((i - 1) / 11)); return fr, None
        # the flash, from the dark by my door; and what it was held by
        p = [-13.2, U, 22.4]
        fr = flash(fr, pop(i, at), [-15.6, U + 7.2, 22.0], None, 46); fr["glow"] = 0.35
        return fr, him(p, facing(p, c0), "Stare", t=1 + i / FPS, Look=[0, -0.1])
    j = i - 39; c = [-33.6 + 0.12 * math.sin(i * 1.7), U + 6.0 + 0.16 * math.sin(i * 1.9), 15.9 + 0.22 * math.sin(i * 2.3)]; p = [-29.2, U, 16.4]
    fr = ROOM({"pos": c, "look": [-29.6, U + 8.85, 16.4 + 0.2 * math.sin(i * 2.9)], "fov": 58 - 22 * min(1, 0.35 + j / 9), "roll": 0.08 * math.sin(i * 2.1)}, exposure=1.35, lantern=12, glow=0.6,
              flash={"i": 1.7 + 3.4 * pop(i, at), "pos": [-34.0, U + 4.6, 17.2], "target": [-29.2, U + 7.4, 16.4], "angle": 0.6})
    return fr, him(p, facing(p, c), "Reach", t=1 + i / FPS, Scream=min(1, 0.35 + j * 0.22), Duck=0.55, Look=[0, -0.15])
shot("look", 50, s_look)
def s_run(i, k):
    at = [3, 14, 24]; FL["run"] = at
    c = [1.7 + 0.3 * math.sin(i * 1.7), U + 5.4 + 0.22 * math.sin(i * 2.3), 9.0 - 17.0 * k]
    p = [1.7, U, 23.5 - 20.0 * k]
    fr = dict(DARK, shot="hall", exposure=1.9, lantern=9, glow=1.2, cam={"pos": c, "look": [1.7, U + 5.4, p[2]], "fov": 60, "roll": 0.06 * math.sin(i * 0.9)})
    return flash(fr, pop(i, at), [2.6, U + 7.4, p[2] - 4.0], None, 34), him(p, facing(p, c), "Chase", phase=k * 4.0 * TAU, t=i / FPS)
shot("run", 30, s_run)
R.write(SHOTS)
json.dump(FL, open("flashes.json", "w"))
