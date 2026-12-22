# v172 store art, the winter event: the film2 renders (raw/*.png) lifted a little, falling snow outdoors, a plain bold title
# (art158/post.py's look). python3 post.py -> ../../attic/{icon_winter_1024,icon_winter_512,thumbnail_winter_1,thumbnail_winter_2}.png
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "attic")
FONT = os.path.join(HERE, "..", "..", "fonts", "Outfit-Bold.ttf")

def lift(img, gain, gamma=0.85):
    a = np.asarray(img.convert("RGB")).astype(np.float32) / 255.0
    return Image.fromarray((np.clip(a * gain, 0, 1) ** gamma * 255).astype(np.uint8))

def snow(img, seed, n=520):
    # three depths: small and many far off, a few big soft ones close
    rng = np.random.default_rng(seed)
    out = img.convert("RGBA")
    for k, (lo, hi, blur, alpha, share) in enumerate([(2, 4, 0.6, 190, 0.7), (5, 9, 1.4, 180, 0.25), (16, 30, 5, 120, 0.05)]):
        lay = Image.new("RGBA", img.size, (235, 241, 252, 0))
        d = ImageDraw.Draw(lay)
        for _ in range(int(n * share)):
            x, y, r = rng.uniform(0, img.width), rng.uniform(0, img.height), rng.uniform(lo, hi) / 2
            d.ellipse([x - r, y - r * 1.15, x + r, y + r * 1.15], fill=(235, 241, 252, alpha))
        out = Image.alpha_composite(out, lay.filter(ImageFilter.GaussianBlur(blur)))
    return out.convert("RGB")

def title(img, text, size, y, red=""):
    d = ImageDraw.Draw(img)
    f = ImageFont.truetype(FONT, size)
    x = (img.width - d.textlength(text, font=f)) / 2
    st = max(4, size // 12)
    head = text[: len(text) - len(red)]
    d.text((x, y), head, font=f, fill=(255, 255, 255), stroke_width=st, stroke_fill=(0, 0, 0))
    if red:
        d.text((x + d.textlength(head, font=f), y), red, font=f, fill=(228, 32, 32), stroke_width=st, stroke_fill=(0, 0, 0))

raw = lambda k: Image.open(os.path.join(HERE, "raw", k + ".png"))
t1 = snow(lift(raw("thumb"), 1.5), 4)
title(t1, "someone lives in our attic.", 118, 24, red="attic.")
t1.save(os.path.join(OUT, "thumbnail_winter_1.png"))
t2 = lift(raw("thumb2"), 2.0, 0.8)
title(t2, "NEW: ENDLESS MODE · WINTER EVENT", 88, 916)
t2.save(os.path.join(OUT, "thumbnail_winter_2.png"))
ic = lift(raw("icon"), 1.45)
ic.save(os.path.join(OUT, "icon_winter_1024.png"))
ic.resize((512, 512), Image.LANCZOS).save(os.path.join(OUT, "icon_winter_512.png"))
print("ok")
