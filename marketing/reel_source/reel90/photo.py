# The photos somebody sends me (reel 90), all taken in our house at night with a phone's flash: 0 our front door, 1 the stairs, 2 my
# door, 3 me asleep, 4 me right now, in bed, looking at my phone. Then the screens they arrive on (PIL): scr_<name>.png.
# python3 photo.py [preview|screens] -> $REEL_SCRATCH/reel90photo
import json, math, os, subprocess, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../tools"))
from xmas import *
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
W = f"{S}/reel90photo"; os.makedirs(W, exist_ok=True); os.chdir(W)
F = "/home/user/Horror/marketing/fonts/"
JAMIE = {"cache": f"{S}/avcache", "skin": "#d6a07a", "shirt": "398633582", "pants": "398633811", "faces": ["144080495", "7074932"], "hats": ["1103003368"]}
DUVET = [30, 52, 104]
ex({"pos": [-33.95, 19.05, 15.8], "s": [4.9, 1.25, 4.7], "col": DUVET, "rough": 0.95})
ex({"pos": [-36.05, 19.12, 15.8], "s": [0.75, 1.3, 4.76], "col": [196, 202, 214], "rough": 0.95})
for x, y, z, sz in ((-34.3, 19.5, 15.8, [4.6, 1.1, 2.9]), (-32.6, 19.45, 15.8, [3.0, 0.8, 2.2])): ex({"shape": "ball", "pos": [x, y, z], "s": sz, "col": DUVET, "rough": 0.95})
ASLEEP = group(0)
n0 = len(extras)
ex({"pos": [-34.0, 19.0, 15.8], "s": [6.4, 0.7, 4.7], "col": DUVET, "rough": 0.95})
ex({"shape": "ball", "pos": [-33.6, 19.3, 15.8], "s": [5.2, 1.0, 3.2], "col": DUVET, "rough": 0.95})
ex({"pos": [-34.72, 20.75, 15.8], "s": [0.05, 0.62, 0.32], "rot": [0, 0, -0.35], "col": [14, 14, 16]})
ex({"pos": [-34.755, 20.75, 15.8], "s": [0.02, 0.56, 0.27], "rot": [0, 0, -0.35], "col": [200, 215, 255], "emissive": [170, 195, 255], "ei": 1.4})
NOW = group(n0)
def ph(shot, c, look, fov, i, roll=0.0, side=0.35, tgt=None, ang=0.75, **o):
    return dict({"shot": shot, "cam": {"pos": c, "look": look, "fov": fov, "roll": roll}, "ambient": 0.05, "bg": 0x020306, "exposure": 1.2, "lamps": 0, "creature": False, "lantern": 0, "glow": 0,
                 "flash": {"i": i, "pos": [c[0], c[1] + side, c[2]], "target": tgt or look, "angle": ang}, "show": []}, **o)
FR = [ph("out", [-0.4, 6.2, -44.5], [1.9, 6.0, -30], 56, 60, 0.05, snow={"n": 2600, "b": 0.9}),
      ph("down", [2.4, G + 6.0, -17.5], [1.2, G + 8.6, 6], 62, 60, -0.05),
      ph("up", [3.4, U + 5.6, 15.8], [-7.6, U + 4.3, 24.2], 54, 34, 0.05),
      ph("room", [-30.4, 27.0, 14.2], [-36.6, 19.4, 16.2], 50, 26, -0.07, show=ASLEEP,
         av=[{"i": 0, "pos": [-34.95, 18.62, 15.8], "rot": [math.pi / 2, -math.pi / 2, 0], "pose": {"neckY": -0.35, "neckZ": 0.12}, "face": 0}]),
      ph("room", [-20.6, U + 8.2, 21.4], [-36.6, U + 4.8, 15.8], 38, 60, 0.06, show=NOW,
         av=[{"i": 0, "pos": [-36.7, 19.95, 15.8], "yaw": -math.pi / 2, "face": 1,
              "pose": {"lHip": 1.5, "rHip": 1.5, "lKnee": 0, "rKnee": 0, "waist": 0.0, "lShoulder": [0.95, 0, 0.1], "rShoulder": [0.95, 0, -0.1], "lElbow": 0.5, "rElbow": 0.5, "neckX": -0.28, "neckY": 0.0, "neckZ": 0.0}}])]
for f, fr in enumerate(FR):
    fr["f"] = f; sh = set(fr.pop("show")); fr["hideIdx"] = [i for i in range(len(extras)) if i not in sh]
    if "av" not in fr: fr["av"] = []
PV = "preview" in sys.argv
R_ = "/home/user/Horror"
if "screens" not in sys.argv:
    json.dump([], open("frames_in.json", "w"))
    H_ = JUNK + GLOWS + ["Blanket", "Throw"]
    json.dump({"W": 420 if PV else 1050, "H": 560 if PV else 1400,
               "shots": {"out": {"center": [2, 6, -36], "radius": 40, "lampRadius": 0, "maxLamps": 0, "lights": [], "hide": JUNK},
                         "down": {"center": [2, 6, -6], "radius": 40, "lampRadius": 0, "maxLamps": 0, "lights": [], "hide": H_ + ["HallFlame"]},
                         "up": {"center": [-2, U + 5, 20], "radius": 34, "lampRadius": 0, "maxLamps": 0, "lights": [], "hide": H_ + ["HallFlame"]},
                         "room": {"center": [-28, U + 5, 18], "radius": 26, "lampRadius": 0, "maxLamps": 0, "lights": [{"p": [-35.4, 21.3, 15.8], "col": "#bcd0ff", "b": 1.2, "r": 5}], "hide": H_}},
               "frames": FR, "avatars": [{"pos": [0, -200, 0], "yaw": 0, "rbx": JAMIE, "scale": 1.0}], "extras": extras, "fx": {"on": 1}, "neon": 0.5, "props": {"cache": f"{S}/xc"}, "skinCache": f"{S}/mon"}, open("spec.json", "w"))
    subprocess.run(["/root/bin/lune", "run", "tools/creature/skin_frames.luau", f"{W}/frames_in.json", f"{W}/creature_frames.json"], cwd=R_)
    subprocess.run(["node", "film2.mjs", f"{S}/reel86/st_a.json", f"{W}/creature_frames.json", f"{W}/spec.json", f"{W}/raw"], cwd=f"{R_}/marketing/reel_source/tools", check=True)
def snap(n):
    """a phone's flash photo: the middle burnt, the edges falling into the dark, grain"""
    im = Image.open(f"raw/{n:04d}.png").convert("RGB")
    if n == 3 and im.width > 1000:                                          # asleep: his eyes shut
        e = ImageDraw.Draw(im)
        for x, y in ((588, 621), (613.5, 621)): e.ellipse((x - 9, y - 10, x + 9, y + 10), fill=im.getpixel((int(x), int(y) + 15))); e.arc((x - 7, y - 6, x + 7, y + 6), 15, 175, fill=(24, 14, 10), width=3)
    A = np.asarray(im, np.float32) / 255; h, w = A.shape[:2]; yy, xx = np.mgrid[0:h, 0:w]
    r = np.hypot((xx - w * .5) / w, (yy - h * .5) / h)
    A = np.clip(A * 1.15, 0, 1) ** .85 * (1.1 - 1.15 * np.clip(r - .26, 0, 1) ** 1.15)[..., None]
    A = np.clip(A * [1.0, 1.0, 1.04] + .012, 0, 1) + np.random.default_rng(n).normal(0, .018, (h, w, 1))
    im = Image.fromarray((np.clip(A, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.7)); im.save(f"p{n}.png"); return im
P = [snap(n) for n in range(5)]
# ---- the screens (1000 x 2060)
SW, SH = 1000, 2060
def font(n, s): return ImageFont.truetype(F + n, s)
def screen(name, photo=None, sheet=True, big=False, off=False, clock="3:12", toggle=None):
    im = Image.new("RGB", (SW, SH), (0, 0, 0)); d = ImageDraw.Draw(im)
    if not off:
        # the wallpaper: a dim blue night
        g = np.linspace(0, 1, SH)[:, None, None] * np.array([10, 16, 40]) + (1 - np.linspace(0, 1, SH)[:, None, None]) * np.array([30, 42, 86])
        im.paste(Image.fromarray(np.broadcast_to(g, (SH, SW, 3)).astype(np.uint8)))
        d = ImageDraw.Draw(im)
        if big:
            p = photo.resize((SW, int(SW * photo.height / photo.width)), Image.LANCZOS); im.paste((0, 0, 0), (0, 0, SW, SH)); im.paste(p, (0, 300))
            d.text((SW / 2, 205), "Yesterday  3:12 AM" if clock == "y" else "Today  " + clock + " AM", font=font("WorkSans-Bold.ttf", 46), fill=(235, 235, 235), anchor="mm")
        elif toggle is not None:
            im.paste((14, 14, 18), (0, 0, SW, SH)); d.text((70, 250), "Sharing", font=font("WorkSans-Bold.ttf", 92), fill=(245, 245, 245), anchor="lm")
            d.rounded_rectangle((50, 380, SW - 50, 640), 46, fill=(38, 38, 44)); d.text((100, 510), "Receive photos", font=font("WorkSans-Bold.ttf", 60), fill=(245, 245, 245), anchor="lm")
            x = 700; d.rounded_rectangle((x, 440, x + 200, 580), 70, fill=(48, 200, 90) if toggle else (110, 110, 118)); cx = x + (130 if toggle else 70); d.ellipse((cx - 60, 450, cx + 60, 570), fill=(255, 255, 255))
            d.text((100, 730), "On" if toggle else "Off. Nobody can send you\nanything.", font=font("Outfit-Regular.ttf", 50), fill=(150, 150, 158))
        else:
            d.text((SW / 2, 330), clock, font=font("WorkSans-Bold.ttf", 250), fill=(240, 240, 248), anchor="mm")
        if sheet and not big and toggle is None:
            y0 = 560; d.rounded_rectangle((60, y0, SW - 60, y0 + 1130), 70, fill=(236, 236, 240))
            d.text((SW / 2, y0 + 80), "New photo", font=font("WorkSans-Bold.ttf", 62), fill=(20, 20, 24), anchor="mm")
            d.text((SW / 2, y0 + 158), "from \u201cAttic\u201d", font=font("Outfit-Regular.ttf", 56), fill=(70, 70, 78), anchor="mm")
            p = photo.crop((0, 90, photo.width, photo.height - 90)) if photo.height > 1000 else photo; pw = 600; p = p.resize((pw, 700), Image.LANCZOS); im.paste(p, (SW // 2 - pw // 2, y0 + 220))
            d.line((60, y0 + 970, SW - 60, y0 + 970), fill=(200, 200, 206), width=3); d.line((SW / 2, y0 + 970, SW / 2, y0 + 1130), fill=(200, 200, 206), width=3)
            for x, t in ((280, "Decline"), (720, "Accept")): d.text((x, y0 + 1050), t, font=font("WorkSans-Bold.ttf", 60), fill=(0, 110, 255), anchor="mm")
    # its rounded corners, its camera
    m = Image.new("L", (SW, SH), 0); ImageDraw.Draw(m).rounded_rectangle((0, 0, SW - 1, SH - 1), 130, fill=255)
    out = Image.new("RGB", (SW, SH), (6, 6, 8)); out.paste(im, (0, 0), m); ImageDraw.Draw(out).rounded_rectangle((370, 40, 630, 110), 35, fill=(0, 0, 0))
    out.save(f"scr_{name}.png")
screen("off", off=True)
for j, nm in enumerate(("front", "stairs", "door", "asleep", "now")): screen("s_" + nm, P[j]); screen("b_" + nm, P[j], big=True)
screen("on", toggle=True); screen("tog", toggle=False)
c = Image.new("RGB", (5 * 300, 400)); [c.paste(p.resize((300, 400)), (j * 300, 0)) for j, p in enumerate(P)]; c.save("sheet.png")
c = Image.new("RGB", (6 * 250, 515)); [c.paste(Image.open(f"scr_{n}.png").resize((250, 515)), (j * 250, 0)) for j, n in enumerate(("off", "s_front", "b_front", "s_asleep", "tog", "b_now"))]; c.save("scr.png")
print("ok")
