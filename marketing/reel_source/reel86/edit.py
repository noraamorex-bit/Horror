# Reel 86 — "ROBLOX HORROR GAMES YOU CAN'T PLAY ALONE #12": someone knocks. #2's format, look and music; every slot keeps #2's length, so
# the cuts and #2's track land the same. Inner cuts are jolts (fr.jolt). Writes edit.json for tools/comp_cantplay.mjs.
import json, os

S = os.environ.get("REEL_SCRATCH", "/tmp/claude-0/s/918918592775/scratchpad")
FPS = 30
R = "reel86"
shots = {s["name"]: (s["start"], s["n"]) for s in json.load(open(f"{S}/{R}/shots.json"))}
SLOTS = [
    (["hook"], "hook", ""),
    (["card"], "card", ""),
    (["bed", "knob"], "clip", "night 29: someone knocked on my\u00a0door."),
    (["open"], "clip", "nobody was\u00a0there."),
    (["lily", "mom", "next"], "clip", "night 30: he knocked on every\u00a0door."),
    (["wait", "shoes"], "clip", "he waits for someone to\u00a0answer."),
    (["kids", "gone"], "clip", "so we stopped\u00a0answering."),
    (["still", "ward"], "clip", "tonight the knocking was\u00a0closer."),
    (["close", "leaf"], "clip", "it was coming from my\u00a0closet."),
    (["run"], "clip", "RUN."),
    (["card"], "end", ""),
]
def bright(x, q):                                      # (the clip filter adds its own contrast; its default 1.45 burns the lights out)
    if x == "leaf": return 1.45 if q < 39 else 1.1
    return {"bed": 1.35, "knob": 1.3, "open": 1.35, "lily": 1.15, "mom": 1.15, "next": 1.15, "wait": 1.15, "shoes": 1.3, "kids": 1.5, "gone": 1.35, "still": 1.4, "ward": 1.4, "close": 1.4, "run": 1.2}.get(x, 1.2)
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
        if section == "hook": fr["bright"] = 1.65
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
json.dump({"frames": out, "cuts": cuts, "num": 12, "next": "don't answer it...",
           "text": {"hook4": "(bring a friend. or two.)", "stamp": "3:12 am", "polaroid": "../reel82/face_card.png", "squad": "1 - 4 players", "goal": "survive the night"}},
          open("edit.json", "w"))
