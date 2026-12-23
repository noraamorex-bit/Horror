#!/bin/bash
# ./render.sh preview (DENSE=shot:step[:from],... for more frames)  |  ./render.sh full [shot,shot]  -> $REEL_SCRATCH/reel85[p]/raw
# The worlds: tools/harness: lune run stage_dump.luau st.json; python3 stage.py st.json $REEL_SCRATCH/reel85
S=${REEL_SCRATCH:-/tmp/claude-0/s/918918592775/scratchpad}; export REEL_SCRATCH=$S
HERE=$(cd "$(dirname "$0")" && pwd)
if [ "$1" = "preview" ]; then W=$S/reel85p; A=preview; else W=$S/reel85; A=; fi
mkdir -p $W && cd $W; [ -n "$A" ] && rm -rf raw
python3 $HERE/scene.py $A
(cd /home/user/Horror && /root/bin/lune run tools/creature/skin_frames.luau $W/frames_in.json $W/creature_frames.json 2>&1 | tail -1)
cd $HERE/../tools
K=${K:-3}
for st in a b; do
python3 - $W $K "$2" $st <<'PY'
import json,sys
W,K,only,st=sys.argv[1],int(sys.argv[2]),sys.argv[3],sys.argv[4]
sp=json.load(open(W+'/spec.json')); fr=sp['frames']; B=json.load(open(W+"/st_b_shots.json"))
def of(f): return next(s["name"] for s in SH if s["start"]<=f<s["start"]+s["n"])
SH=json.load(open(W+"/shots.json"))
fr=[f for f in fr if (of(f["f"]) in B)==(st=="b") and (not only or of(f["f"]) in only.split(","))]
n=len(fr)
for j in range(K): json.dump(dict(sp,frames=fr[j*n//K:(j+1)*n//K]),open(f'{W}/spec_{j}.json','w'))
PY
for j in $(seq 0 $((K-1))); do node film2.mjs $S/reel85/st_$st.json $W/creature_frames.json $W/spec_$j.json $W/raw > $W/film_$st$j.log 2>&1 & done; wait
done
grep -ih "error" $W/film_*.log | head -5; ls $W/raw | wc -l
if [ -n "$A" ]; then python3 $HERE/sheet.py $W/raw $W/sheet.png ${COLS:-10}; fi
