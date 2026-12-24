# python3 post.py rawdir outdir part parts: the glow round the flames (bloom + a warm halo), over
# every raw frame; comp_cantplay.mjs draws the format on the result.
import json, os, sys, numpy as np
from PIL import Image, ImageFilter
RAW, OUT, J, K = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
os.makedirs(OUT, exist_ok=True)
# the comp's contrast(1.15) puts everything under ~0.07 at black: these shots' shadows (the chairs, the family) are lifted first
LIFT = {"card": .85, "glass": .85, "turn": .8, "run": .85}
SH = json.load(open(os.path.join(os.path.dirname(os.path.abspath(RAW)), "shots.json")))
SH = SH["shots"] if isinstance(SH, dict) else SH
def lift(f): return next((LIFT.get(s["name"], 1) for s in SH if s["start"] <= f < s["start"] + s["n"]), 1)
# (reel 87) the photo in the grate: flames over it, drawn here. Noise that rises and thins out upward; tongues of it reach past the photo.
def fbm(sx, sy, W, H, seed, off):
    out = np.zeros((H, W), np.float32); a = 1.0
    for o in range(3):
        r = np.random.default_rng(seed + o).random((64, 64)).astype(np.float32); f = 2 ** o
        u = (np.arange(W) / W * sx * f) % 64; v = (np.arange(H) / H * sy * f + off * f * (1 + .25 * o)) % 64
        u0, v0 = u.astype(int), v.astype(int); fu, fv = u - u0, v - v0; fu, fv = fu * fu * (3 - 2 * fu), fv * fv * (3 - 2 * fv)
        A, B = r[v0 % 64], r[(v0 + 1) % 64]
        row = lambda M: M[:, u0 % 64] * (1 - fu) + M[:, (u0 + 1) % 64] * fu
        out += a * (row(A) * (1 - fv)[:, None] + row(B) * fv[:, None]); a *= .5
    return out / 1.75
def flames(W, H, t, base, top, half):
    w, h = W // 3, H // 3; yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); x, y = xx / w, yy / h
    n = fbm(7, 7, w, h, 5, t * 3.4); wob = (fbm(4, 4, w, h, 40, t * 2.0) - .5) * .16
    up = (base - y) / (base - top)                                              # 0 at the logs, 1 where the tallest tongues end
    side = np.clip(1 - np.abs(x + wob * np.clip(up, 0, 1) - .5) / half, 0, 1) ** .5
    q = np.clip((n * 1.55 - .18 - .95 * np.clip(up, 0, 2)) * side * np.clip((up + .10) / .10, 0, 1) * 2.6, 0, 1)
    c = np.stack([np.clip(q * 1.7, 0, 1), np.clip(q * 1.35 - .22, 0, 1) ** 1.25, np.clip(q * 1.3 - .72, 0, 1) ** 1.4], 2)
    im = Image.fromarray((c * 255).astype(np.uint8)).resize((W, H), Image.BICUBIC).filter(ImageFilter.GaussianBlur(W / 420))
    return np.asarray(im, np.float32) / 255
def shot_of(f): return next(((s["name"], f - s["start"]) for s in SH if s["start"] <= f < s["start"] + s["n"]), ("", 0))
names = sorted(n for n in os.listdir(RAW) if n.endswith(".png"))
for n in names[J::K]:
    im = Image.open(f"{RAW}/{n}").convert("RGB"); W, H = im.size
    img = np.asarray(im, np.float32) / 255
    g = lift(int(n[:4]))
    if g != 1:
        l = img.max(2, keepdims=True); img = img * np.minimum(np.clip(l, 1e-3, 1) ** (g - 1), 3)     # (by its brightest channel: the colours stay)
    who, at = shot_of(int(n[:4]))
    if who in ("burn", "ash"):
        F = flames(W, H, (at + (30 if who == "ash" else 0)) / 30, .74 if who == "burn" else .86, (.42 if who == "burn" else .30) - .002 * at, .46 if who == "burn" else .62)
        img = 1 - (1 - np.clip(img * 1.15, 0, 1)) * (1 - F)
        im = Image.fromarray((img * 255).astype(np.uint8))
    s = np.asarray(im.resize((W // 4, H // 4), Image.BOX), np.float32) / 255
    hi = s * np.clip((s.max(2, keepdims=True) - .74) / .24, 0, 1)
    h8 = Image.fromarray((np.clip(hi, 0, 1) * 255).astype(np.uint8)); q = W / 1080
    up = lambda x: np.asarray(x.resize((W, H), Image.BICUBIC), np.float32) / 255
    b = up(h8.filter(ImageFilter.GaussianBlur(5 * q))) * .42 + up(h8.filter(ImageFilter.GaussianBlur(20 * q))) * np.array([.75, .46, .24], np.float32)
    img = 1 - (1 - np.clip(img, 0, 1)) * (1 - np.clip(b, 0, 1))
    Image.fromarray((np.clip(img, 0, 1) * 255 + np.random.default_rng(int(n[:4])).random((H, W, 1)) * .8).astype(np.uint8)).save(f"{OUT}/{n}", compress_level=1)
