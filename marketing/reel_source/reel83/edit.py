# Reel 83 — "ROBLOX HORROR GAMES YOU CAN'T PLAY ALONE #9" (the new run): sleigh bells. #2's format, look and music; every slot
# keeps #2's length, so the cut times are identical and #2's audio.py lands on the same beats and hits. Inside a slot the shots cut
# fast (scene.py's sub-shots), each inner cut a jolt (fr.jolt). Writes edit.json for tools/comp_cantplay.mjs.
import json, os

S = os.environ.get("REEL_SCRATCH", "/tmp/claude-0/s/918918592775/scratchpad")
FPS = 30
R = "reel83"
shots = {s["name"]: (s["start"], s["n"]) for s in json.load(open(f"{S}/{R}/shots.json"))}
SLOTS = [
    (["hook"], "hook", ""),
    (["card"], "card", ""),
    (["shoes", "over"], "clip", "christmas eve: lily heard bells on the\u00a0roof."),
    (["plate"], "clip", "so we left cookies\u00a0out."),
    (["eating", "crumbs", "answer"], "clip", "he ate them all. then he wrote\u00a0back."),
    (["top", "tread"], "clip", "then the bells came\u00a0upstairs."),
    (["hall", "sweep"], "clip", "one jingle. every\u00a0step."),
    (["stop", "ajar"], "clip", "then they stopped. at\u00a0my\u00a0door."),
    (["him", "face"], "clip", "that's not\u00a0santa."),
    (["run"], "clip", "RUN."),
    (["hook"], "end", ""),
]
def bright(x, q):                                      # (the clip filter adds its own contrast; its default 1.45 burns the flames out)
    if x == "face": return 1.35 if q < 39 else 1.05
    return {"shoes": 1.2, "over": 1.45, "plate": 1.45, "eating": 1.2, "crumbs": 1.35, "answer": 1.35, "top": 1.25, "tread": 1.05, "hall": 1.2,
            "sweep": 1.7, "stop": 1.7, "ajar": 1.9, "him": 1.3, "run": 1.2}.get(x, 1.2)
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
            p = i * 0.45                                         # him on the roof, going back the other way behind the end card
            x, src = "hook", shots["hook"][0] + int(104 - p)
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
json.dump({"frames": out, "cuts": cuts, "num": 9, "next": "listen for the bells...",
           "text": {"hook4": "(bring a friend. or two.)", "stamp": "12:25 am", "polaroid": "../reel82/face_card.png", "squad": "1 - 4 players", "goal": "survive the night"}},
          open("edit.json", "w"))
