#!/bin/bash
# ./run.sh thumb|thumb2|icon -> raw/<kind>.png (needs S, a scratch folder with house.json (tools/harness/stage_dump.luau while the
# winter event is on), avcache (tools/avatar_items.luau + the items' meshes and pictures) and xc (the props cache))
S=${S:?set S to the scratch folder}
STAGE=${STAGE:-$S/w/house.json}
HERE=$(cd "$(dirname "$0")" && pwd)
W=$S/art172/$1; mkdir -p $W && cd $W && REEL_SCRATCH=$S python3 $HERE/scene.py $1 || exit 1
(cd $HERE/../../.. && /root/bin/lune run tools/creature/skin_frames.luau $W/frames_in.json $W/creature_frames.json 2>&1 | tail -1)
rm -rf $W/raw; cd $HERE/../tools && node film2.mjs $STAGE $W/creature_frames.json $W/spec.json $W/raw 2>&1 | grep -iv "^frame\|triangles\|^models" | tail -2
mkdir -p $HERE/raw && cp $W/raw/0000.png $HERE/raw/$1.png && echo "-> raw/$1.png"
