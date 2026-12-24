# The family photo (reel 87): the four of us on the sofa, and behind us, through the arch, a dark dining room. Five prints: who's in it changes.
# python3 photo.py [preview] -> $REEL_SCRATCH/reel87photo/p<n>.png: 0 him in the arch, 1 closer, 2 at the sofa, his hand on Lily, 3 without him, 4-9 = 3 with
# his reflection coming up in the glass.
import json, math, os, subprocess, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../tools"))
from xmas import *
import numpy as np
from PIL import Image, ImageFilter
W = f"{S}/reel87photo"; os.makedirs(W, exist_ok=True); os.chdir(W)
C = f"{S}/avcache"
def av(sc, sk, sh, pa, face, hat): return {"pos": [0, -200, 0], "yaw": 0, "scale": sc, "rbx": {"cache": C, "skin": sk, "shirt": sh, "pants": pa, "faces": [face], "hats": [hat]}}
FAM = [av(1.2, "#d6a07a", "398635080", "382538502", "144080495", "376548738"), av(1.12, "#d6a07a", "398634294", "382538502", "144080495", "16630147"),
       av(1.0, "#d6a07a", "398633582", "398633811", "144080495", "1103003368"), av(0.84, "#d6a07a", "382537700", "382537568", "144080495", "376526888")]
XS = [-20.9, -27.2, -22.9, -25.1]                                             # dad, mom, jamie, lily (the camera looks along +z: its right is -x)
def family():
    out = []
    for j, a in enumerate(FAM):
        kid = j > 1; z = -16.3 if kid else -16.0
        out.append({"i": j, "pos": [XS[j], G + 2.0 + 0.95 * a["scale"], z], "yaw": 0.0, "face": 0,
                    "pose": {"lHip": 1.5, "rHip": 1.5, "lKnee": -1.5, "rKnee": -1.5, "waist": 0.0, "lShoulder": [0.1, 0, 0], "rShoulder": [0.1, 0, 0], "lElbow": 0.2, "rElbow": 0.2,
                             "neckX": 0.0, "neckY": 0.0, "neckZ": (0.06, -0.07, 0.05, -0.05)[j]}})
    return out
CAM = {"pos": [-24.0, 6.9, -27.4], "look": [-24.0, 6.7, -12.0], "fov": 52, "roll": 0.0}
HERE = [([-25.7, G, 3.6], "Stare", {}), ([-24.6, G, -6.5], "Stare", {}), ([-25.5, G, -12.6], "Bow", {"K": 0.25, "Look": [0.0, 0.1]}), (None, None, None)]
fr, cr = [], []
for f, (p, g, o) in enumerate(HERE):
    lit = [15, 15, 12, 15][f]
    fr.append({"f": f, "shot": "p", "cam": CAM, "ambient": 0.12, "bg": 0x05060a, "exposure": 1.0, "lamps": 1, "xl": 1, "creature": p is not None, "lantern": 0, "glow": [2.6, 1.0, 0, 0][f],
               "flash": {"i": lit, "pos": [-23.4, 7.9, -27.4], "target": [-24, 4.6, -14], "angle": 0.62}, "av": family(), "hideIdx": []})
    if p: h = him(p, facing(p, CAM["pos"]), g, t=1.0, **o); h["f"] = f; cr.append(h)
# 4: his reflection: the hall behind me, seen from the wall
RC = {"pos": [2.0, U + 6.6, 28.9], "look": [2.0, U + 6.9, 18.0], "fov": 50, "roll": 0.0}
fr.append({"f": 4, "shot": "r", "cam": RC, "ambient": 0.03, "bg": 0, "exposure": 1.6, "lamps": 0, "creature": True, "lantern": 16, "glow": 1.4, "flash": {"i": 5, "pos": [4.6, U + 8, 25], "target": [1.2, U + 8, 18.5], "angle": 0.5}, "hideIdx": []})
RP = [1.0, U, 18.6]; h = him(RP, facing(RP, RC["pos"]), "Stare", t=1.0, Look=[0.0, 0.05]); h["f"] = 4; cr.append(h)
json.dump(cr, open("frames_in.json", "w"))
PV = "preview" in sys.argv
json.dump({"W": 420 if PV else 1050, "H": 560 if PV else 1400, "shots": {"p": {"center": [-24, 6, -14], "radius": 30, "lampRadius": 30, "maxLamps": 4, "shadowLamps": 1, "lights": [], "hide": JUNK + ["Mug", "Remote"]},
           "r": {"center": [2, U + 5, 18], "radius": 40, "lampRadius": 0, "maxLamps": 0, "lights": [], "hide": JUNK + GLOWS}}, "frames": fr,
           "avatars": FAM, "extras": [], "fx": {"on": 1}, "neon": 0.5, "props": {"cache": f"{S}/xc"}, "skinCache": f"{S}/mon"}, open("spec.json", "w"))
R_ = "/home/user/Horror"
subprocess.run(["/root/bin/lune", "run", "tools/creature/skin_frames.luau", f"{W}/frames_in.json", f"{W}/creature_frames.json"], cwd=R_, check=True)
subprocess.run(["node", "film2.mjs", f"{S}/reel86/st_a.json", f"{W}/creature_frames.json", f"{W}/spec.json", f"{W}/raw"], cwd=f"{R_}/marketing/reel_source/tools", check=True)
def print_(n):
    A = np.asarray(Image.open(f"raw/{n:04d}.png").convert("RGB"), np.float32) / 255; h, w = A.shape[:2]; yy, xx = np.mgrid[0:h, 0:w]
    r = np.hypot((xx - w * .5) / w, (yy - h * .5) / h)
    A = np.clip(A * 1.1, 0, 1) ** .9 * (1.05 - .7 * np.clip(r - .3, 0, 1) ** 1.2)[..., None]
    return np.clip(A * [1.06, 1.0, .88] + [.03, .024, .02], 0, 1)
P = [print_(n) for n in range(5)]
save = lambda a, n: Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.6)).save(f"p{n}.png")
for n in range(4): save(P[n], n)
Image.open("raw/0004.png").save("refl.png")
if True:                                                                      # (him behind me, mirrored, coming up in the glass)
    h, w = P[3].shape[:2]
    q = np.asarray(Image.open("refl.png").convert("RGB").resize((w, h), Image.LANCZOS).transpose(Image.FLIP_LEFT_RIGHT).filter(ImageFilter.GaussianBlur(1.6)), np.float32) / 255
    for j in range(6):
        k = ease((j + 1) / 6); save(1 - (1 - P[3] * (1 - .45 * k)) * (1 - q * .95 * k), 4 + j)
# burning: the edges gone black and brown
h, w = P[1].shape[:2]; yy, xx = np.mgrid[0:h, 0:w]; e = np.minimum(np.minimum(xx, w - xx) / w, np.minimum(yy, h - yy) / h) + .03 * np.sin(xx / w * 31) + .025 * np.sin(yy / h * 27 + 2) + .02 * np.sin((xx + yy) / w * 53)
b = np.clip((e - .06) / .12, 0, 1)[..., None]; save(P[1] * b ** np.array([.8, 1.3, 1.9]), 10)
print("ok")
