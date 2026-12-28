# python3 tv.py: what's on our TV on new year's eve (n10.png .. n1.png, year.png) and the light it throws; into $REEL_SCRATCH/reel88tv
import os, math, random
from PIL import Image, ImageDraw, ImageFont, ImageFilter
S = os.environ.get("REEL_SCRATCH", "/tmp/claude-0/s/918918592775/scratchpad"); O = f"{S}/reel88tv"; os.makedirs(O, exist_ok=True)
F = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../fonts")
def font(sz, w=900):
    f = ImageFont.truetype(next(os.path.join(F, n) for n in sorted(os.listdir(F)) if n.lower().startswith("outfit")), sz)
    try: f.set_variation_by_axes([w])
    except Exception: pass
    return f
W, H = 1120, 620
def base(seed):
    r = random.Random(seed); im = Image.new("RGB", (W, H)); d = ImageDraw.Draw(im)
    for y in range(H): d.line([(0, y), (W, y)], fill=(8 + y // 40, 14 + y // 26, 40 + y // 10))
    glow = Image.new("RGB", (W, H)); g = ImageDraw.Draw(glow)
    for _ in range(46):                                                         # a city square out of focus
        x, y, q = r.randrange(W), r.randrange(330, H), r.randrange(8, 34); c = r.choice(((255, 190, 90), (255, 120, 70), (255, 235, 200), (90, 160, 255)))
        g.ellipse([x - q, y - q, x + q, y + q], fill=tuple(v * 3 // 5 for v in c))
    return Image.blend(im, glow.filter(ImageFilter.GaussianBlur(5)), .55)
def mid(d, y, t, f, col, stroke=0):
    x0, y0, x1, y1 = d.textbbox((0, 0), t, font=f, stroke_width=stroke); d.text(((W - x1 + x0) / 2 - x0, y - (y1 + y0) / 2), t, font=f, fill=col, stroke_width=stroke, stroke_fill=(8, 12, 26))
for n in range(10, 0, -1):
    im = base(3); d = ImageDraw.Draw(im)
    d.rectangle([40, 34, 300, 88], fill=(196, 30, 34)); d.text((62, 40), "LIVE", font=font(36), fill="white"); d.text((160, 44), "11:59 PM", font=font(28, 600), fill="white")
    mid(d, 330, str(n), font(430), (255, 226, 150), 8); mid(d, 572, "TO MIDNIGHT", font(40, 700), (235, 238, 250)); im.save(f"{O}/n{n}.png")
im = base(9); d = ImageDraw.Draw(im); r = random.Random(4)
for _ in range(190):
    x, y, a = r.randrange(W), r.randrange(H), r.random() * 3.14; c = r.choice(((255, 206, 96), (240, 70, 60), (250, 250, 250), (90, 170, 255)))
    d.polygon([(x + math.cos(a + b) * 13, y + math.sin(a + b) * 13) for b in (0, .5, 3.14, 3.64)], fill=c)
mid(d, 215, "HAPPY", font(190), (255, 226, 150), 8); mid(d, 405, "NEW YEAR", font(170), (255, 226, 150), 8); im.save(f"{O}/year.png")
print("ok")
