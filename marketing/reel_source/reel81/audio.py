# The track for reel 81: "Guest Room" — original, synthesized here (no samples): a slow liminal lullaby. Warm detuned pads through a
# long dark hall, a felt piano and a music box half remembered, tape wow and hiss; B minor / D, 93.5 bpm, one bar = one cut
# (77 frames). The bottom drops out as he bows; one hit as he reaches you; then the lullaby comes back as if nothing happened.
import numpy as np, wave, json, sys
SR = 44100; FPS = 30
N = int(23.45 * SR); BAR = 77 / FPS; T0 = 10 / FPS     # the bars: 10, 87, 164, 241, 318, 395, 472, 549, 626 (frames)
rng = np.random.default_rng(81)
L = np.zeros((N, 2)); WET = np.zeros((N, 2)); DRY2 = np.zeros((N, 2))
hz = lambda m: 440 * 2 ** ((m - 69) / 12)
def put(buf, x, t, g=1.0, pan=0.0):
    i = int(t * SR); 
    if i < 0: x = x[-i:]; i = 0
    n = min(len(x), N - i)
    if n <= 0: return
    buf[i:i+n, 0] += x[:n] * g * np.cos((pan + 1) * np.pi / 4); buf[i:i+n, 1] += x[:n] * g * np.sin((pan + 1) * np.pi / 4)
def lp(x, fc):                      # gentle FFT low-pass
    F = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR); return np.fft.irfft(F / (1 + (f / fc) ** 4) ** .5, len(x))
def bp(x, a, b):
    F = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR); return np.fft.irfft(F * (1 / (1 + (a / np.maximum(f, 1)) ** 4) ** .5) / (1 + (f / b) ** 4) ** .5, len(x))
def pad(m, d, fc=1900):
    n = int(d * SR); t = np.arange(n) / SR; x = np.zeros(n)
    for c in (-7, 0, 6):
        f = hz(m + c / 100); ph = 2 * np.pi * f * t + 1.2 * np.sin(2 * np.pi * (0.19 + c * .006) * t + c)
        for k in range(1, 9): x += np.sin(k * ph + c * k) / k ** 1.7
    a = np.clip(t / 0.9, 0, 1) ** 1.5 * np.clip((d - t) / 1.1, 0, 1) ** 1.2
    return lp(x * a, fc) / 5
def piano(m, d=2.6, v=1.0):        # felt: soft hammer, few partials
    n = int(d * SR); t = np.arange(n) / SR; f = hz(m); x = np.zeros(n)
    for k in range(1, 7): x += np.sin(2 * np.pi * f * k * np.sqrt(1 + 4e-4 * k * k) * t) * np.exp(-t * (1.1 + .75 * k)) / k ** 1.5
    x += lp(rng.normal(0, 1, n), 900) * np.exp(-t * 60) * .25
    return x * np.clip(t / .006, 0, 1) * v
def box(m, d=2.2):                 # music box
    n = int(d * SR); t = np.arange(n) / SR; f = hz(m)
    return (np.sin(2*np.pi*f*t) * np.exp(-t*2.4) + .35*np.sin(2*np.pi*f*2.76*t)*np.exp(-t*5) + .12*np.sin(2*np.pi*f*5.4*t)*np.exp(-t*12)) * np.clip(t/.002, 0, 1)
bar = lambda b: T0 + b * BAR
# Gmaj9 | Dmaj7/F# | Em9 | Bm9   (two rounds)
CH = [([43, 55, 59, 62, 66, 69]), ([42, 54, 57, 62, 66, 69]), ([40, 52, 59, 62, 66, 67]), ([35, 54, 59, 61, 62, 66])]
MEL = [[(0, 78), (1.5, 76), (2, 74), (3, 69)], [(0, 73), (1, 74), (2.5, 69)], [(0, 71), (1.5, 74), (2, 78), (3.5, 76)], [(0, 74), (2, 73)]]
BT = BAR / 4
put(WET, pad(43, 2.2, 700), -0.5, .5)
for b in range(-1, 9):
    c = CH[b % 4] if b >= 0 else CH[3]
    t = bar(b)
    if b == 4: g = .55              # he bows: only the low note and the room
    else: g = 1.0
    for j, m in enumerate(c[1:] if b != 4 else c[1:3]):
        put(WET, pad(m, BAR + 1.4), t - .35, .34 * g, (-.7, .6, -.3, .4, 0)[j % 5]); put(L, pad(m, BAR + 1.4), t - .35, .10 * g, (.5, -.5, .2, -.2, 0)[j % 5])
    n = int((BAR + .5) * SR); tt = np.arange(n) / SR; f = hz(c[0])
    put(L, (np.sin(2*np.pi*f*tt) + .3*np.sin(4*np.pi*f*tt)) * np.clip(tt/.12, 0, 1) * np.clip((BAR + .5 - tt)/.6, 0, 1), t, .21 if b >= 0 else .11)
    if b >= 0 and b != 4:
        for j, (bt, m) in enumerate(MEL[b % 4]):
            tm = t + bt * BT + rng.uniform(-.012, .012)
            put(WET, piano(m - 12), tm, .62, -.25); put(L, piano(m - 12), tm, .36, -.25)
            if b >= 2: put(WET, box(m + 12), tm + .01, .22, .45)
        for j in range(8):          # a slow, sleepy arpeggio
            m = c[1 + (0, 2, 3, 4, 3, 2, 4, 1)[j]] + 12
            put(WET, box(m, 1.4), t + j * BT / 2, .12, .6 * (-1) ** j)
    if b == 4:                      # the melody trying to go on, wrong
        for bt, m in ((0, 78), (.75, 77)): put(WET, box(m, 2.6), t + bt * BT, .16, .2)
# reverb: a long dark hall
n = int(4.6 * SR); t = np.arange(n) / SR
def ir(seed):
    r = np.random.default_rng(seed).normal(0, 1, n); return (bp(r, 180, 2600) * np.exp(-t * 1.35) + bp(np.random.default_rng(seed + 9).normal(0, 1, n), 200, 900) * np.exp(-t * .8) * .6) * np.clip(t / .03, 0, 1)
def conv(x, h):
    m = 1 << int(np.ceil(np.log2(len(x) + len(h)))); return np.fft.irfft(np.fft.rfft(x, m) * np.fft.rfft(h, m), m)[:len(x)]
irs = [ir(1), ir(2)]; E = np.sqrt((irs[0] ** 2).sum())
def hall(b): return np.stack([conv(b[:, c], irs[c]) / E for c in (0, 1)], 1)
mus = L + WET * .35 + hall(WET) * 1.15
# the music dies under the bow and comes back after the scare
tm = np.arange(N) / SR
def auto(pts): return np.interp(tm, [p[0] for p in pts], [p[1] for p in pts])
fr = lambda f: f / FPS
mus *= auto([(0, 0), (.6, 1), (fr(318), 1), (fr(330), .8), (fr(362), .5), (fr(368), .0), (fr(393), 0), (fr(397), 1.0), (fr(640), 1), (23.0, .0), (24, 0)])[:, None]
# tape: wow + flutter + hiss + a little crackle
wow = tm + .0011 * np.sin(2*np.pi*.55*tm) + .00022 * np.sin(2*np.pi*5.1*tm + 1)
mus = np.stack([np.interp(wow, tm, mus[:, c]) for c in (0, 1)], 1)
mus = np.stack([lp(mus[:, c], 7500) for c in (0, 1)], 1)
FX = np.zeros((N, 2)); FW = np.zeros((N, 2))
hiss = bp(rng.normal(0, 1, N), 900, 6000) * .0042
wind = bp(rng.normal(0, 1, N), 120, 480); wind /= np.abs(wind).max()
wg = auto([(0, 1), (fr(80), 1), (fr(95), .12), (fr(545), .12), (fr(552), 1), (fr(620), .8), (fr(660), 0), (24, 0)]) * (.75 + .25*np.sin(2*np.pi*.21*tm))
FX += (hiss * auto([(0, 1), (22.6, 1), (23.3, 0), (24, 0)]) + wind * wg * .10)[:, None]
for _ in range(120): put(FX, rng.normal(0, 1, 40) * np.exp(-np.arange(40) / 6), rng.uniform(0, 23), .012 * rng.random(), rng.uniform(-1, 1))
# small sounds: the attic hatch creaks, his steps, the lantern's handle, a joint as he bows
def creak(d, f0, f1, s):
    n = int(d * SR); t = np.arange(n) / SR; f = np.interp(t, [0, d*.6, d], [f0, f1, f0*.8]); ph = np.cumsum(f) / SR
    x = (np.mod(ph, 1) < .06) * 1.0 + rng.normal(0, .02, n); x = bp(x - x.mean(), 350, 2600); return x / np.abs(x).max() * np.sin(np.pi*t/d) ** .7 * (1 + .4*np.sin(2*np.pi*7*t + s))
def step(v):
    n = int(.35 * SR); t = np.arange(n) / SR; return (np.sin(2*np.pi*(70 - 40*t)*t) * np.exp(-t*22) + bp(rng.normal(0, 1, n), 300, 1800) * np.exp(-t*70) * .8) * v
def clink(v):
    n = int(.6 * SR); t = np.arange(n) / SR; return sum(np.sin(2*np.pi*f*t) * np.exp(-t*d) for f, d in ((1830, 14), (2710, 18), (4120, 26))) * v
put(FX, creak(1.1, 46, 74, 0), fr(243), .13, .2); put(FW, creak(1.1, 46, 74, 0), fr(243), .10, .2)
for f_ in (283, 300, 316): put(FX, step(.5), fr(f_), .5, .3); put(FW, step(.5), fr(f_), .4, .3); put(FW, clink(.05), fr(f_ + 2), .5, .4)
put(FX, creak(1.0, 30, 44, 2), fr(326), .10, 0); put(FW, clink(.08), fr(330), .6, 0)
# the lights go (a breaker), a breath of nothing, then he's running: steps doubling up, the riser, the hit
n = int(.12 * SR); t = np.arange(n) / SR
put(FX, bp(rng.normal(0, 1, n), 200, 3000) * np.exp(-t * 55), fr(368), .9)
for f_, v in ((373, .7), (376.6, .85), (380, 1), (383, 1.15), (385.5, 1.3)): put(FX, step(v), fr(f_), .8); put(FW, clink(.10), fr(f_ + 1), .6)
d = 14 / FPS; n = int(d * SR); t = np.arange(n) / SR
put(FX, bp(rng.normal(0, 1, n), 300, 5000) * (t / d) ** 2.2, fr(373), .32)
HIT = fr(386); d = 9.5 / FPS; n = int(d * SR); t = np.arange(n) / SR
def saw(f): return 2 * np.mod(np.cumsum(f) / SR, 1) - 1
sc = np.zeros(n)
for r_, g in ((1, 1), (1.06, .9), (1.414, .8), (2.03, .7), (2.9, .5)):
    f = (620 + 260 * np.exp(-t * 9) + 45 * np.sin(2*np.pi*31*t) + 70 * np.sin(2*np.pi*11*t)) * r_; sc += saw(f) * g
sc = np.tanh((bp(sc, 500, 5200) + bp(rng.normal(0, 1, n), 900, 6000) * 1.1) * 1.3)
boom = np.sin(2*np.pi*(34*t + 3.2*(1 - np.exp(-t*24)))) * np.exp(-t*3)
put(DRY2, sc * np.clip(t/.004, 0, 1) * np.clip((d - t)/.012, 0, 1), HIT, .62); put(DRY2, boom, HIT, .95)
# after it: a hard cut; a low thud on the name, a soft one on the end card
def thud(f0, dd, v):
    n = int(dd * SR); t = np.arange(n) / SR; return np.sin(2*np.pi*(f0*t + 1.8*(1 - np.exp(-t*18)))) * np.exp(-t*2.2) * v
put(FX, thud(37, 2.2, 1), fr(472), .34); put(FW, thud(55, 1.2, 1), fr(472), .25)
put(FX, thud(31, 2.4, 1), fr(619), .42); put(FW, thud(46, 1.4, 1), fr(619), .3)
put(FX, bp(rng.normal(0, 1, 2600), 1200, 5000) * np.exp(-np.arange(2600) / 160), fr(587), .10, 0)   # the upstairs light clicks out
mus *= .155 / np.sqrt((mus[int(3*SR):int(10*SR)] ** 2).mean())
fxw = hall(FW) * .8; fxw *= auto([(0, 1), (fr(395), 1), (fr(396), .4), (24, 1)])[:, None]
out = mus + FX + fxw + DRY2
out = np.tanh(out * 1.05) * .93
out[-int(.05*SR):] *= np.linspace(1, 0, int(.05*SR))[:, None]
w = wave.open(sys.argv[1] if len(sys.argv) > 1 else 'reel_audio.wav', 'wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
w.writeframes((out * 32767).astype('<i2').tobytes()); w.close()
for a in range(0, 23, 1): print(a, round(float(np.sqrt((out[a*SR:(a+1)*SR] ** 2).mean())), 3), round(float(np.abs(out[a*SR:(a+1)*SR]).max()), 2), end=' | ')
