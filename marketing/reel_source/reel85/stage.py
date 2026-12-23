# python3 stage.py <stage.json> <outdir>: the reel's two worlds from one stage dump (tools/harness: lune run stage_dump.luau).
# st_a: the house without the christmas things indoors. st_b: the same, the four dining chairs moved into a row facing the piano.
import json, sys, copy
src, out = sys.argv[1], sys.argv[2]
d = json.load(open(src))
GONE = ("Winter/ChristmasTree", "Winter/Stocking", "Winter/Gift", "Winter/SantaTable", "Winter/Wreath")
d["parts"] = [p for p in d["parts"] if not p["path"].startswith(GONE) and p["n"] not in ("TreeBulb", "TreeStar", "TreeNeedles")]
d["holders"] = [h for h in d["holders"] if h["key"] != "ChristmasTree" and not h["key"].startswith("Present")]
d["texts"] = [t for t in d.get("texts", []) if "Stocking" not in t["n"] and "Letter" not in t["n"]]
json.dump(d, open(out + "/st_a.json", "w"))
b = copy.deepcopy(d)
ROW = [-23.4, -20.6, -17.8, -15.0]
chairs = [h for h in b["holders"] if h["key"] == "DiningChair"]
assert len(chairs) == 4
for h, x, turn in zip(chairs, ROW, (0.03, -0.02, 0.0, 0.04)):
    import math
    c, s = math.cos(math.pi + turn), math.sin(math.pi + turn)
    h["frame"] = [x, 1, -8.8, c, 0, s, 0, 1, 0, -s, 0, c]
# (what stands between the camera and the row, out of the way: the sofa, the floor lamp, the side table)
CLEAR = ((-17.6, -15.6, 1.6), (-30.9, -15.5, 2.0))
def clear(c): return 1.05 < c[1] < 9 and any((c[0] - x) ** 2 + (c[2] - z) ** 2 < r * r for x, z, r in CLEAR)
b["holders"] = [h for h in b["holders"] if h["key"] != "Sofa" and not clear([h["frame"][0], 2, h["frame"][2]])]
b["parts"] = [p for p in b["parts"] if not p["path"].startswith("Living/Sofa") and "/Sofa" not in p["path"][:40] and not (clear(p["c"]) and max(p["s"]) < 6)]
json.dump(b, open(out + "/st_b.json", "w"))
print("ok", len(d["parts"]), "parts")
