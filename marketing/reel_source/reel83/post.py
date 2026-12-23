# python3 post.py rawdir outdir part parts: the glow round the flames (bloom + a warm halo), over
# every raw frame; comp_cantplay.mjs draws the format on the result.
import os, sys, numpy as np
from PIL import Image, ImageFilter
RAW, OUT, J, K = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
os.makedirs(OUT, exist_ok=True)
names = sorted(n for n in os.listdir(RAW) if n.endswith(".png"))
for n in names[J::K]:
    im = Image.open(f"{RAW}/{n}").convert("RGB"); W, H = im.size
    img = np.asarray(im, np.float32) / 255
    s = np.asarray(im.resize((W // 4, H // 4), Image.BOX), np.float32) / 255
    hi = s * np.clip((s.max(2, keepdims=True) - .74) / .24, 0, 1)
    if int(n[:4]) < 105: hi = hi * .22                  # (the moon: a soft edge, not a fog over him)
    h8 = Image.fromarray((np.clip(hi, 0, 1) * 255).astype(np.uint8)); q = W / 1080
    up = lambda x: np.asarray(x.resize((W, H), Image.BICUBIC), np.float32) / 255
    b = up(h8.filter(ImageFilter.GaussianBlur(5 * q))) * .42 + up(h8.filter(ImageFilter.GaussianBlur(20 * q))) * np.array([.75, .46, .24], np.float32)
    img = 1 - (1 - np.clip(img, 0, 1)) * (1 - np.clip(b, 0, 1))
    Image.fromarray((np.clip(img, 0, 1) * 255 + np.random.default_rng(int(n[:4])).random((H, W, 1)) * .8).astype(np.uint8)).save(f"{OUT}/{n}", compress_level=1)
