# Reel 91 — "ROBLOX HORROR GAMES YOU CAN'T PLAY ALONE #17": the dollhouse. #2's format, look and music; every slot keeps #2's length, so
# the cuts and #2's track land the same. Inner cuts are jolts (fr.jolt). Writes edit.json for tools/comp_cantplay.mjs.
import json, os

S = os.environ.get("REEL_SCRATCH", "/tmp/claude-0/s/918918592775/scratchpad")
FPS = 30
R = "reel91"
shots = {s["name"]: (s["start"], s["n"]) for s in json.load(open(f"{S}/{R}/shots.json"))}
SLOTS = [
    (["hook"], "hook", ""),
    (["card"], "card", ""),
    (["whole", "tiny"], "clip", "night 39: lily's dollhouse looked like our\u00a0house."),
    (["four"], "clip", "four dolls. four of\u00a0us."),
    (["up", "fifth", "face"], "clip", "night 40: there was a fifth. in the\u00a0attic."),
    (["hall", "real"], "clip", "night 41: he was in our\u00a0hall."),
    (["bin", "ok"], "clip", "so i threw him\u00a0out."),
    (["back", "over"], "clip", "tonight he was back. in my\u00a0room."),
    (["win", "eye"], "clip", "i looked in its little\u00a0window."),
    (["run"], "clip", "RUN."),
    (["card"], "end", ""),
]
def bright(x, q):                                      # (the clip filter adds its own contrast; its default 1.45 burns the lights out)
    if x == "eye": return 1.2 if q < 39 else 1.1
    return {"hook": 1.1, "card": 1.0, "whole": 1.15, "tiny": 1.0, "four": 1.0, "up": 1.1, "fifth": 1.1, "face": 1.05, "hall": 1.0, "real": 1.5, "bin": 1.4, "ok": 1.1, "back": 1.15, "over": 1.05, "win": 1.2, "run": 1.1}.get(x, 1.2)
CAM = {}
out, lens = [], []
for names, section, cap in SLOTS:
    n = 180 if section == "end" else sum(shots[x][1] for x in names)
    lens.append(n)
    seq = []
    for j, x in enumerate(names):
        a, m = shots[x]
        for q in range(m):
            seq.append((x, a, q, j > 0 and q == 0))
    for i in range(n):
        if section == "card":
            x, a, q, _ = seq[int(i * 0.64)]                      # slow motion
            src = a + q
        elif section == "end":
            p = int(i * 0.6) % 220
            x, src = "card", shots["card"][0] + (p if p < 110 else 220 - p)
        else:
            x, a, q, _ = seq[i]
            src = a + q
        fr = {"src": f"{S}/{R}/post/{src:04d}.png", "section": section, "cap": cap, "k": i / max(1, n - 1), "i": i}
        if section == "hook": fr["bright"] = 1.5
        if section == "card": fr["bright"] = 1.0
        if section == "end": fr["bright"] = 0.9
        if section == "clip":
            fr["bright"] = bright(x, q)
        if section == "clip" and x in CAM:
            lab, clock, rain, date = CAM[x]
            fr["cam"] = {"label": lab, "clock": clock, "rain": rain, "date": date}
            fr["bright"] = 1.05
        if section == "clip" and len(names) > 1:
            starts = [sum(shots[y][1] for y in names[:j]) for j in range(1, len(names))]
            past = [i - s0 for s0 in starts if i >= s0]
            if past: fr["jolt"] = min(past)
        out.append(fr)
assert lens == [105, 120, 72, 33, 90, 60, 60, 60, 75, 30, 180], ("the slots keep #2's lengths", lens)
print(len(out), "frames =", len(out) / FPS, "s")
cuts, t = [], 0
for n in lens:
    cuts.append(round(t / FPS, 3)); t += n
print("cuts", cuts)
json.dump({"frames": out, "cuts": cuts, "num": 17, "next": "count the dolls...",
           "text": {"hook4": "(bring a friend. or two.)", "stamp": "3:12 am", "polaroid": "../reel82/face_card.png", "squad": "1 - 4 players", "goal": "survive the night"}},
          open("edit.json", "w"))
