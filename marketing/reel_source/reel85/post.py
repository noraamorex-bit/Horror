# python3 post.py rawdir outdir part parts: the glow round the flames (bloom + a warm halo), over
# every raw frame; comp_cantplay.mjs draws the format on the result.
import json, os, sys, numpy as np
from PIL import Image, ImageFilter
RAW, OUT, J, K = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
os.makedirs(OUT, exist_ok=True)
# the comp's contrast(1.15) puts everything under ~0.07 at black: these shots' shadows (the chairs, the family) are lifted first
LIFT = {"hook": .85, "bed": .8, "stairs": .85, "locked": .8, "open": .8, "table": .72, "row": .66, "names": .72, "name": .8, "taken": .7, "heads": .75, "stop": .85, "run": .85}
SH = json.load(open(os.path.join(os.path.dirname(os.path.abspath(RAW)), "shots.json")))
SH = SH["shots"] if isinstance(SH, dict) else SH
def lift(f): return next((LIFT.get(s["name"], 1) for s in SH if s["start"] <= f < s["start"] + s["n"]), 1)
names = sorted(n for n in os.listdir(RAW) if n.endswith(".png"))
for n in names[J::K]:
    im = Image.open(f"{RAW}/{n}").convert("RGB"); W, H = im.size
    img = np.asarray(im, np.float32) / 255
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
