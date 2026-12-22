# Reel 82 — "ROBLOX HORROR GAMES YOU CAN'T PLAY ALONE #8" (the new run): five candles. #2's format, look and music; every slot
# keeps #2's length, so the cut times are identical and #2's audio.py lands on the same beats and hits. Inside a slot the shots cut
# fast (scene.py's sub-shots), each inner cut a jolt (fr.jolt). Writes edit.json for tools/comp_cantplay.mjs.
import json, os

S = os.environ.get("REEL_SCRATCH", "/tmp/claude-0/s/918918592775/scratchpad")
FPS = 30
R = "reel82"
shots = {s["name"]: (s["start"], s["n"]) for s in json.load(open(f"{S}/{R}/shots.json"))}
SLOTS = [
    (["hook"], "hook", ""),
    (["card"], "card", ""),
    (["lit", "tree"], "clip", "night 24: the power went\u00a0out."),
    (["five"], "clip", "so we lit five\u00a0candles."),
    (["low", "back", "row"], "clip", "we put them down the\u00a0hall."),
    (["six", "hang"], "clip", "3 am. i counted\u00a0six."),
    (["sway", "shoes"], "clip", "the sixth one was\u00a0moving."),
    (["out", "last"], "clip", "then they went out. one\u00a0by\u00a0one."),
    (["him", "bow"], "clip", "only his was\u00a0left."),
    (["run"], "clip", "RUN."),
    (["card"], "end", ""),
]
def bright(x, q):                                      # (the clip filter adds its own contrast; its default 1.45 burns the marble out)
    if x == "lit": return 0.95 if q < 20 else 1.8
    if x == "tree": return 1.1 if q < 14 else 1.8
    if x == "bow": return 1.3 if q < 39 else 1.05
    return {"five": 1.05, "hang": 1.25, "last": 1.3, "him": 1.3, "run": 1.2, "shoes": 1.05, "back": 1.15}.get(x, 1.1)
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
            p = i % 180; q = int(p * 0.3) % 56                   # the six candles behind the end card, back and forth
            x, src = "six", shots["six"][0] + (q if q < 28 else 56 - q)
        else:
            x, a, q, _ = seq[i]
            src = a + q
        fr = {"src": f"{S}/{R}/post/{src:04d}.png", "section": section, "cap": cap, "k": i / max(1, n - 1), "i": i}
        if section == "card": fr["bright"] = 1.0
        if section == "end": fr["bright"] = 0.5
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
json.dump({"frames": out, "cuts": cuts, "num": 8, "next": "count them again...",
           "text": {"hook4": "(bring a friend. or two.)", "stamp": "3:00 am", "polaroid": "../reel82/face_card.png", "squad": "1 - 4 players", "goal": "survive the night"}},
          open("edit.json", "w"))
