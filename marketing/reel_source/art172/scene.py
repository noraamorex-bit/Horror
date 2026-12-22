# v172 store art, the winter event: plainly a Roblox game (two real avatars), snow, coloured lights, him. (see art158)
#   python3 scene.py thumb|thumb2|icon   (through run.sh)
#   thumb  the front lawn at night: the kids running for the street, him out of the front door after them, the lights on the eaves
#   thumb2 the living room: the lit tree, Riley turned to you, him behind the tree
#   icon   Riley close in a Santa hat, him right behind, the tree's lights
import json, math, os, sys
kind = sys.argv[1] if len(sys.argv) > 1 else "thumb"
G, U = 1.0, 15.0
SCALE = 1.2
AV = 2.2 * SCALE
TAU = math.tau
S = os.environ["REEL_SCRATCH"]
C = f"{S}/avcache"
def facing(frm, to): return math.atan2(-(to[0] - frm[0]), -(to[2] - frm[2]))
def him(pos, yaw, gait="Stare", phase=0.0, t=0.0, **opts):
    return {"f": 0, "pos": {"x": pos[0], "y": pos[1], "z": pos[2]}, "yaw": yaw, "gait": gait, "phase": phase, "t": t, "seed": 4, "opts": opts}
COLD, MOON, WARM, TORCH = "#3d4f7a", "#6f86c4", "#ffb766", "#fff1d6"
RILEY = {"cache": C, "skin": "#f5cd30", "shirt": "144076357", "pants": "382537568", "faces": ["144080495", "8329421", "7074932"], "hats": ["1098277"]}
JAMIE = {"cache": C, "skin": "#9b6a48", "shirt": "398633582", "pants": "398633811", "faces": ["144080495", "7317691", "8329421"], "hats": ["1103003368"]}
AVS = [{"pos": [0, -200, 0], "yaw": 0, "rbx": RILEY, "scale": SCALE}, {"pos": [0, -200, 0], "yaw": 0, "rbx": JAMIE, "scale": SCALE}]
SCARED = 1
def gait(phase, look=(0, 0), run=True):
    s, c = math.sin(phase), math.cos(phase)
    a = 0.85 if run else 0.45
    kn = 1.25 if run else 0.5
    return {"lHip": a * s, "rHip": -a * s, "lKnee": -kn * max(0.0, -c) - 0.1, "rKnee": -kn * max(0.0, c) - 0.1,
            "lShoulder": [-a * 0.9 * s + 0.3, 0, -0.05], "rShoulder": [a * 0.9 * s + 0.3, 0, 0.05], "lElbow": 1.2, "rElbow": 1.2,
            "waist": -0.2, "neckX": 0.1, "neckY": look[0], "neckZ": look[1]}
def player(i, pos, yaw, pose, face=SCARED, pitch=0.0, bob=0.1):
    return {"i": i, "pos": [pos[0], pos[1] + AV + bob, pos[2]], "yaw": yaw, "pose": pose, "pitch": pitch, "face": face}

GL = 0.5  # (the lawn)
# the Santa hat's picture is black between its shapes, and it shows as gaps at the brim: filled in with the red / the white
def fill_hat():
    from PIL import Image
    f = f"{C}/1090611.bin"
    im = Image.open(f).convert("RGB")
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            if sum(px[x, y]) < 130 or (y > 62 and px[x, y][0] < 200):
                px[x, y] = (214, 56, 62) if y >= 62 else (206, 208, 220)
    im.save(f + ".png"); os.replace(f + ".png", f)
fill_hat()
if kind == "thumb":
    W, H = 1920, 1080
    cam = [2.6, GL + 3.0, -62.4]
    look = [2.4, GL + 6.4, -40.0]
    rp, jp = [-2.6, GL, -53.2], [7.6, GL, -51.6]
    hp = [2.2, GL, -45.8]
    av = [player(0, rp, facing(rp, cam) + 0.1, dict(gait(1.2, (0.5, 0.1)), rShoulder=[2.2, 0.0, 0.5], rElbow=0.2)),
          player(1, jp, facing(jp, cam) - 0.1, gait(4.0, (0.2, 0.0)), bob=0.2)]
    cr = him(hp, facing(hp, cam), "Chase", phase=1.6, t=2.0, Scream=0.6, Look=[0.0, 0.1])
    lights = [{"p": [2, GL + 9, -40], "col": WARM, "b": 3.2, "r": 24, "decay": 1.1}, {"p": [-22, GL + 20, -48], "col": MOON, "b": 2.2, "r": 60, "decay": 0.9},
              {"p": [30, GL + 22, -50], "col": MOON, "b": 2.0, "r": 60, "decay": 0.9}, {"p": [2.6, GL + 7, -61.0], "col": "#d9e2ff", "b": 5.0, "r": 18, "decay": 1.1},
              {"p": [2.4, GL + 8, -51.5], "col": "#dfe8ff", "b": 3.0, "r": 12, "decay": 1.2}]
    fr = {"f": 0, "shot": "s", "cam": {"pos": cam, "look": look, "fov": 62}, "exposure": 1.9, "ambient": 0.06, "bg": 0x0b1020, "lamps": 1, "glow": 3.5, "av": av}
    shots = {"s": {"center": [2, 8, -44], "radius": 90, "lampRadius": 22, "maxLamps": 4, "lights": lights}}
elif kind == "thumb2":
    W, H = 1920, 1080
    cam = [-26.0, G + 4.6, -13.2]
    look = [-13.0, G + 5.2, -11.8]
    rp = [-18.6, G, -15.0]
    hp = [-13.8, G, -8.0]
    av = [player(0, rp, facing(rp, cam) - 0.25, dict(gait(0.0, (0.35, 0.0), run=False), lShoulder=[0.2, 0, -0.12], rShoulder=[0.2, 0, 0.12], lElbow=0.4, rElbow=0.4), bob=0.0)]
    cr = him(hp, facing(hp, rp), "Stare", t=3.0, Duck=1.0, Look=[0.0, -0.3], Scream=0.4)
    lights = [{"p": [-12.6, G + 5, -11.7], "col": "#ffbe7a", "b": 3.4, "r": 15, "decay": 1.2}, {"p": [-24.0, G + 7, -14.5], "col": "#d6e0ff", "b": 3.4, "r": 13, "decay": 1.2},
              {"p": [-17.5, G + 8.5, -8.6], "col": "#ff8a6a", "b": 2.4, "r": 9}]
    fr = {"f": 0, "shot": "s", "cam": {"pos": cam, "look": look, "fov": 56}, "exposure": 2.0, "ambient": 0.03, "bg": 0x020203, "lamps": 0, "glow": 3.0, "av": av}
    shots = {"s": {"center": [-18, 6, -10], "radius": 44, "lampRadius": 0, "maxLamps": 0, "lights": lights}}
else:
    W, H = 1024, 1024
    cam = [-24.6, G + 6.2, -13.6]
    rp = [-17.8, G, -13.1]
    hp = [-15.2, G, -16.0]
    look = [-14.4, G + 7.0, -13.5]
    av = [player(0, rp, facing(rp, cam) - 0.3, dict(gait(0.0, (0.0, 0.0), run=False), lShoulder=[0.2, 0, -0.12], rShoulder=[0.2, 0, 0.12], lElbow=0.4, rElbow=0.4, neckX=0.05), bob=0.0)]
    cr = him(hp, facing(hp, cam), "Stare", t=3.0, Duck=0.9, Look=[0.0, -0.25], Scream=0.45)
    lights = [{"p": [-22.0, G + 7.5, -12.2], "col": "#dbe4ff", "b": 5.0, "r": 11, "decay": 1.3}, {"p": [-12.6, G + 5, -11.2], "col": "#ffbe7a", "b": 3.0, "r": 13, "decay": 1.2},
              {"p": [-17.2, G + 9, -17.6], "col": "#ff5a48", "b": 2.6, "r": 8}]
    fr = {"f": 0, "shot": "s", "cam": {"pos": cam, "look": look, "fov": 44}, "exposure": 2.1, "ambient": 0.03, "bg": 0x020203, "lamps": 0, "glow": 5.0, "av": av}
    shots = {"s": {"center": [-18, 6, -11], "radius": 44, "lampRadius": 0, "maxLamps": 0, "lights": lights, "hide": [{"near": [-19.0, -16.2], "r": 2.6}]}}

fr["creature"] = True
json.dump([cr], open("frames_in.json", "w"))
json.dump({"W": W, "H": H, "shots": shots, "frames": [fr], "avatars": AVS, "extras": [], "props": {"cache": f"{S}/xc"}, "skinCache": f"{S}/mc"},
          open("spec.json", "w"))
print("ok", kind, W, H)
