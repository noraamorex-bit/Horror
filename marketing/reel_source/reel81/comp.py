# python3 comp.py rawdir outdir [from] [to] [step]: the film look (bloom, halation, a warm print grade, vignette, grain), the serif
# captions, the scare's flash and the end card. Frames 0-618 are film2's; 619-702 the end card.
import sys, os, math, numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
RAW, OUT = sys.argv[1], sys.argv[2]
A = int(sys.argv[3]) if len(sys.argv) > 3 else 0; B = int(sys.argv[4]) if len(sys.argv) > 4 else 702; STEP = int(sys.argv[5]) if len(sys.argv) > 5 else 1
W, H, SHOW = 1080, 1920, 619
os.makedirs(OUT, exist_ok=True)
F = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../fonts/")
def font(size, w=500):
    f = ImageFont.truetype(F + "EBGaramond.ttf", size); f.set_variation_by_axes([w]); return f
CREAM, RED = (244, 232, 208), (196, 34, 30)
def line(d, y, text, size, track, col=CREAM, w=500, caps=1.0):
    # letter-spaced capitals; the first letter of each word a little larger (small caps)
    fb, fs = font(size, w), font(int(size * caps), w)
    glyphs = []; x = 0; first = True
    for ch in text:
        f = fb if first else fs
        a = d.textlength(ch, font=f); glyphs.append((ch, f, x)); x += a + track * size; first = ch == " "
    x -= track * size; x0 = (W - x) / 2
    for ch, f, gx in glyphs: d.text((x0 + gx, y), ch, font=f, fill=col + (255,), anchor="ls")
    return x
def textlayer(lines):
    # lines: (y, text, size, track, col, weight); a soft shadow under it and the faintest glow
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    for l in lines: line(d, l[0], l[1], l[2], l[3], *(l[4:]), caps=0.8)
    a = im.split()[3]
    sh = np.asarray(a.filter(ImageFilter.GaussianBlur(20)), np.float32) / 255
    sh2 = np.asarray(a.filter(ImageFilter.GaussianBlur(5)), np.float32) / 255
    t = np.asarray(im, np.float32) / 255
    gl = np.asarray(a.filter(ImageFilter.GaussianBlur(14)), np.float32) / 255
    mid = np.mean([l[0] - l[2] * .3 for l in lines]); band = np.exp(-(np.abs(np.arange(H) - mid) / (70 + 75 * len(lines))) ** 3)[:, None] * .42   # a soft dark band behind the lines
    return t[..., :3], t[..., 3:], np.clip(np.maximum(sh * 1.6 + sh2 * .9, 0) + band, 0, .92)[..., None], gl[..., None]
Y = 1240
CAPS = [  # (from, to, layer lines)
    (1, 84, [(420, "A NEW ROBLOX", 96, .09), (532, "HORROR GAME", 96, .09)]),
    (95, 161, [(Y, "YOU'RE HOME ALONE", 80, .08), (Y + 96, "FOR THE NIGHT", 80, .08)]),
    (172, 238, [(Y, "YOUR ONLY TASK:", 80, .08), (Y + 96, "SURVIVE THE NIGHT", 80, .08)]),
    (244, 279, [(Y + 60, "DON'T GO UP", 84, .08), (Y + 160, "TO THE ATTIC", 84, .08)]),
    (283, 317, [(Y, "DON'T FOLLOW", 84, .08), (Y + 100, "THE LIGHT", 84, .08)]),
    (324, 367, [(1470, "AND IF HE", 84, .08), (1570, "BOWS TO YOU...", 84, .08)]),
    (399, 432, [(Y + 100, "RUN", 150, .22)]),
    (437, 470, [(Y + 130, "HE THINKS", 84, .08), (Y + 230, "YOU'RE FAMILY", 84, .08)]),
    (478, 546, [(1500, "SOMEONE LIVES", 108, .06), (1622, "IN OUR ATTIC", 108, .06)]),
    (555, 617, [(420, "FREE ON ROBLOX", 92, .08), (520, "PLAY IT WITH FRIENDS", 62, .1)]),
]
layers = {}
def smooth(k): k = max(0.0, min(1.0, k)); return k * k * (3 - 2 * k)
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
VIG = 1 - .55 * np.clip(((xx / W - .5) ** 2 * 1.5 + (yy / H - .5) ** 2 * 1.25) * 1.55, 0, 1) ** 1.25
def bloom(img):
    s = np.asarray(Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8)).resize((W // 4, H // 4), Image.BOX), np.float32) / 255
    lum = s.max(2, keepdims=True); hi = s * np.clip((lum - .52) / .4, 0, 1)
    hi8 = Image.fromarray((np.clip(hi, 0, 1) * 255).astype(np.uint8)); mid = Image.fromarray((s * 255).astype(np.uint8))
    up = lambda im: np.asarray(im.resize((W, H), Image.BICUBIC), np.float32) / 255
    return up(hi8.filter(ImageFilter.GaussianBlur(4))) * .30 + up(hi8.filter(ImageFilter.GaussianBlur(16))) * np.array([.62, .44, .30]) + up(mid.filter(ImageFilter.GaussianBlur(30))) * .10
def grade(img, f, cold):
    img = img + bloom(img) * (1 - img * .55)
    l = (img @ np.array([.3, .59, .11], np.float32))[..., None]
    img = l + (img - l) * (.80 if not cold else .74)                     # a faded print
    hi = np.array([1.06, .985, .86]) if not cold else np.array([1.0, .99, .97]); lo = np.array([.035, .030, .026]) if not cold else np.array([.022, .030, .042])
    img = np.clip(img, 0, 1) ** 1.02
    img = img * img * (3 - 2 * img) * .45 + img * .55                    # contrast
    img = img * hi * (1 - lo) + lo
    img *= VIG[..., None]
    r = np.random.default_rng(f); g = r.normal(0, 1, (H // 2, W // 2)).astype(np.float32)
    g = np.asarray(Image.fromarray(g).resize((W, H), Image.BILINEAR))
    return img + g[..., None] * (.020 + .016 * (1 - np.clip(l, 0, 1)))
def over(img, key, lines, k, drift=0.0):
    if key not in layers: layers[key] = textlayer(lines)
    t, a, sh, gl = layers[key]
    img = img * (1 - sh * k * .8); img = img * (1 - a * k) + t * a * k
    return img + gl * k * .10 * np.array([1, .86, .62])
END = [
    (560, "SOMEONE LIVES", 104, .05), (680, "IN OUR ATTIC", 104, .05),
    (1020, "PLAY NOW", 190, .02, CREAM, 700), (1150, "ON ROBLOX", 100, .14, RED, 700),
    (1370, "SEARCH THE NAME", 54, .16), (1450, "FREE · 1-4 PLAYERS", 54, .16),
]
for f in range(A, B + 1, STEP):
    if f >= SHOW:
        i = f - SHOW
        base = np.zeros((H, W, 3), np.float32) + np.array([.022, .018, .017], np.float32)
        base += (np.exp(-(((xx - W/2) / 620) ** 2 + ((yy - 900) / 760) ** 2)) * .030)[..., None] * np.array([1.3, .9, .7])
        img = base
        for n, (a, b, t0) in enumerate(((0, 2, 2), (2, 3, 12), (3, 4, 20), (4, 6, 34))): img = over(img, f"end{n}", END[a:b], smooth((i - t0) / 12))
        k = smooth((i - 30) / 16)
        img[1240:1242, int(W/2 - 300*k):int(W/2 + 300*k) + 1] = np.array(CREAM) / 255 * .55
        r = np.random.default_rng(f); g = np.asarray(Image.fromarray(r.normal(0, 1, (H // 2, W // 2)).astype(np.float32)).resize((W, H), Image.BILINEAR)); img = img + g[..., None] * .014
        if i > 74: img = img * (1 - smooth((i - 74) / 9) * .85)
    else:
        im = Image.open(f"{RAW}/{f:04d}.png").convert("RGB")
        if im.size != (W, H): im = im.resize((W, H), Image.BICUBIC)
        scare = 386 <= f < 395
        if scare:                                       # punched in, jarring
            j = f - 386; z = 1.04 + .04 * (j % 2); dx = 26 * math.sin(j * 2.7); dy = 18 * math.sin(j * 3.9)
            im = im.transform((W, H), Image.AFFINE, (1/z, 0, W/2 - W/2/z + dx, 0, 1/z, H/2 - H/2/z + dy), Image.BICUBIC)
        img = np.asarray(im, np.float32) / 255
        img = grade(img, f, f < 87 or f >= 549)
        if scare:
            j = f - 386
            if j == 0: img = img * .4 + .6
            red = .34 * (.5 + .5 * math.cos(j * 2.4)); img = img * (1 - red * np.array([0, .9, .9])) + red * np.array([.10, 0, 0])
            s = 7; img = np.stack([np.roll(img[..., 0], s, 1), img[..., 1], np.roll(img[..., 2], -s, 1)], 2)
        if f < 10: img = img * (.6 + .4 * smooth(f / 10))      # (never a black first frame: it is what people scroll past)
        for (a, b, lines) in CAPS:
            if a <= f <= b:
                img = over(img, a, lines, min(smooth((f - a) / (12 if b - a > 40 else 7)), smooth((b + 1 - f) / 6)))
    Image.fromarray((np.clip(img, 0, 1) * 255 + np.random.default_rng(f + 9999).random((H, W, 1)) * .8).astype(np.uint8)).save(f"{OUT}/{f:04d}.png", compress_level=1)
