# Reel 80 — "ROBLOX HORROR GAMES YOU CAN'T PLAY ALONE #7" (the new run): Christmas. #2's format, look and music; every slot
# keeps #2's length, so the cut times are identical and #2's audio.py lands on the same beats and hits. Inside a slot the shots cut
# fast (scene.py's sub-shots), each inner cut a jolt (fr.jolt). Writes edit.json for tools/comp_cantplay.mjs.
import json, os

S = os.environ.get("REEL_SCRATCH", "/tmp/claude-0/s/918918592775/scratchpad")
FPS = 30
R = "reel80"
shots = {s["name"]: (s["start"], s["n"]) for s in json.load(open(f"{S}/{R}/shots.json"))}
SLOTS = [
    (["hook"], "hook", ""),
    (["card"], "card", ""),
    (["win", "low"], "clip", "night 21: footprints in the\u00a0snow."),
    (["bare"], "clip", "barefoot."),
    (["along", "last", "up"], "clip", "they stop at our\u00a0wall."),
    (["lawn", "hatch"], "clip", "none of them lead\u00a0away."),
    (["mantel", "fifth"], "clip", "night 22: five stockings. we're\u00a0four."),
    (["treeon", "gifts"], "clip", "christmas eve: the tree turned itself\u00a0on."),
    (["push", "lean"], "clip", "there's someone behind\u00a0it."),
    (["run"], "clip", "RUN."),
    (["card"], "end", ""),
]
BRIGHT = {"bare": 1.2, "low": 1.3, "mantel": 1.6, "gifts": 1.25, "push": 1.3, "lean": 1.3}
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
            a = shots["card"][0]; p = i % 180
            q = int(p * 0.25) % 22                               # (reel 80) the lit tree behind the end card, back and forth
            x, src = "treeon", shots["treeon"][0] + 18 + (q if q < 11 else 22 - q)
        else:
            x, a, q, _ = seq[i]
            src = a + q
        fr = {"src": f"{S}/{R}/raw/{src:04d}.png", "section": section, "cap": cap, "k": i / max(1, n - 1), "i": i}
        if section == "card": fr["bright"] = 1.0
        if section == "end": fr["bright"] = 0.5
        if section == "clip" and x in BRIGHT:
            fr["bright"] = BRIGHT[x]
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
json.dump({"frames": out, "cuts": cuts, "num": 7, "next": "merry christmas...",
           "text": {"hook4": "(bring a friend. or two.)", "stamp": "he's home", "squad": "1 - 4 players", "goal": "survive the night"}},
          open("edit.json", "w"))
