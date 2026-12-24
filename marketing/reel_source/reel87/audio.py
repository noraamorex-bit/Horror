# Reel 87 (#13 of the new run) audio: the #2 track, unchanged (same seed, same cut times), plus a pace layer (a hit on every quick
# cut, a heartbeat that speeds up) and the reel's own sounds.
import numpy as np, wave, math

SR = 48000
DUR = 29.5
N = int(SR * DUR)
rng = np.random.default_rng(23)
L = np.zeros(N); R = np.zeros(N)

def tt(d): return np.arange(int(SR * d)) / SR
def noise(d): return rng.standard_normal(int(SR * d))

def filt(x, lo=None, hi=None, order=2):
    # FFT band filter with smooth (Butterworth-like) magnitude response
    n = len(x)
    if n == 0: return x
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(n, 1 / SR)
    g = np.ones_like(f)
    if hi: g *= 1 / np.sqrt(1 + (f / hi) ** (2 * order))
    if lo: g *= 1 / np.sqrt(1 + (lo / np.maximum(f, 1e-3)) ** (2 * order))
    return np.fft.irfft(X * g, n)

def env_ad(n, a, d):
    na = max(1, int(SR * a)); e = np.ones(n)
    e[:na] = np.linspace(0, 1, na)
    e[na:] = np.exp(-np.arange(n - na) / (SR * d))
    return e

def put(sig, t, gain=1.0, pan=0.0):
    i = int(t * SR)
    if i >= N: return
    s = sig[: N - i] * gain
    l = math.cos((pan + 1) * math.pi / 4); r = math.sin((pan + 1) * math.pi / 4)
    L[i:i + len(s)] += s * l * 1.414; R[i:i + len(s)] += s * r * 1.414

def fade_curve(t0, t1, v0, v1):
    # gain curve over the whole timeline
    g = np.ones(N)
    return g

def gain_env(points):
    # piecewise-linear gain over the timeline: [(t, g), ...]
    ts = np.array([p[0] for p in points]); gs = np.array([p[1] for p in points])
    return np.interp(np.arange(N) / SR, ts, gs)

# ---------------------------------------------------------------- one-shots
def boom(d=2.2, f0=95, f1=32):
    t = tt(d)
    f = f1 + (f0 - f1) * np.exp(-t * 4)
    s = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.7)
    s += 0.6 * filt(noise(d), hi=180) * np.exp(-t / 0.25)
    s += 0.5 * filt(noise(d), lo=2000) * np.exp(-t / 0.03)
    return np.tanh(1.6 * s)

def sting(d=2.6, base=233):
    t = tt(d)
    parts = [1, 1.335, 2.004, 2.53, 4.47, 5.9]
    s = sum(np.sin(2 * np.pi * base * p * t + i) * (0.6 / (1 + i * 0.5)) * np.exp(-t / (1.4 - i * 0.15)) for i, p in enumerate(parts))
    s += 0.4 * filt(noise(d), lo=3000) * np.exp(-t / 0.15)
    return s * env_ad(len(t), 0.003, 9)

def thunder(d=4.0):
    t = tt(d)
    s = filt(noise(d), hi=380, order=3) * (np.exp(-t / 1.4) * (1 - np.exp(-t / 0.02)))
    crack = filt(noise(d), lo=800, hi=6000) * np.exp(-t / 0.08)
    rumble = filt(noise(d), hi=90) * np.exp(-t / 2.2) * 1.5
    return np.tanh(2.2 * (s * 2.5 + crack * 0.9 + rumble))

def click(d=0.03, lo=2500):
    return filt(noise(d), lo=lo) * np.exp(-tt(d) / 0.006)

def tick():
    t = tt(0.25)
    return np.sin(2 * np.pi * 1300 * t) * np.exp(-t / 0.01) + 0.6 * click(0.25) * 0.5

def crack():
    t = tt(0.18)
    return np.tanh(3 * (filt(noise(0.18), lo=600, hi=5000) * np.exp(-t / 0.02) + np.sin(2 * np.pi * 140 * t) * np.exp(-t / 0.03)))

def buzz(d):
    t = tt(d)
    saw = 2 * ((t * 120) % 1) - 1
    gate = (rng.random(len(t)) < 0.002).astype(float)
    gate = np.convolve(gate, np.ones(900), 'same').clip(0, 1)
    return filt(saw, hi=3000) * (0.4 + 0.6 * gate) + 0.5 * filt(noise(d), lo=3000) * gate

def powerdown():
    t = tt(1.2)
    f = 30 + 190 * np.exp(-t * 4)
    s = (2 * ((np.cumsum(f) / SR) % 1) - 1) * np.exp(-t / 0.5) * 0.6
    s = filt(s, hi=1800)
    s += boom(1.2, 70, 30) * 0.8
    return s

def phone_buzz():
    t = tt(0.9)
    sq = np.sign(np.sin(2 * np.pi * 165 * t))
    gate = ((t % 0.3) < 0.18).astype(float)
    return filt(sq, hi=900) * gate * np.exp(-t / 2) * 0.5

def footstep(heavy=1.0):
    d = 0.35; t = tt(d)
    s = np.sin(2 * np.pi * (48 + 30 * np.exp(-t * 30)) * t) * np.exp(-t / 0.09)
    s += 0.7 * filt(noise(d), hi=500) * np.exp(-t / 0.05)
    s += 0.25 * filt(noise(d), lo=1500, hi=5000) * np.exp(-t / 0.015)
    return np.tanh(1.8 * s * heavy)

def creak():
    d = 0.6; t = tt(d)
    f = 170 + 60 * np.sin(2 * np.pi * 2.3 * t) + 25 * rng.standard_normal(len(t)).cumsum() / 4000
    s = (2 * ((np.cumsum(f) / SR) % 1) - 1)
    s = filt(s, lo=300, hi=1600) * env_ad(len(t), 0.05, 0.3)
    return s * 0.5

def heartbeat():
    t = tt(0.5)
    lub = np.sin(2 * np.pi * 52 * t) * np.exp(-t / 0.07) * (1 - np.exp(-t / 0.004))
    dub = np.zeros_like(t); k = int(0.24 * SR)
    t2 = t[: len(t) - k]
    dub[k:] = 0.7 * np.sin(2 * np.pi * 44 * t2) * np.exp(-t2 / 0.06)
    return np.tanh(2.5 * (lub + dub))

def breath(inhale=True, d=0.9):
    t = tt(d)
    s = filt(noise(d), lo=500, hi=3500 if inhale else 2200) * np.sin(np.pi * t / d) ** 2
    return s * 0.35

def his_breath(d=1.6):
    t = tt(d)
    s = filt(noise(d), lo=120, hi=900) * np.sin(np.pi * t / d) ** 3
    return s * 0.7

def door_bang():
    t = tt(1.2)
    return np.tanh(2.5 * (boom(1.2, 120, 45) * 0.8 + filt(noise(1.2), lo=200, hi=3000) * np.exp(-t / 0.06)))

def scream(d=1.6):
    t = tt(d)
    out = np.zeros_like(t)
    for i, f0 in enumerate([392, 415, 587, 622, 880, 933]):
        glide = f0 * (1 + 0.25 * np.exp(-t * 3) - 0.18 * t / d)
        vib = 1 + 0.02 * np.sin(2 * np.pi * (6.5 + i) * t)
        ph = np.cumsum(glide * vib) / SR
        out += (2 * (ph % 1) - 1) / (1 + 0.3 * i)
    out = filt(out, lo=300, hi=4200)
    out += 0.6 * filt(noise(d), lo=1500, hi=7000)
    out *= env_ad(len(t), 0.02, 0.9)
    return np.tanh(3.0 * out) * 0.8

def music_box(freq, d=1.8):
    t = tt(d)
    s = np.sin(2 * np.pi * freq * t) + 0.35 * np.sin(2 * np.pi * freq * 2.01 * t) + 0.12 * np.sin(2 * np.pi * freq * 3.98 * t)
    return s * np.exp(-t / 0.55) * (1 - np.exp(-t / 0.002)) * 0.22

def riser(d):
    t = tt(d)
    f = 80 * (1 + 10 * (t / d) ** 2)
    s = np.sin(2 * np.pi * np.cumsum(f) / SR) * 0.3 + filt(noise(d), lo=1500) * (t / d) ** 2 * 0.6
    return s * (t / d) ** 1.5


def door_creak(d=1.7):
    t = tt(d)
    f = 120 + 70 * (t / d) + 30 * np.sin(2 * np.pi * 1.7 * t) + 12 * np.sin(2 * np.pi * 7.3 * t)
    ph = np.cumsum(f) / SR
    s = (2 * (ph % 1) - 1) * (0.6 + 0.4 * (rng.random(len(t)) < 0.5))
    s = filt(s, lo=250, hi=2200) * env_ad(len(t), 0.15, 0.9) * np.sin(np.pi * np.clip(t / d, 0, 1)) ** 0.5
    return s * 0.7

def door_yank():
    t = tt(1.0)
    s = boom(1.0, 150, 45) * 0.9 + filt(noise(1.0), lo=300, hi=4000) * np.exp(-t / 0.05) * 1.2
    return np.tanh(2.4 * s)

def exhale(d=1.4):
    t = tt(d)
    return filt(noise(d), lo=300, hi=1800) * np.sin(np.pi * t / d) ** 1.5 * 0.45

def hum_glitch(d=0.6):
    t = tt(d)
    return filt(noise(d), lo=2500, hi=9000) * (rng.random(len(t)) < 0.3) * np.exp(-t / 0.3) * 0.4


def knock(heavy=1.0):
    t = tt(0.4)
    s = np.sin(2 * np.pi * (90 + 60 * np.exp(-t * 40)) * t) * np.exp(-t / 0.07) + 0.6 * filt(noise(0.4), lo=300, hi=2500) * np.exp(-t / 0.025)
    return np.tanh(2 * s * heavy)

def hum(d):
    t = tt(d)
    return (np.sin(2 * np.pi * 60 * t) + 0.5 * np.sin(2 * np.pi * 120 * t) + 0.2 * np.sin(2 * np.pi * 180 * t)) * 0.25 * np.clip(t / 0.2, 0, 1)

def scratch(d=0.5):
    t = tt(d)
    return filt(noise(d), lo=1800, hi=7000) * (0.5 + 0.5 * np.sin(2 * np.pi * 9 * t)) ** 2 * np.sin(np.pi * t / d) * 0.4

def whoosh(d=1.6):
    t = tt(d)
    return filt(noise(d), lo=150, hi=1200) * np.sin(np.pi * t / d) ** 2 * 0.5

import json
cuts = json.load(open("edit.json"))["cuts"]
BPM = 146; B = 60 / BPM; T0 = cuts[1]          # the beat drops with the rating card
def kick808(d=0.9, f0=52):
    t = tt(d); f = f0 * (1 + 1.6 * np.exp(-t * 40))
    s = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.42)
    return np.tanh(2.2 * s)
def clap():
    t = tt(0.3); s = np.zeros_like(t)
    for k, dl in enumerate([0, 0.011, 0.022]):
        i = int(dl * SR); n = filt(noise(0.3), lo=900, hi=6000)
        s[i:] += n[: len(t) - i] * np.exp(-t[: len(t) - i] / (0.012 if k < 2 else 0.12))
    return s * 0.8
def hat(open_=False):
    d = 0.25 if open_ else 0.06; t = tt(d)
    return filt(noise(d), lo=7000) * np.exp(-t / (0.08 if open_ else 0.015)) * 0.35
def bell(freq, d=1.4):
    t = tt(d)
    s = np.sin(2 * np.pi * freq * t) + 0.5 * np.sin(2 * np.pi * freq * 2.76 * t) * np.exp(-t / 0.3) + 0.25 * np.sin(2 * np.pi * freq * 5.4 * t) * np.exp(-t / 0.15)
    return s * np.exp(-t / 0.6) * 0.2
def whoosh_pop():
    t = tt(0.18); return (filt(noise(0.18), lo=1500, hi=8000) * np.exp(-t / 0.04) * 0.5 + np.sin(2 * np.pi * 680 * t) * np.exp(-t / 0.03) * 0.3)

# ---- intro: drone, the hatch knocking, a music box
t_all = np.arange(N) / SR
drone = (np.sin(2 * np.pi * 55 * t_all) + 0.7 * np.sin(2 * np.pi * 55.4 * t_all + 1) + 0.3 * np.sin(2 * np.pi * 82.6 * t_all)) * 0.12
drone_g = gain_env([(0, 0), (0.3, 1), (3.4, 1), (3.5, 0.35), (22.0, 0.35), (22.1, 1), (23.4, 1), (23.5, 0.3), (29.5, 0)])
L += drone * drone_g; R += drone * drone_g
put(creak(), 0.6, 0.5); put(boom(1.2, 120, 40), 2.3, 0.7)
for i, fq in enumerate([659.3, 587.3, 523.3, 493.9, 523.3]):
    put(music_box(fq, 1.6), 0.25 + i * 0.45, 0.7, 0.2 * math.sin(i))
put(riser(1.0), 2.5, 0.5)
# ---- the beat: half-time trap at 140 bpm
MEL = [415.3, 0, 311.1, 0, 370.0, 0, 349.2, 311.1, 466.2, 0, 415.3, 0, 370.0, 349.2, 311.1, 0]   # eerie, minor
bar = 4 * B
nbar = int((29.4 - T0) / bar) + 1
for b in range(nbar):
    t0 = T0 + b * bar
    end_soft = t0 > cuts[10] + 0.5
    duck_mid = cuts[8] + 1.9 <= t0 <= cuts[10]           # silence before the scares
    if duck_mid:
        continue
    put(kick808(), t0, 0.95 if not end_soft else 0.6)
    put(kick808(0.6), t0 + 2.5 * B, 0.7 if not end_soft else 0.45)
    put(clap(), t0 + 2 * B, 0.8)
    for k in range(8):
        if not end_soft or k % 2 == 0:
            put(hat(open_=(k == 7)), t0 + k * B / 2, 0.6)
    for k in (5, 13):                                    # hat rolls
        for r in range(3):
            put(hat(), t0 + k * B / 4 + r * B / 12, 0.4)
    for k, fq in enumerate(MEL):
        if fq and (b % 2 == 0 or k < 8):
            put(bell(fq), t0 + k * B / 4, 0.55, 0.25 * math.sin(k))
# ---- the card: a pop with each line
for d in (0.35, 1.05, 1.75, 2.45):
    put(whoosh_pop(), T0 + d, 0.8)
put(boom(1.6, 110, 32), T0, 1.0)
# ---- the montage: a hit on every cut, the run, the scares
for c in cuts[2:8]:
    put(boom(0.6, 140, 50), c, 0.55)
put(riser(1.1), cuts[3] - 1.0, 0.5)
put(creak(), cuts[3] + 0.1, 0.6)
put(heartbeat(), cuts[5] + 0.2, 0.7); put(heartbeat(), cuts[5] + 0.8, 0.7)
put(his_breath(1.6), cuts[6] + 0.2, 0.8)
put(sting(2.0, 155), cuts[7], 0.4)
s1 = cuts[8] + 2.15
put(boom(1.8, 150, 34), s1, 1.0); put(scream(1.0), s1, 1.0); put(sting(1.2, 311), s1, 0.5)
put(boom(1.4, 160, 34), cuts[9], 1.0); put(scream(0.7), cuts[9], 0.8)
# ---- (high pace) a hit on every quick cut inside a caption, a heartbeat speeding up through the montage
import json as _json
_ed = _json.load(open("edit.json"))
for _j, _fr in enumerate(_ed["frames"]):
    if _fr.get("jolt") == 0:
        put(boom(0.45, 170, 55), _j / 30, 0.5); put(click(0.02, 1800), _j / 30, 0.35)
_t, _bpm = cuts[2] + 0.1, 92.0
while _t < cuts[8] + 1.7:
    put(heartbeat(), _t, 0.32 + 0.25 * (_t - cuts[2]) / (cuts[8] + 1.7 - cuts[2]))
    _t += 60.0 / _bpm
    _bpm = min(150.0, _bpm + 4.2)
# (#13) the reel's own sounds: a camera's old flash whenever he's in the photo, the fire, the glass
import os
_W = os.environ.get("REEL_SCRATCH", "/tmp/claude-0/s/918918592775/scratchpad") + "/reel87"
_sh = {s["name"]: s["start"] for s in json.load(open(_W + "/shots.json"))}
def when(name, f): return (_sh[name] + f) / 30
def flashbulb():                                                        # the shutter, the bulb's pop, its whine charging up again
    t = tt(1.1); s = .9 * filt(noise(1.1), lo=1200, hi=7000) * np.exp(-t / .012); q = int(.055 * SR); s[q:] += .7 * filt(noise(1.1), lo=900, hi=5200)[:-q] * np.exp(-t[:-q] / .018)
    return np.tanh(1.6 * s) + .05 * np.sin(2 * np.pi * np.cumsum(2300 + 4200 * (1 - np.exp(-t / .5))) / SR) * np.clip(t / .15, 0, 1) * np.exp(-t / .7)
def fire_s(d):
    t = tt(d); s = .5 * filt(noise(d), lo=60, hi=420) + .16 * filt(noise(d), lo=700, hi=3000) * (.7 + .3 * np.sin(2 * np.pi * 5.1 * t))
    for _ in range(int(d * 26)):
        a = int(rng.random() * (len(t) - 900)); m = int(120 + rng.random() * 600); s[a:a + m] += rng.standard_normal(m) * np.exp(-np.arange(m) / (m * .18)) * (.3 + .9 * rng.random() ** 3)
    return s * np.clip(t / .08, 0, 1) * np.clip((d - t) / .15, 0, 1) * .75
def ring_glass(f=1460.0, d=2.4):                                        # a finger round a glass
    t = tt(d); return (np.sin(2 * np.pi * f * t + 1.2 * np.sin(2 * np.pi * 5.2 * t)) + .4 * np.sin(2 * np.pi * f * 2.76 * t)) * np.sin(np.pi * np.clip(t / d, 0, 1)) ** 2 * .16
_g = np.ones(N)
def dip(a, b, k):
    global _g
    _g *= gain_env([(0, 1), (max(.001, a - .06), 1), (a, k), (b, k), (b + .12, 1), (DUR, 1)])
dip(when("burn", 0), when("ash", 29), .55); dip(when("before", 0), when("before", 30), .5); dip(when("glass", 0), when("turn", 37), .28)
L *= _g; R *= _g
for nm, g in (("hook", .8), ("night1", .7), ("arch", .9), ("night2", .8), ("near", .95), ("back", .7), ("hand", .95)): put(flashbulb(), when(nm, 1), g)
put(ring_glass(1108, 1.3), when("before", 0), .9)
put(fire_s(2.1), when("burn", 0), 1.0); put(whoosh(1.0), when("burn", 0), .7); put(whoosh(.8), when("ash", 0), .6)
put(sting(1.2, 175), when("hand", 0), .45); put(exhale(1.5), when("empty", 0), .5)
put(ring_glass(1244, 2.0), when("glass", 3), 1.3); put(ring_glass(1318, 1.8), when("glass", 9), 1.1, .3)
put(his_breath(1.3), when("glass", 12), .8, -.2); put(whoosh(.7), when("turn", 5), .6)
for _k in (.6, .95): put(heartbeat(), when("turn", 0) + _k, .45)
# ---- end card
put(boom(2.0, 90, 30), cuts[10], 0.8)
for d in (0.25, 0.6, 0.95, 1.5):
    put(whoosh_pop(), cuts[10] + d, 0.7)

L = np.tanh(L * 1.1) / np.tanh(1.1); R = np.tanh(R * 1.1) / np.tanh(1.1)
peak = max(np.max(np.abs(L)), np.max(np.abs(R)))
L *= 0.9 / peak; R *= 0.9 / peak
fade = gain_env([(0, 1), (28.9, 1), (29.5, 0)])
L *= fade; R *= fade
data = (np.stack([L, R], 1) * 32767).astype(np.int16)
with wave.open("reel_audio.wav", "wb") as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes(data.tobytes())
print("wrote reel_audio.wav")
