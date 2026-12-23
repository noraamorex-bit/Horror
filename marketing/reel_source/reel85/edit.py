# Reel 85 — "ROBLOX HORROR GAMES YOU CAN'T PLAY ALONE #11" (the new run): someone plays our piano. #2's format, look and music; every slot
# keeps #2's length, so the cut times are identical and #2's audio.py lands on the same beats and hits. Inside a slot the shots cut
# fast (scene.py's sub-shots), each inner cut a jolt (fr.jolt). Writes edit.json for tools/comp_cantplay.mjs.
import json, os

S = os.environ.get("REEL_SCRATCH", "/tmp/claude-0/s/918918592775/scratchpad")
FPS = 30
R = "reel85"
shots = {s["name"]: (s["start"], s["n"]) for s in json.load(open(f"{S}/{R}/shots.json"))}
SLOTS = [
    (["hook"], "hook", ""),
    (["card"], "card", ""),
    (["bed", "stairs"], "clip", "night 28: someone was playing our\u00a0piano."),
    (["day"], "clip", "none of us can\u00a0play."),
    (["lock", "locked", "open"], "clip", "so we locked it. he played it\u00a0anyway."),
    (["table", "row"], "clip", "tonight he set out four\u00a0chairs."),
    (["names", "name"], "clip", "one had my name on\u00a0it."),
    (["taken", "heads"], "clip", "the others were already\u00a0taken."),
    (["stop", "turn"], "clip", "then he stopped\u00a0playing."),
    (["run"], "clip", "RUN."),
    (["taken"], "end", ""),
]
def bright(x, q):                                      # (the clip filter adds its own contrast; its default 1.45 burns the lights out)
    if x == "turn": return 1.45 if q < 39 else 1.1
    return {"bed": 1.5, "stairs": 1.45, "day": 0.9, "lock": 1.15, "locked": 1.2, "open": 1.35, "table": 1.1, "row": 1.3, "names": 1.2, "name": 1.15, "taken": 1.2, "heads": 1.3, "stop": 1.4, "run": 1.3}.get(x, 1.2)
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
            p = int(i * 0.5) % 58                                # he goes on playing behind the end card
            x, src = "taken", shots["taken"][0] + (p if p < 29 else 58 - p)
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
json.dump({"frames": out, "cuts": cuts, "num": 11, "next": "don't clap...",
           "text": {"hook4": "(bring a friend. or two.)", "stamp": "3:12 am", "polaroid": "../reel82/face_card.png", "squad": "1 - 4 players", "goal": "survive the night"}},
          open("edit.json", "w"))
