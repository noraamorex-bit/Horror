#!/bin/bash
# ./probe.sh 60 130 ... -> $REEL_SCRATCH/reel84probe/{raw,out} at full size, with the glow, + sheet.png
S=${REEL_SCRATCH:-/tmp/claude-0/s/918918592775/scratchpad}; export REEL_SCRATCH=$S
HERE=$(cd "$(dirname "$0")" && pwd); W=$S/reel84probe; mkdir -p $W && cd $W && rm -rf raw out
python3 $HERE/scene.py > /dev/null
python3 - "$@" <<'PY'
import json, sys
want = set(int(a) for a in sys.argv[1:]); K = 2
sp = json.load(open("spec.json")); fr = [f for f in sp["frames"] if f["f"] in want]
for j in range(K): json.dump(dict(sp, frames=fr[j*len(fr)//K:(j+1)*len(fr)//K]), open(f"spec_{j}.json", "w"))
cr = json.load(open("frames_in.json")); json.dump([c for c in cr if c["f"] in want], open("frames_in.json", "w"))
PY
(cd /home/user/Horror && FESTIVE=1 /root/bin/lune run tools/creature/skin_frames.luau $W/frames_in.json $W/creature_frames.json 2>&1 | tail -1)
cd $HERE/../tools; for j in 0 1; do node film2.mjs $S/map176/st.json $W/creature_frames.json $W/spec_$j.json $W/raw 2>&1 | grep -i error & done; wait
python3 $HERE/post.py $W/raw $W/out 0 1
python3 $HERE/sheet.py $W/out $W/sheet.png ${COLS:-6}
