#!/bin/bash
# ./render.sh preview (DENSE=shot:step[:from],... for more frames)  |  ./render.sh full [shot,shot]  -> $REEL_SCRATCH/<reel>[p]/raw
# The world: tools/harness: lune run stage_dump.luau st.json; python3 ../reel85/stage.py st.json <dir> (its st_a.json)
S=${REEL_SCRATCH:-/tmp/claude-0/s/918918592775/scratchpad}; export REEL_SCRATCH=$S
HERE=$(cd "$(dirname "$0")" && pwd); REEL=$(basename $HERE)
if [ "$1" = "preview" ]; then W=$S/${REEL}p; A=preview; else W=$S/$REEL; A=; fi
mkdir -p $W && cd $W; [ -n "$A" ] && rm -rf raw
python3 $HERE/scene.py $A
(cd /home/user/Horror && /root/bin/lune run tools/creature/skin_frames.luau $W/frames_in.json $W/creature_frames.json 2>&1 | tail -1)
cd $HERE/../tools
K=${K:-3}
python3 - $W $K "$2" <<'PY'
import json,sys
W,K,only=sys.argv[1],int(sys.argv[2]),sys.argv[3]
sp=json.load(open(W+'/spec.json')); fr=sp['frames']
SH=json.load(open(W+"/shots.json"))
def of(f): return next(s["name"] for s in SH if s["start"]<=f<s["start"]+s["n"])
fr=[f for f in fr if not only or of(f["f"]) in only.split(",")]
n=len(fr)
for j in range(K): json.dump(dict(sp,frames=fr[j*n//K:(j+1)*n//K]),open(f'{W}/spec_{j}.json','w'))
PY
for j in $(seq 0 $((K-1))); do node film2.mjs $S/$REEL/st_a.json $W/creature_frames.json $W/spec_$j.json $W/raw > $W/film_$j.log 2>&1 & done; wait
grep -ih "error" $W/film_*.log | head -5; ls $W/raw | wc -l
if [ -n "$A" ]; then python3 $HERE/sheet.py $W/raw $W/sheet.png ${COLS:-10}; fi
