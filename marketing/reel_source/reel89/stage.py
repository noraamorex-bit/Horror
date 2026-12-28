# python3 stage.py <stage.json> <outdir>: this reel's world: no christmas things indoors, and a snowman at every place it gets to
# (scene.py's MEN; each shot hides the ones it doesn't show).
import json, sys, copy, math
src, out = sys.argv[1], sys.argv[2]
d = json.load(open(src))
GONE = ("Winter/ChristmasTree", "Winter/Stocking", "Winter/Gift", "Winter/SantaTable", "Winter/Wreath")
d["parts"] = [p for p in d["parts"] if not p["path"].startswith(GONE) and p["n"] not in ("TreeBulb", "TreeStar", "TreeNeedles") and p["path"] != "Winter/Snowman"]
man = next(h for h in d["holders"] if h["key"] == "Snowman")
d["holders"] = [h for h in d["holders"] if h["key"] not in ("ChristmasTree", "Snowman") and not h["key"].startswith("Present")]
d["texts"] = [t for t in d.get("texts", []) if "Stocking" not in t["n"] and "Letter" not in t["n"]]
MEN = {"road": (-22.0, -58.0, 0.06), "house": (-20.0, -57.4, math.pi - 0.12), "near": (-18.4, -46.5, math.pi - 0.05), "two": (-23.0, -50.0, math.pi + 0.06)}
for j, (x, z, yaw) in enumerate(MEN.values()):
    h = copy.deepcopy(man); c, s = math.cos(yaw), math.sin(yaw)
    h["frame"] = [x, 0.5, z, c, 0, s, 0, 1, 0, -s, 0, c]; h["hid"] = 90000 + j; h["name"] = "Snowman" + str(j)
    d["holders"].append(h)
json.dump(d, open(out + "/st_a.json", "w"))
print("ok", len(d["parts"]), "parts")
