# python3 stage.py <stage.json> <outdir>: this reel's world: Lily's own plain dollhouse, the horse and her drawing out of the way of the big one (scene.py)
import json, sys
src, out = sys.argv[1], sys.argv[2]
d = json.load(open(src))
d["parts"] = [p for p in d["parts"] if not p["path"].startswith(("Lily/Dollhouse", "Lily/RockingHorse")) and p["n"] not in ("FriendDrawing",) and not (p["n"] == "Tape" and p["path"].startswith("Lily"))]
d["holders"] = [h for h in d["holders"] if h["key"] not in ("RockingHorse",)]
json.dump(d, open(out + "/st_a.json", "w"))
print("ok", len(d["parts"]), "parts")
