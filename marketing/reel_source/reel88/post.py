# python3 post.py rawdir outdir part parts: the glow round the flames (bloom + a warm halo), over
# every raw frame; comp_cantplay.mjs draws the format on the result.
import json, os, sys, numpy as np
from PIL import Image, ImageFilter
RAW, OUT, J, K = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
os.makedirs(OUT, exist_ok=True)
# the comp's contrast(1.15) puts everything under ~0.07 at black: these shots' shadows (the chairs, the family) are lifted first
LIFT = {"hook": .85, "card": .85, "sofa": .85, "ten": .85, "up": .85, "top": .9, "tread": .9, "red": .85, "h1": .85, "h2": .9, "h3": .75, "h4": .8, "h5": .8, "face": .85, "run": .9}
SH = json.load(open(os.path.join(os.path.dirname(os.path.abspath(RAW)), "shots.json")))
SH = SH["shots"] if isinstance(SH, dict) else SH
def lift(f): return next((LIFT.get(s["name"], 1) for s in SH if s["start"] <= f < s["start"] + s["n"]), 1)
# the fireworks in the sky over our roof (the hook): stars thrown out of a point, slowing, falling, each with its trail; behind him
import math
from PIL import ImageDraw
HEX = lambda c: tuple(int(c[j:j + 2], 16) for j in (1, 3, 5))
FL = json.load(open(os.path.join(os.path.dirname(os.path.abspath(RAW)), "flashes.json")))["hook"]
AT = [(.30, .085, .30), (.80, .12, .26), (.52, .17, .34), (.16, .16, .24), (.70, .06, .28), (.36, .13, .30), (.86, .19, .26), (.54, .10, .34)]      # where (of the frame), how wide (of its width)
def star(q, a, sp, R):
    d = 1 - math.exp(-q * 3.2); return math.cos(a) * sp * R * d, math.sin(a) * sp * R * d + .10 * R * q * q * 2.2
def fireworks(f, W, H):
    w, h = W // 2, H // 2; im = Image.new("RGB", (w, h)); d = ImageDraw.Draw(im)
    for j, (f0, col) in enumerate(FL):
        q = (f - f0) / 30; x, y, r = AT[j % len(AT)]
        if q < 0 or q > 1.7: continue
        rng = np.random.default_rng(100 + j); c = np.array(HEX(col), np.float32); R = r * w; k = math.exp(-q * 1.25) * min(1, (1.7 - q) * 2)
        for n in range(150):
            a = n * 2.39996; z = 1 - 2 * (n + .5) / 150; sp = math.sqrt(1 - z * z) * (.9 + .2 * rng.random()); tw = .55 + .45 * math.sin(f * 1.9 + n * 1.7) if q > .5 else 1
            pts = [star(max(0, q - b * .028), a, sp, R) for b in range(6)]
            for b in range(5):
                g = k * tw * (1 - b / 5) * 1.25; cc = c * g + np.array([255, 255, 255]) * g * (.55 if b == 0 else .1) * math.exp(-q * 2.4)
                d.line([(x * w + pts[b][0], y * h + pts[b][1]), (x * w + pts[b + 1][0], y * h + pts[b + 1][1])], fill=tuple(int(min(255, v)) for v in cc), width=max(1, round(w / 270)))
        if q < .12: s = R * .22 * (1 - q * 5); d.ellipse([x * w - s, y * h - s, x * w + s, y * h + s], fill=(255, 250, 235))
    s = np.asarray(im.resize((W, H), Image.BICUBIC), np.float32) / 255
    g = np.asarray(im.filter(ImageFilter.GaussianBlur(w / 60)).resize((W, H), Image.BICUBIC), np.float32) / 255
    g2 = np.asarray(im.filter(ImageFilter.GaussianBlur(w / 9)).resize((W, H), Image.BICUBIC), np.float32) / 255
    return s + g * 1.1 + g2 * 1.5
def shot_of(f): return next(((s["name"], f - s["start"]) for s in SH if s["start"] <= f < s["start"] + s["n"]), ("", 0))
names = sorted(n for n in os.listdir(RAW) if n.endswith(".png"))
for n in names[J::K]:
    im = Image.open(f"{RAW}/{n}").convert("RGB"); W, H = im.size
    img = np.asarray(im, np.float32) / 255
    who, at = shot_of(int(n[:4]))
    if who == "hook":                                                            # the sky is whatever still has its own flat colour
        sky = np.median(img[: H // 40, : W // 8].reshape(-1, 3), 0); m = np.clip(1.6 - np.abs(img - sky).max(2) / .022, 0, 1)
        m = np.asarray(Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(W / 900)), np.float32)[..., None] / 255
        m[int(H * .42):] = 0
        img = 1 - (1 - np.clip(img, 0, 1)) * (1 - np.clip(fireworks(at, W, H), 0, 1) * m); im = Image.fromarray((img * 255).astype(np.uint8))
    g = lift(int(n[:4]))
    if g != 1:
        l = img.max(2, keepdims=True); img = img * np.minimum(np.clip(l, 1e-3, 1) ** (g - 1), 3)     # (by its brightest channel: the colours stay)
    s = np.asarray(im.resize((W // 4, H // 4), Image.BOX), np.float32) / 255
    hi = s * np.clip((s.max(2, keepdims=True) - .74) / .24, 0, 1)
    h8 = Image.fromarray((np.clip(hi, 0, 1) * 255).astype(np.uint8)); q = W / 1080
    up = lambda x: np.asarray(x.resize((W, H), Image.BICUBIC), np.float32) / 255
    b = up(h8.filter(ImageFilter.GaussianBlur(5 * q))) * .42 + up(h8.filter(ImageFilter.GaussianBlur(20 * q))) * np.array([.75, .46, .24], np.float32)
    img = 1 - (1 - np.clip(img, 0, 1)) * (1 - np.clip(b, 0, 1))
    Image.fromarray((np.clip(img, 0, 1) * 255 + np.random.default_rng(int(n[:4])).random((H, W, 1)) * .8).astype(np.uint8)).save(f"{OUT}/{n}", compress_level=1)
