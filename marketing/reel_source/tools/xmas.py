# (reels 83, 84) shared by the Christmas reels' scene.py: the shot machinery and the winter house's lights and props.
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
def cam(p, look, fov, i=0, h=0.5, roll=0.0): return {"pos": add(p, hand(i, h)), "look": look, "fov": fov, "roll": roll}
def flick(i, ph=0.0): return 1 + 0.09 * math.sin(i * 0.9 + ph) + 0.08 * math.sin(i * 2.3 + ph * 2)
FLAME, WARM, PALE, COLD, MOON = "#ff9c48", "#ffb766", "#93a6d6", "#4a5f92", "#6f86c4"
JUNK = ["Cord", "CordHandle", "CandyWrap", "CandyBody", "MailFlag", "MailTop", "MailBody", "MailArm", "MailPost"]
# (the house's own small lights, for the shots with the power out)
GLOWS = ["Bulb", "SconceBulb", "LampBulb", "PendantBulb", "TreeBulb", "TreeStar", "FairyBulb", "EaveBulb", "PorchBulb", "CableBoxLED", "ConsoleLED", "StringBulb", "PorchLamp"]
BIG = ["BoxSide", "BoxInside", "BoxRibbon", "BoxTag", "LidPart", "WordsBoxTag"]
EATEN = ["Cookie", "Chip", "Milk", "Carrot", "CarrotTop"]
extras = []
def ex(e): extras.append(e); return len(extras) - 1
def group(n0): return list(range(n0, len(extras)))
def tree_bulbs(ei=0.8):
    n0 = len(extras)
    for j in range(46):
        t, a = j / 46, j * 2.4; r = 2.1 * (1 - t) + 0.16
        col = ([255, 84, 66], [90, 230, 120], [255, 205, 96], [110, 160, 255])[j % 4]
        ex({"shape": "ball", "pos": [-11.35 + math.cos(a) * r, G + 1.7 + 6.3 * t, -11.7 + math.sin(a) * r], "s": [0.15] * 3, "col": col, "emissive": col, "ei": ei})
    return group(n0)
FIREP = [(-12.0, 1.9, 0.62), (-11.2, 1.3, 0.46), (-12.8, 1.45, 0.5), (-11.6, 1.6, 0.4), (-12.45, 1.65, 0.42)]
def fire():
    """flames in the living room's grate"""
    n0 = len(extras)
    for z, h, w in FIREP:
        ex({"shape": "ball", "pos": [-38.15, G + 1.35 + h / 2, z], "s": [w * 0.8, h, w], "col": [255, 120, 30], "emissive": [255, 96, 22], "ei": 1.5})
        ex({"shape": "ball", "pos": [-38.0, G + 1.25 + h * 0.3, z], "s": [w * 0.6, h * 0.6, w * 0.62], "col": [255, 220, 140], "emissive": [255, 190, 90], "ei": 1.6})
    for z in (-12.7, -12.0, -11.3): ex({"shape": "cyl", "pos": [-38.2, G + 1.25, z], "s": [0.42, 1.6, 0.42], "rot": [1.45, 0.25, 0], "col": [52, 34, 24], "emissive": [255, 60, 10], "ei": 0.25})
    return group(n0)
def fire_move(i, ids):
    o = {}
    for j, (z, h, w) in enumerate(FIREP):
        for q in (0, 1):
            e = ids[j * 2 + q]; p = extras[e]["pos"]
            o[str(e)] = {"pos": [p[0], p[1] + 0.12 * math.sin(i * 0.9 + j * 2 + q), p[2] + 0.05 * math.sin(i * 0.6 + j)], "rot": [0.16 * math.sin(i * 0.7 + j * 1.7), 0, 0]}
    return o
FIREL = [{"p": [-35.6, G + 2.6, -12], "col": "#ff8238", "b": 7.5, "r": 26, "decay": 1.1, "sh": 1}, {"p": [-31, G + 9.0, -12], "col": "#ffb27a", "b": 1.4, "r": 20}]
TREEL = [{"p": [-13.8, G + 5.2, -12.4], "col": "#ffbe7a", "b": 5.0, "r": 20, "decay": 1.1}, {"p": [-13.2, G + 2.0, -10.6], "col": "#ff7a5a", "b": 1.6, "r": 9}]
WINL = [{"p": [-34, G + 8, -27], "col": PALE, "b": 3.5, "r": 34, "decay": 0.9}, {"p": [-15, G + 9, -26], "col": PALE, "b": 2.6, "r": 26, "decay": 0.9}]
MOONS = [{"p": [-14, 26, -66], "col": PALE, "b": 7.0, "r": 90, "decay": 0.8}, {"p": [44, 24, -62], "col": PALE, "b": 5.0, "r": 80, "decay": 0.8}]
NIGHT = {"ambient": 0.10, "bg": 0x0c1322, "fog": [50, 190], "exposure": 1.7, "snow": {"n": 4200, "b": 0.8}}
DARK = {"ambient": 0.07, "bg": 0x04060a, "lamps": 0, "glow": 0.3, "lantern": 26, "exposure": 1.6}
JDOOR = {"near": [-8.0, U + 4.7, 24.0], "r": 3.2, "names": ["Panel", "Inset", "Knob"], "hinge": [-8.0, 0, 21.57], "axis": "y"}
# the big present: the middle of its floor, its front, its lid's hinge (World/Frost bigPresent, WinterService BOX_AT)
BOX = [-13.0, G, -5.6]
_f = [-24.0 + 13.0, -9.5 + 5.6]; _n = math.hypot(*_f); BF = [_f[0] / _n, 0, _f[1] / _n]; BR = [-BF[2], 0, BF[0]]
def box_at(r, y, fwd): return [BOX[0] + BR[0] * r + BF[0] * fwd, G + y, BOX[2] + BR[2] * r + BF[2] * fwd]
LIDRIG = {"near": [BOX[0], G + 4.8, BOX[2]], "r": 6, "names": ["LidPart"], "hinge": box_at(0, 4.14, -2.27), "axis": BR}
class Reel:
    def __init__(self): self.frames, self.crs, self.shots, self.f, self.hidden = [], [], [], 0, lambda fr: []
    def shot(self, name, n, fn):
        self.shots.append({"name": name, "start": self.f, "n": n})
        dense = dict((d.split(":")[0], d.split(":")[1:]) for d in os.environ.get("DENSE", "").split(",") if d)
        if name in dense: a = dense[name]; idx = list(range(int(a[1]) if len(a) > 1 else 0, n, int(a[0]) if a else 8))
        elif dense: idx = []
        else: idx = [0, n // 2, n - 1]
        for i in (idx if PREVIEW else range(n)):
            fr, cr = fn(i, i / max(1, n - 1))
            fr["f"] = self.f + i; fr["creature"] = cr is not None
            show = set(fr.pop("show", ()))
            fr["hideIdx"] = sorted(set(range(len(extras))) - show)
            self.frames.append(fr)
            if cr: cr["f"] = self.f + i; self.crs.append(cr)
        self.f += n
    def write(self, SHOTS, **more):
        W, H = (360, 640) if PREVIEW else (1080, 1920)
        json.dump(self.crs, open("frames_in.json", "w"))
        json.dump(dict({"W": W, "H": H, "shots": SHOTS, "frames": self.frames, "avatars": [], "extras": extras, "fx": {"on": 1}, "neon": 0.9,
                        "props": {"cache": f"{S}/xc"}, "skinCache": f"{S}/mon"}, **more), open("spec.json", "w"))
        json.dump(self.shots, open("shots.json", "w"))
        print("ok", self.f, "frames", round(self.f / FPS, 2), "s")
