# The photo in the present (reel 84): me, asleep, last night, taken from the foot of my bed, and him in it. python3 photo.py -> $REEL_SCRATCH/reel84/photo.png
import json, math, os, subprocess, sys
sys.argv = [sys.argv[0]]
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../tools"))
from xmas import *
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
W = f"{S}/reel84photo"; os.makedirs(W, exist_ok=True); os.chdir(W)
HERE = os.path.dirname(os.path.abspath(__file__)) if os.path.isabs(__file__) else None
JAMIE = {"cache": f"{S}/avcache", "skin": "#9b6a48", "shirt": "398633582", "pants": "398633811", "faces": ["144080495", "7317691"], "hats": ["1103003368"]}
DUVET = [30, 52, 104]
ex({"pos": [-33.95, 19.05, 15.8], "s": [4.9, 1.25, 4.7], "col": DUVET, "rough": 0.95})
ex({"pos": [-36.05, 19.12, 15.8], "s": [0.75, 1.3, 4.76], "col": [196, 202, 214], "rough": 0.95})
for x, y, z, sz in ((-34.3, 19.5, 15.8, [4.6, 1.1, 2.9]), (-32.6, 19.45, 15.8, [3.0, 0.8, 2.2])):
    ex({"shape": "ball", "pos": [x, y, z], "s": sz, "col": DUVET, "rough": 0.95})
cam0 = {"pos": [-27.6, 25.0, 13.8], "look": [-36.4, 20.9, 18.0], "fov": 58, "roll": -0.05}
fr = {"f": 0, "shot": "p", "cam": cam0, "ambient": 0.05, "bg": 0x000000, "exposure": 1.2, "lamps": 0, "creature": True, "lantern": 0, "glow": 0,
      "flash": {"i": 34, "pos": [-27.8, 25.8, 14.0], "target": [-36.4, 20.6, 18.0], "angle": 0.85},
      "av": [{"i": 0, "pos": [-34.95, 18.62, 15.8], "rot": [math.pi / 2, -math.pi / 2, 0], "pose": {"neckY": -0.35, "neckZ": 0.12}, "face": 0}], "hideIdx": []}
# (he's in it, beside the bed, looking at the camera. so who took it?)
P = [-35.2, U, 20.2]
cr = him(P, facing(P, cam0["pos"]), "Bow", t=1.0, K=0.0, Look=[0.0, -0.05]); cr["f"] = 0
json.dump([cr], open("frames_in.json", "w"))
json.dump({"W": 900, "H": 1200, "shots": {"p": {"center": [-30, U + 5, 18], "radius": 24, "lampRadius": 0, "maxLamps": 0, "lights": [], "hide": JUNK + GLOWS + ["Blanket", "Throw"]}}, "frames": [fr],
           "avatars": [{"pos": [0, -200, 0], "yaw": 0, "rbx": JAMIE, "scale": 1.0}], "extras": extras, "fx": {"on": 1}, "neon": 0.5, "props": {"cache": f"{S}/xc"}, "skinCache": f"{S}/mon"}, open("spec.json", "w"))
R_ = "/home/user/Horror"
subprocess.run(["/root/bin/lune", "run", "tools/creature/skin_frames.luau", f"{W}/frames_in.json", f"{W}/creature_frames.json"], cwd=R_, check=True)
subprocess.run(["node", "film2.mjs", f"{S}/map176/st.json", f"{W}/creature_frames.json", f"{W}/spec.json", f"{W}/raw"], cwd=f"{R_}/marketing/reel_source/tools", check=True)
im = Image.open("raw/0000.png").convert("RGB")
im.save("plain.png")
# a cheap print: the closed eyes, the flash's fall-off, grain, a white border, the date in the corner
e = ImageDraw.Draw(im)
for ex_, ey in ((675.5, 730.5), (693.7, 728.7)):
    e.ellipse((ex_ - 6, ey - 5, ex_ + 6, ey + 5), fill=im.getpixel((int(ex_ + 4), int(ey) + 8))); e.arc((ex_ - 5, ey - 4, ex_ + 5, ey + 3), 10, 160, fill=(24, 12, 8), width=2)
A = np.asarray(im, np.float32) / 255; h, w = A.shape[:2]; yy, xx = np.mgrid[0:h, 0:w]
r = np.hypot((xx - w * 0.5) / w, (yy - h * 0.5) / h)
A = np.clip(A * 1.12, 0, 1) ** 0.88 * (1.08 - 0.95 * np.clip(r - 0.28, 0, 1) ** 1.2)[..., None]
A = np.clip(A * [1.05, 1.0, 0.90] + [0.035, 0.03, 0.03], 0, 1) + np.random.default_rng(7).normal(0, 0.022, (h, w, 1))
q = Image.fromarray((np.clip(A, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.8))
from PIL import ImageFont
d = ImageDraw.Draw(q); d.text((w - 330, h - 80), "12 25  3:12", font=ImageFont.truetype("/home/user/Horror/marketing/fonts/DMMono-Regular.ttf", 44), fill=(255, 140, 50))
out = Image.new("RGB", (w + 70, h + 95), (236, 232, 222)); out.paste(q, (35, 35)); out.save("photo.png")
