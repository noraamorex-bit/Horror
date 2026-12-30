# v184: every game pass icon, one look: the item rendered in 3D (render_icons.mjs), a glow in its own colour, its name inside the
# circle Roblox crops pass icons to.  python3 make_v184.py <dir of render_icons' pngs>
import os, sys, math, random
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops
HERE = os.path.dirname(os.path.abspath(__file__)); SRC = sys.argv[1]; N = 1024
def font(s): return ImageFont.truetype(os.path.join(HERE, "../fonts/Outfit-Bold.ttf"), s)
# file name: render, label, glow colour, size of the art, its middle
P = {
 "taser": ("taser", "TASER", (40, 110, 255), 0.94, (0.47, 0.43)), "rocket": ("rocket", "ROCKET", (255, 96, 20), 0.93, (0.5, 0.42)),
 "night_vision": ("night_vision", "NIGHT VISION", (40, 220, 80), 1.0, (0.5, 0.42)), "head_start": ("head_start", "HEAD START", (255, 196, 90), 0.84, (0.5, 0.46)),
 "battery": ("battery", "BATTERY", (255, 150, 30), 0.72, (0.5, 0.40)), "marathon": ("marathon", "MARATHON", (255, 60, 50), 0.86, (0.52, 0.42)),
 "silent_steps": ("silent", "SILENT STEPS", (110, 140, 255), 0.84, (0.5, 0.42)), "colours": ("colours", "COLOURS", (120, 120, 140), 0.8, (0.5, 0.36)),
 "role": ("role", "PICK A ROLE", (90, 170, 255), 0.84, (0.5, 0.43)), "supporter": ("supporter", "SUPPORTER", (255, 190, 50), 0.78, (0.5, 0.40)),
 "vip": ("vip", "VIP", (255, 190, 40), 0.84, (0.5, 0.40)), "double_coins": ("double_coins", "2x COINS", (255, 180, 30), 0.80, (0.5, 0.39)),
 "admin_panel": ("admin", "ADMIN", (255, 60, 60), 0.92, (0.5, 0.42)),
}
def add(im, layer): return ImageChops.screen(im, layer)
for name, (src, label, col, k, (mx, my)) in P.items():
    im = Image.new("RGB", (N, N), (7, 7, 10))
    g = Image.new("L", (N, N), 0); ImageDraw.Draw(g).ellipse([N * .5 - 330, N * my - 330, N * .5 + 330, N * my + 330], fill=235)
    g = g.filter(ImageFilter.GaussianBlur(130))
    im = add(im, Image.composite(Image.new("RGB", (N, N), tuple(int(c * .78) for c in col)), Image.new("RGB", (N, N)), g))
    art = Image.open(os.path.join(SRC, src + ".png")).convert("RGBA"); a = int(N * k); art = art.resize((a, a), Image.LANCZOS)
    pos = (int(N * mx - a / 2), int(N * my - a / 2))
    full = Image.new("RGBA", (N, N)); full.alpha_composite(art, (max(0, pos[0]), max(0, pos[1])), (max(0, -pos[0]), max(0, -pos[1])))
    fx = Image.new("RGB", (N, N)); d = ImageDraw.Draw(fx); rng = random.Random(7)
    if name == "colours":  # five beams out of the lens
        ox, oy = N * .5, N * .42
        cs = [(255, 60, 50), (255, 190, 50), (90, 255, 130), (70, 160, 255), (255, 120, 210)]
        for i, c in enumerate(cs):
            a0 = math.radians(-154 + i * 25.6); a1 = math.radians(-154 + (i + 1) * 25.6)
            d.polygon([(ox, oy), (ox + 640 * math.cos(a0), oy + 640 * math.sin(a0)), (ox + 640 * math.cos(a1), oy + 640 * math.sin(a1))], fill=tuple(int(v * .85) for v in c))
        fx = fx.filter(ImageFilter.GaussianBlur(9)); fade = Image.new("L", (N, N), 0); ImageDraw.Draw(fade).ellipse([ox - 430, oy - 430, ox + 430, oy + 430], fill=255)
        fx = Image.composite(fx, Image.new("RGB", (N, N)), fade.filter(ImageFilter.GaussianBlur(70)))
    if name == "head_start":
        d.polygon([(690, 300), (1010, 60), (1080, 420)], fill=(255, 236, 190)); fx = fx.filter(ImageFilter.GaussianBlur(26)).point(lambda v: int(v * .6))
    if name == "taser":  # the bolt out of the muzzle
        for r in range(4):
            x, y = 742, 392; pts = [(x, y)]
            while x < 960: x += rng.randint(16, 40); y += rng.randint(-46, 44); pts.append((x, y))
            d.line(pts, fill=(150, 205, 255), width=9 if r == 0 else 5)
        fx = add(fx.filter(ImageFilter.GaussianBlur(16)).point(lambda v: min(255, int(v * 2.4))), fx)
    if name == "marathon":
        for i in range(9):
            y = 210 + i * 52; x = rng.randint(60, 200); d.line([(x, y), (x + rng.randint(150, 330), y)], fill=(255, 150, 130), width=8)
        fx = fx.filter(ImageFilter.GaussianBlur(5)).point(lambda v: int(v * .7))
    if name == "night_vision":
        for cx in (430, 612): d.ellipse([cx - 60, 370, cx + 60, 490], fill=(60, 230, 80))
        fx = fx.filter(ImageFilter.GaussianBlur(46))
    behind = name != "night_vision"
    if behind: im = add(im, fx)
    sh = Image.new("RGBA", (N, N), (0, 0, 0, 0)); sh.paste((0, 0, 0, 190), (0, 26), full.getchannel("A")); im.paste(sh.filter(ImageFilter.GaussianBlur(22)).convert("RGB"), (0, 0), sh.filter(ImageFilter.GaussianBlur(22)).getchannel("A"))
    # a thin light edge in its colour, so a black item reads on black
    e = full.getchannel("A").filter(ImageFilter.GaussianBlur(10)); im = add(im, Image.composite(Image.new("RGB", (N, N), tuple(int(60 + c * .5) for c in col)), Image.new("RGB", (N, N)), e))
    im.paste(full.convert("RGB"), (0, 0), full.getchannel("A"))
    if not behind: im = add(im, fx)
    # the name: at y ~0.77 the circle is 0.84 wide
    size = 150
    while font(size).getlength(label) > N * .70: size -= 2
    f = font(size); w = f.getlength(label); y = N * .775
    t = Image.new("L", (N, N), 0); ImageDraw.Draw(t).text(((N - w) / 2, y), label, font=f, fill=255, anchor="lm", stroke_width=16)
    im.paste((6, 6, 9), (0, 0), t.filter(ImageFilter.GaussianBlur(3)))
    ImageDraw.Draw(im).text(((N - w) / 2, y), label, font=f, fill=(255, 255, 255), anchor="lm")
    im.resize((512, 512), Image.LANCZOS).save(os.path.join(HERE, name + ".png"))
