# Reel 91 — "ROBLOX HORROR GAMES YOU CAN'T PLAY ALONE #17" (30 Dec): Lily's dollhouse is our house, and there's one doll too many. The viewer
# can count them. #2's exact format, look, music and slot lengths, cut fast.
#   hook (105)  Lily's room at night: the little house, its lights on, four of us in it. its attic lights up: somebody's standing in it
#   card (120)  the four dolls on their little sofa
#   72  "night 39: lily's dollhouse looked like our house."   the whole of it | its upstairs hall: our paper, our floor
#   33  "four dolls. four of us."                 the sofa
#   90  "night 40: there was a fifth. in the attic."   its attic, dark | the light comes up: a tall one | his little face
#   60  "night 41: he was in our hall."           the doll in the little hall | the real hall, nobody
#   60  "so i threw him out."                     in my bin, head first | the little house, four of us
#   60  "tonight he was back. in my room."        the little bed, him over it | the whole house, that one window lit
#   75  "i looked in its little window."          up to it: something behind the glass | an eye opens; up over the roof: him, 22.15 s
#   30  "RUN."                                    the front hall, him after me
# python3 scene.py [preview]
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../tools"))
from xmas import *
from PIL import Image, ImageDraw
import random
R = Reel(); shot = R.shot
W91 = f"{S}/reel91"; os.makedirs(W91, exist_ok=True)
# ---- the papers and floors of the little house (ours, in small)
def fans(path, w=768, h=640):
    im = Image.new("RGB", (w, h), (16, 104, 76)); d = ImageDraw.Draw(im); q = 64
    for r in range(h // q * 2 + 2):
        for c in range(-1, w // q + 2):
            x, y = c * q + (q // 2 if r % 2 else 0), r * q // 2
            for k, col in ((30, (198, 158, 78)), (26, (16, 104, 76)), (21, (198, 158, 78)), (17, (16, 104, 76)), (10, (198, 158, 78))): d.pieslice((x - k, y - k, x + k, y + k), 200, 340, fill=col)
    d.rectangle((0, h * 0.64, w, h), fill=(226, 218, 198)); d.rectangle((0, h * 0.63, w, h * 0.655), fill=(196, 160, 88))
    for c in range(6): d.rectangle((c * 128 + 14, h * 0.70, c * 128 + 114, h * 0.95), outline=(196, 188, 168), width=5)
    im.save(path)
def checks(path, n=8):
    im = Image.new("RGB", (n * 80, n * 80)); d = ImageDraw.Draw(im)
    for a in range(n):
        for b in range(n): d.rectangle((a * 80, b * 80, a * 80 + 79, b * 80 + 79), fill=(18, 18, 20) if (a + b) % 2 else (226, 220, 206))
    im.save(path)
def planks(path, base):
    im = Image.new("RGB", (640, 640), base); d = ImageDraw.Draw(im); rn = random.Random(3)
    for a in range(12):
        k = rn.uniform(0.75, 1.15); d.rectangle((0, a * 54, 640, a * 54 + 50), fill=tuple(int(c * k) for c in base))
    im.save(path)
def cream(path):
    im = Image.new("RGB", (640, 560), (214, 200, 168)); d = ImageDraw.Draw(im)
    for a in range(16): d.rectangle((a * 40, 0, a * 40 + 18, 560), fill=(224, 212, 184))
    d.rectangle((0, 400, 640, 560), fill=(236, 230, 214)); d.rectangle((0, 392, 640, 402), fill=(190, 160, 100)); im.save(path)
T = {n: f"{W91}/{n}.png" for n in ("fans", "checks", "oak", "attic", "cream")}
fans(T["fans"]); checks(T["checks"]); planks(T["oak"], (92, 56, 34)); planks(T["attic"], (70, 52, 38)); cream(T["cream"])
# ---- the little house. O: the middle of its foot; its open side looks down the room (+z). one real stud = 1 / 7
O = [30.6, U + 1.25, 13.4]
WD, DP, H0, H1 = 4.4, 2.0, 1.72, 1.72                                       # width, depth, the two floors
Y1, Y2 = 0.14 + H0, 0.14 + H0 + 0.10 + H1 + 0.10                            # upstairs' boards, the attic's
def at(x, y, z): return [O[0] + x, O[1] + y, O[2] + z]
def b(x, y, z, sx, sy, sz, col, rot=None, **o): return ex(dict({"pos": at(x, y, z), "s": [sx, sy, sz], "col": col, "rough": 0.85}, **({"rot": rot} if rot else {}), **o))
def bl(x, y, z, sx, sy, sz, col, **o): return ex(dict({"shape": "ball", "pos": at(x, y, z), "s": [sx, sy, sz], "col": col, "rough": 0.6}, **o))
def cy(x, y, z, d, h, col, rot=None, **o): return ex(dict({"shape": "cyl", "pos": at(x, y, z), "s": [d, h, d], "col": col, "rough": 0.7}, **({"rot": rot} if rot else {}), **o))
WHITE, OUT, TRIM, SLATE = [232, 226, 212], [150, 166, 176], [236, 232, 222], [58, 62, 74]
def wall(x, y, w, h, img): ex({"pos": at(x, y + h / 2, -DP + 0.03), "s": [w, h, 0.02], "rot": [0, math.pi, 0], "col": [255, 255, 255], "img": img, "rough": 0.9})
def floor(x, y, w, img): ex({"pos": at(x, y + 0.006, -DP / 2), "s": [w, DP - 0.04, 0.012], "rot": [math.pi / 2, 0, 0], "col": [255, 255, 255], "img": img, "rough": 0.6})
n0 = len(extras)
# a low table under it, its base
b(0, -0.30, -DP / 2, WD + 1.0, 0.16, DP + 0.9, [120, 78, 50])
for sx in (-1, 1):
    for sz in (0.1, -DP - 0.1): b(sx * (WD / 2 + 0.3), -0.80, sz, 0.16, 0.90, 0.16, [100, 64, 40])
b(0, -0.05, -DP / 2, WD + 0.4, 0.34, DP + 0.3, [96, 120, 78])
# floors, sides, the wall between the rooms
b(0, 0.12, -DP / 2, WD, 0.05, DP, [80, 60, 44]); b(0, Y1 - 0.05, -DP / 2, WD, 0.10, DP, TRIM); b(0, Y2 - 0.05, -DP / 2, WD + 0.16, 0.10, DP + 0.1, TRIM)
for sx in (-1, 1): b(sx * (WD / 2 + 0.05), Y2 / 2, -DP / 2, 0.10, Y2, DP, OUT); b(sx * (WD / 2 + 0.05), Y2 / 2, 0.02, 0.16, Y2, 0.08, TRIM)
MX = 0.42                                                                   # ground floor: the living room | the front hall
b(MX, 0.14 + H0 / 2, -DP / 2, 0.08, H0 - 0.1, DP, WHITE); b(0.20, Y1 + H1 / 2, -DP / 2, 0.08, H1, DP, WHITE)
# the backs: whole downstairs and in the hall; my room's has a window you can see through
b(0, 0.14 + H0 / 2, -DP - 0.02, WD, H0, 0.05, OUT); b((0.20 + WD / 2) / 2, Y1 + H1 / 2, -DP - 0.02, WD / 2 - 0.20, H1, 0.05, OUT)
WX, WY, WW, WH = -1.12, Y1 + 1.02, 0.74, 0.62                               # my little window
BLUE = [70, 118, 150]; x0, x1 = -WD / 2, 0.16
for (xa, xb, ya, yb) in ((x0, WX - WW / 2, Y1, Y1 + H1), (WX + WW / 2, x1, Y1, Y1 + H1), (WX - WW / 2, WX + WW / 2, Y1, WY - WH / 2), (WX - WW / 2, WX + WW / 2, WY + WH / 2, Y1 + H1)): b((xa + xb) / 2, (ya + yb) / 2, -DP, xb - xa, yb - ya, 0.06, BLUE)
for dx in (-1, 1): b(WX + dx * (WW / 2 + 0.03), WY, -DP + 0.05, 0.07, WH + 0.13, 0.06, TRIM)
for dy in (-1, 1): b(WX, WY + dy * (WH / 2 + 0.03), -DP + 0.05, WW, 0.07, 0.06, TRIM)
b(WX, WY, -DP + 0.04, 0.028, WH, 0.03, TRIM); b(WX, WY, -DP + 0.04, WW, 0.028, 0.03, TRIM)
wall((MX - WD / 2) / 2, 0.14, MX + WD / 2 - 0.08, H0, T["cream"]); wall((MX + WD / 2) / 2, 0.14, WD / 2 - MX - 0.08, H0, T["fans"]); wall((0.20 + WD / 2) / 2, Y1, WD / 2 - 0.20 - 0.08, H1, T["fans"])
floor((MX - WD / 2) / 2, 0.145, MX + WD / 2 - 0.08, T["oak"]); floor((MX + WD / 2) / 2, 0.145, WD / 2 - MX - 0.08, T["checks"]); floor(0, Y1, WD - 0.1, T["oak"]); floor(0, Y2, WD, T["attic"])
# the attic: a back of boards getting narrower, the roof, its eaves, a chimney
RH = 1.75
for k in range(9): f = k / 9; b(0, Y2 + RH * (f + 1 / 18), -DP, (WD + 0.1) * (1 - f) - 0.12, RH / 9 - 0.012, 0.05, [96 - 4 * (k % 2), 72 - 3 * (k % 2), 52])
ra = math.atan2(RH, WD / 2 + 0.05); rl = math.hypot(RH, WD / 2 + 0.05) + 0.34
for sx in (-1, 1):
    b(sx * (WD / 4 + 0.10), Y2 + RH / 2 + 0.02, -DP / 2 + 0.03, rl, 0.10, DP + 0.34, SLATE, [0, 0, -sx * ra]); b(sx * (WD / 4 + 0.10), Y2 + RH / 2 + 0.03, 0.22, rl + 0.02, 0.15, 0.06, TRIM, [0, 0, -sx * ra])
b(1.35, Y2 + 1.35, -1.3, 0.42, 1.2, 0.42, [138, 70, 56]); b(1.35, Y2 + 1.97, -1.3, 0.52, 0.10, 0.52, [90, 88, 88])
# the living room: a sofa, a rug, a fire, a lamp; the hall: stairs, a clock; upstairs: my bed, a desk; the hall's door, a picture, the hatch
b(-1.15, 0.36, -1.42, 1.62, 0.26, 0.56, [128, 34, 40]); b(-1.15, 0.62, -1.72, 1.62, 0.52, 0.16, [128, 34, 40])
for sx in (-1, 1): b(-1.15 + sx * 0.86, 0.46, -1.42, 0.14, 0.46, 0.58, [116, 30, 36])
b(-1.05, 0.16, -0.62, 1.9, 0.02, 0.9, [150, 116, 70]); b(-1.05, 0.166, -0.62, 1.6, 0.02, 0.66, [92, 26, 34])
b(-1.15, 1.32, -DP + 0.06, 0.62, 0.42, 0.04, [176, 138, 70]); b(-1.15, 1.32, -DP + 0.085, 0.52, 0.32, 0.02, [70, 90, 80])
cy(0.18, 0.72, -1.55, 0.05, 1.1, [170, 130, 60]); LAMP = cy(0.18, 1.30, -1.55, 0.34, 0.28, [255, 226, 170], emissive=[255, 196, 120], ei=0.9)
for k in range(8): b(1.72 - 0.0 * k, 0.14 + 0.10 + k * 0.20, -0.35 - k * 0.19, 0.78, 0.20 + 0 * k, 0.20, [230, 224, 208]); b(1.72, 0.14 + 0.205 + k * 0.20, -0.34 - k * 0.19, 0.80, 0.03, 0.22, [92, 56, 34])
b(0.82, 0.14 + 0.62, -DP + 0.16, 0.24, 1.24, 0.22, [84, 50, 30]); cy(0.82, 1.14, -DP + 0.28, 0.17, 0.02, [236, 226, 200], [math.pi / 2, 0, 0])
b(-1.12, Y1 + 0.20, -1.42, 0.86, 0.24, 1.02, [150, 98, 58]); b(-1.12, Y1 + 0.38, -1.38, 0.82, 0.16, 0.94, [34, 66, 140]); b(-1.12, Y1 + 0.40, -1.82, 0.60, 0.16, 0.24, [236, 236, 236]); b(-1.12, Y1 + 0.50, -1.93, 0.90, 0.62, 0.06, [150, 98, 58])
b(-0.14, Y1 + 0.36, -1.72, 0.46, 0.72, 0.42, [204, 206, 210]); [b(-0.14, Y1 + 0.13 + q * 0.23, -1.505, 0.40, 0.19, 0.02, [226, 226, 228]) for q in range(3)]; [bl(-0.14, Y1 + 0.13 + q * 0.23, -1.49, 0.045, 0.045, 0.045, [190, 150, 70]) for q in range(3)]; b(-1.92, Y1 + 0.26, -1.62, 0.36, 0.52, 0.36, [150, 98, 58])
b(1.70, Y1 + 0.70, -DP + 0.07, 0.62, 1.40, 0.05, [96, 58, 36]); b(1.70, Y1 + 0.70, -DP + 0.05, 0.76, 1.50, 0.04, TRIM); bl(1.48, Y1 + 0.66, -DP + 0.11, 0.06, 0.06, 0.06, [220, 180, 80])
b(0.86, Y1 + 1.02, -DP + 0.07, 0.42, 0.34, 0.04, [176, 138, 70]); b(0.86, Y1 + 1.02, -DP + 0.095, 0.34, 0.26, 0.02, [120, 80, 60])
for x, z, w in ((-1.35, -1.55, 0.5), (-0.85, -1.68, 0.34), (1.25, -1.62, 0.46)): b(x, Y2 + w * 0.36, z, w, w * 0.72, w * 0.8, [156, 118, 76]); b(x, Y2 + w * 0.36, z + w * 0.41, w * 0.16, w * 0.74, 0.01, [196, 172, 124])
HOUSE = group(n0)
# ---- the dolls (feet at x, y, z): peg people, as she makes them; and him
def doll(kind, x, y, z, sit=False, lie=False):
    n0 = len(extras); SKIN = [226, 172, 128]
    body, hair, legs = {"jamie": ([84, 116, 158], [196, 40, 30], [40, 48, 70]), "riley": ([40, 104, 200], [150, 92, 44], [34, 36, 42]), "lily": ([236, 132, 168], [240, 206, 110], [236, 132, 168]), "mom": ([88, 140, 110], [92, 52, 32], [70, 60, 90])}[kind]
    k = 0.74 if kind == "lily" else 1.08 if kind == "mom" else 0.96
    if lie:
        bl(x, y + 0.14, z - 0.36, 0.30, 0.30, 0.30, SKIN); bl(x, y + 0.17, z - 0.42, 0.33, 0.30, 0.27, hair)
        for sx in (-1, 1): b(x + sx * 0.06, y + 0.285, z - 0.31, 0.055, 0.012, 0.012, [30, 20, 18])
        bl(x, y + 0.07, z + 0.12, 0.50, 0.26, 0.90, [38, 72, 150]); return group(n0)
    if sit: b(x, y + 0.08, z + 0.16, 0.24 * k, 0.12, 0.42 * k, legs); base = y
    else: cy(x, y + 0.15 * k, z, 0.20 * k, 0.30 * k, legs); base = y + 0.26 * k
    cy(x, base + 0.21 * k, z, 0.27 * k, 0.40 * k, body); bl(x, base + 0.40 * k, z, 0.27 * k, 0.14 * k, 0.27 * k, body)
    for sx in (-1, 1): cy(x + sx * 0.17 * k, base + 0.22 * k, z + 0.03, 0.08 * k, 0.32 * k, body, [0.15, 0, sx * 0.22]); bl(x + sx * 0.205 * k, base + 0.06 * k, z + 0.06, 0.085 * k, 0.085 * k, 0.085 * k, SKIN)
    hy = base + 0.60 * k; bl(x, hy, z, 0.33 * k, 0.33 * k, 0.33 * k, SKIN); bl(x, hy + 0.05 * k, z - 0.035 * k, 0.37 * k, 0.34 * k, 0.35 * k, hair)
    if kind == "jamie": cy(x, hy + 0.075 * k, z, 0.365 * k, 0.07 * k, [216, 52, 40])
    if kind in ("lily", "mom"):
        for sx in (-1, 1): bl(x + sx * 0.17 * k, hy - 0.05 * k, z - 0.03, 0.12 * k, 0.24 * k, 0.12 * k, hair)
    for sx in (-1, 1): bl(x + sx * 0.062 * k, hy + 0.0 * k, z + 0.152 * k, 0.034 * k, 0.05 * k, 0.03, [20, 16, 16])
    b(x, hy - 0.075 * k, z + 0.148 * k, 0.09 * k, 0.014, 0.02, [120, 50, 44]); return group(n0)
BLK, POR = [19, 18, 22], [238, 232, 220]
def tall(x, y, z, k=1.0, lean=0.0, neck=0.0):
    """him, whittled: too tall for the rooms; a black coat, a red tie, a top hat, a white face with a gold crack"""
    n0 = len(extras); lx = lambda h: x + math.sin(lean) * h * k; ly = lambda h: y + math.cos(lean) * h * k; r = [0, 0, -lean]
    for sx in (-1, 1): cy(lx(0.21) + sx * 0.065 * k, ly(0.21), z, 0.075 * k, 0.42 * k, BLK, r); bl(x + sx * 0.065 * k, y + 0.03, z + 0.05, 0.09 * k, 0.06 * k, 0.18 * k, [8, 8, 9])
    b(lx(0.62), ly(0.62), z, 0.27 * k, 0.56 * k, 0.17 * k, BLK, r); b(lx(0.86), ly(0.86), z, 0.33 * k, 0.14 * k, 0.18 * k, BLK, r)
    b(lx(0.80), ly(0.80), z + 0.088 * k, 0.09 * k, 0.24 * k, 0.012, [236, 230, 220], r); b(lx(0.79), ly(0.79), z + 0.096 * k, 0.034 * k, 0.21 * k, 0.012, [150, 16, 24], r)
    for sx in (-1, 1): cy(lx(0.62) + sx * 0.185 * k, ly(0.62), z + 0.01, 0.065 * k, 0.60 * k, BLK, [0, 0, -lean + sx * 0.10]); bl(lx(0.31) + sx * 0.215 * k, ly(0.31), z + 0.01, 0.075 * k, 0.10 * k, 0.06 * k, [236, 234, 228])
    hx, hy = lx(1.09) + neck, ly(1.09); bl(hx, hy, z + 0.01, 0.215 * k, 0.30 * k, 0.22 * k, POR, rough=0.35)
    for sx in (-1, 1): bl(hx + sx * 0.045 * k, hy + 0.025 * k, z + 0.103 * k, 0.05 * k, 0.062 * k, 0.03 * k, [8, 6, 6]); bl(hx + sx * 0.045 * k, hy + 0.025 * k, z + 0.119 * k, 0.012 * k, 0.012 * k, 0.012 * k, [255, 170, 80], emissive=[255, 150, 60], ei=1.4)
    b(hx, hy - 0.075 * k, z + 0.104 * k, 0.075 * k, 0.010 * k, 0.014, [60, 20, 20])
    for dx, dy, a in ((0.052, -0.035, 0.25), (0.060, -0.085, -0.35), (0.036, 0.095, 0.5)): b(hx + dx * k, hy + dy * k, z + 0.100 * k - abs(dy) * 0.12, 0.008 * k, 0.06 * k, 0.012, [214, 162, 60], [0, 0, a])
    cy(hx, hy + 0.135 * k, z, 0.34 * k, 0.022 * k, [12, 11, 13], r); cy(hx, hy + 0.255 * k, z, 0.215 * k, 0.24 * k, [12, 11, 13], r); cy(hx, hy + 0.165 * k, z, 0.222 * k, 0.04 * k, [140, 18, 26], r)
    return group(n0)
SY = 0.49
SOFA = doll("mom", -1.70, SY, -1.44, True) + doll("riley", -1.32, SY, -1.44, True) + doll("lily", -0.96, SY, -1.44, True) + doll("jamie", -0.60, SY, -1.44, True)
THREE = SOFA[: 0]; n1 = len(extras); THREE = doll("mom", -1.70, SY, -1.44, True) + doll("riley", -1.32, SY, -1.44, True) + doll("lily", -0.96, SY, -1.44, True)
INBED = doll("jamie", -1.12, Y1 + 0.42, -1.40, lie=True)
T_ATTIC = tall(0.12, Y2 + 0.02, -1.15, 0.96); T_HALL = tall(1.22, Y1 + 0.02, -1.25, 1.10, neck=0.0); T_ROOM = tall(-0.50, Y1 + 0.02, -1.18, 1.10, lean=-0.16, neck=-0.06)
# ---- the bin in my room, and him in it
BIN = [-12.6, U, 27.0]
n0 = len(extras)
def at(x, y, z): return [BIN[0] + x, BIN[1] + y, BIN[2] + z]
for k in range(18):
    a = k / 18 * TAU; b(0.62 * math.cos(a), 0.72, 0.62 * math.sin(a), 0.235, 1.44, 0.03, [112, 118, 126], [0, math.pi / 2 - a, 0], rough=0.45)
cy(0, 0.05, 0, 1.24, 0.06, [80, 84, 90])
for k, (x, y, z, w) in enumerate(((-0.20, 1.00, 0.18, 0.5), (0.24, 0.96, -0.16, 0.54), (0.16, 1.02, 0.28, 0.42), (-0.24, 0.98, -0.22, 0.48), (0.0, 0.9, 0.0, 0.7))): bl(x, y, z, w, w * 0.8, w, [226, 224, 216], rough=0.95)
BINS = group(n0)
def at(x, y, z): return [BIN[0] + x, BIN[1] + y, BIN[2] + z]
T_BIN = tall(-0.42, 0.86, 0.12, 0.92, lean=0.62)
def at(x, y, z): return [O[0] + x, O[1] + y, O[2] + z]
ALL4 = HOUSE + SOFA
# ---- the lights: the little rooms' (l), her real room's moon
L_LIV, L_HALL0, L_ROOM, L_HALL1, L_ATTIC = 0, 1, 2, 3, 4
LITTLE = [{"p": at(-0.9, 1.45, -0.7), "col": "#ffc078", "b": 1.9, "r": 3.4}, {"p": at(1.1, 1.6, -0.6), "col": "#ffc078", "b": 1.4, "r": 3.0}, {"p": at(-0.85, Y1 + 1.45, -0.6), "col": "#ffcf96", "b": 1.7, "r": 3.2},
          {"p": at(1.15, Y1 + 1.45, -0.6), "col": "#ffc078", "b": 1.7, "r": 3.2}, {"p": at(0.0, Y2 + 0.95, -0.35), "col": "#ff9a50", "b": 2.0, "r": 3.4}]
ROOMM = [{"p": [26, U + 8.5, 28.4], "col": MOON, "b": 3.2, "r": 26, "decay": 1.0}, {"p": [38.4, U + 8, 20], "col": MOON, "b": 2.0, "r": 20}, {"p": [15, U + 7, 14], "col": COLD, "b": 1.2, "r": 18}]
HALLL = [{"p": [2, U + 10, 27], "col": MOON, "b": 2.0, "r": 30, "decay": 1.1}, {"p": [2, U + 10, -27], "col": MOON, "b": 2.0, "r": 28, "decay": 1.1}, {"p": [3, U + 9, 2], "col": COLD, "b": 1.6, "r": 26}]
HIDE = JUNK + BIG + GLOWS + ["HallCandle", "HallFlame"]
SHOTS = {
    "house": {"center": [28, U + 5, 16], "radius": 26, "lampRadius": 0, "maxLamps": 0, "lights": LITTLE + ROOMM, "hide": HIDE},
    "bin": {"center": [-16, U + 4, 24], "radius": 26, "lampRadius": 0, "maxLamps": 0, "lights": [{"p": [-18, U + 8.5, 28.4], "col": MOON, "b": 4.0, "r": 22, "decay": 1.0}, {"p": [-15, U + 5, 22], "col": "#b4c4ec", "b": 5.0, "r": 16}], "hide": HIDE},
    "front": {"center": [2, G + 5, -8], "radius": 46, "lampRadius": 0, "maxLamps": 0, "lights": [{"p": [2, G + 9, -26], "col": MOON, "b": 2.6, "r": 26}, {"p": [2, G + 9, -4], "col": COLD, "b": 2.0, "r": 24}], "hide": HIDE},
    "hall": {"center": [2, U + 5, 0], "radius": 50, "lampRadius": 0, "maxLamps": 0, "lights": HALLL, "hide": HIDE},
}
def lit(l=1.0, h0=1.0, r=1.0, h1=1.0, a=0.0, moon=1.0): return {"0": l, "1": h0, "2": r, "3": h1, "4": a, "5": moon, "6": moon, "7": moon}
def H(i, c, show, x, **o): return dict(dict(DARK, shot="house", exposure=1.5, lantern=0, glow=0, cam=c, show=show, xli=x), **o)
P = lambda x, y, z: at(x, y, z)
# hook: the house, its lights on; the attic's comes on, stutters: somebody
def s_hook(i, k):
    a = 0.0 if i < 44 else (1.0 if i % 5 < 2 else 0.1) if i < 56 else 1.0
    return H(i, cam(lerp(P(-0.5, 3.0, 8.2), P(0.2, 3.5, 6.4), ease(k)), lerp(P(0.0, 2.35, -1), P(0.0, 2.9, -1), ease(k)), 50, i, 0.5), ALL4 + (T_ATTIC if i >= 44 else []), lit(a=a)), None
shot("hook", 105, s_hook)
def s_card(i, k): return H(i, cam(lerp(P(-0.6, 1.4, 2.6), P(-0.9, 1.25, 1.7), ease(k)), P(-1.15, 0.72, -1.4), 42, i, 0.3), ALL4, lit()), None
shot("card", 120, s_card)
# 1. "night 39: lily's dollhouse looked like our house."
def s_whole(i, k): return H(i, cam(lerp(P(3.4, 4.2, 8.0), P(1.4, 3.6, 7.4), ease(k)), P(0.0, 2.1, -1), 50, i, 0.5), ALL4, lit(moon=1.4)), None
shot("whole", 36, s_whole)
def s_tiny(i, k): return H(i, cam(lerp(P(1.7, Y1 + 1.0, 2.6), P(1.2, Y1 + 0.95, 1.5), ease(k)), P(1.2, Y1 + 0.55, -1.8), 50, i, 0.25), ALL4, lit()), None
shot("tiny", 36, s_tiny)
# 2. "four dolls. four of us."
def s_four(i, k): return H(i, cam(lerp(P(-1.9, 1.15, 1.6), P(-0.5, 1.15, 1.5), ease(k)), P(-1.15, 0.66, -1.4), 46, i, 0.25), ALL4, lit()), None
shot("four", 33, s_four)
# 3. "night 40: there was a fifth. in the attic."
def s_up(i, k): return H(i, cam(lerp(P(0.2, 1.6, 4.6), P(0.1, Y2 + 0.45, 4.0), ease(k)), lerp(P(0, 1.5, -1), P(0.05, Y2 + 0.35, -1), ease(k)), 50, i, 0.4), ALL4 + T_ATTIC, lit(a=0.0)), None
shot("up", 30, s_up)
def s_fifth(i, k): return H(i, cam(P(0.2, Y2 + 0.75, 2.6), P(0.1, Y2 + 0.45, -1), 50, i, 0.4), ALL4 + T_ATTIC, lit(a=0.0 if i < 4 else (1.0 if i % 4 < 2 else 0.15) if i < 13 else 1.0)), None
shot("fifth", 30, s_fifth)
def s_face(i, k): return H(i, cam(lerp(P(0.32, Y2 + 1.12, 0.55), P(0.22, Y2 + 1.10, 0.10), ease(k)), P(0.12, Y2 + 0.98, -1.12), 40, i, 0.12), ALL4 + T_ATTIC, lit(a=0.8)), None
shot("face", 30, s_face)
# 4. "night 41: he was in our hall."
def s_hall(i, k): return H(i, cam(lerp(P(1.35, Y1 + 0.95, 2.9), P(1.25, Y1 + 0.95, 1.6), ease(k)), P(1.22, Y1 + 0.72, -1.3), 48, i, 0.25), ALL4 + T_HALL, lit(a=0.0, r=0.4)), None
shot("hall", 30, s_hall)
def s_real(i, k): return dict(DARK, shot="hall", exposure=3.4, lantern=0, glow=0, cam=cam(lerp([2.2, U + 5.6, -22], [2.1, U + 5.6, -18.5], ease(k)), [1.8, U + 3.6, 6], 60, i, 0.7)), None
shot("real", 30, s_real)
# 5. "so i threw him out."
def s_bin(i, k): return dict(DARK, shot="bin", exposure=3.6, lantern=0, glow=0, show=BINS + T_BIN, cam=cam(lerp([BIN[0] + 1.7, U + 4.6, BIN[2] - 3.4], [BIN[0] + 1.1, U + 3.9, BIN[2] - 2.6], ease(k)), [BIN[0] - 0.15, U + 1.15, BIN[2] + 0.1], 46, i, 0.4)), None
shot("bin", 30, s_bin)
def s_ok(i, k): return H(i, cam(lerp(P(-1.6, 3.4, 7.8), P(-0.6, 3.2, 7.2), ease(k)), P(0.0, 2.2, -1), 50, i, 0.4), ALL4, lit(a=0.7)), None
shot("ok", 30, s_ok)
# 6. "tonight he was back. in my room."
def s_back(i, k): return H(i, cam(lerp(P(0.4, 2.6, 6.8), P(-0.5, Y1 + 0.9, 3.6), ease(k)), P(-0.75, Y1 + 0.6, -1.3), 50, i, 0.4), HOUSE + THREE + INBED + T_ROOM, lit(l=0.0, h0=0.0, h1=0.0, r=1.1, a=0.0)), None
shot("back", 30, s_back)
def s_over(i, k): return H(i, cam(lerp(P(-0.15, Y1 + 0.85, 0.8), P(-0.45, Y1 + 0.85, 0.35), ease(k)), P(-0.78, Y1 + 0.72, -1.4), 48, i, 0.15), HOUSE + THREE + INBED + T_ROOM, lit(l=0.0, h0=0.0, h1=0.0, r=1.1, a=0.0)), None
shot("over", 30, s_over)
# 7. "i looked in its little window." an eye behind it; then over the roof, his face on frame 39 (slot frame 64, 22.15 s)
HB = [O[0] + WX, O[2] - DP]                                                 # behind the little house
def behind(eye_y, z, i, **o):                                               # his face at that height: he stands as deep in the floor as it takes
    p = [HB[0] - 0.14, eye_y - 8.95, z]; return him(p, facing(p, [HB[0] + 0.3, 0, 40]), "Stare", t=1 + i / FPS, K=0, **o)
WIN = at(WX, WY, -DP)
def s_win(i, k):
    c = lerp(P(-0.6, WY + 0.05, 2.2), P(-0.95, WY + 0.02, 0.2), ease(k)); fr = H(i, cam(c, WIN, 46, i, 0.15), HOUSE + THREE + INBED, lit(l=0.0, h0=0.0, h1=0.0, r=0.45, a=0.0, moon=1.2)); fr["glow"] = 0.0
    return fr, None
shot("win", 25, s_win)
def s_eye(i, k):
    if i < 39:
        c = lerp(P(-0.95, WY + 0.02, 0.15), P(-1.0, WY + 0.02, -0.25), ease(i / 30)); on = ease((i - 8) / 8)
        fr = H(i, cam(c, WIN, 44, i, 0.10), HOUSE + THREE + INBED, lit(l=0.0, h0=0.0, h1=0.0, r=0.40, a=0.0, moon=1.2)); fr["glow"] = 0.5 * on
        fr["flash"] = {"i": 0.9 * on, "pos": [WIN[0] + 0.5, WIN[1] + 1.4, WIN[2] - 0.1], "target": [WIN[0], WIN[1], WIN[2] - 1.2], "angle": 0.7}
        y = WIN[1] + (0.10 if i > 7 else 6) - 0.02 * math.sin(i * 0.4); return fr, behind(y, WIN[2] - (1.55 - 0.45 * ease((i - 8) / 14)), i, Look=[0.0, 0.0])
    j = i - 39; q = min(1, 0.45 + j / 7)
    c = [O[0] - 0.7 + 0.1 * math.sin(i * 1.7), U + 5.45 + 0.14 * math.sin(i * 1.9), O[2] + 4.4 + 0.2 * math.sin(i * 2.3)]
    p = [O[0] - 0.6, U - 0.6 - 0.3 * (1 - q), O[2] + 0.2 - 0.6 * (1 - q)]
    fr = H(i, {"pos": c, "look": [O[0] - 0.65, U + 8.3 + 0.1 * math.sin(i * 2.9), p[2] + 0.3], "fov": 62 - 20 * q, "roll": 0.08 * math.sin(i * 2.1)}, HOUSE + THREE + INBED, lit(l=0.0, h0=0.0, h1=0.0, r=0.3, a=0.0), exposure=1.35, lantern=10, glow=0.6)
    fr["flash"] = {"i": 2.2, "pos": [c[0] + 0.3, c[1] - 0.9, c[2]], "target": [p[0], U + 7.0, p[2]], "angle": 0.6}
    return fr, him(p, facing(p, c), "Reach", t=1 + i / FPS, Scream=min(1, 0.35 + j * 0.22), Duck=0.55, Look=[0, -0.15])
shot("eye", 50, s_eye)
def s_run(i, k):                                                            # the front hall, for the door
    c = [1.4 + 0.3 * math.sin(i * 1.7), G + 5.4 + 0.22 * math.sin(i * 2.3), -4.0 - 19.0 * k]; p = [1.6, G, 11.0 - 22.0 * k]
    return dict(DARK, shot="front", exposure=1.9, lantern=16, glow=1.3, cam={"pos": c, "look": [1.6, G + 5.2, p[2]], "fov": 60, "roll": 0.06 * math.sin(i * 0.9)}), him(p, facing(p, c), "Chase", phase=k * 4.0 * TAU, t=i / FPS)
shot("run", 30, s_run)
R.write(SHOTS)
