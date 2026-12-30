#!/bin/bash
# ./finish.sh  (after render.sh full): the flames' glow, the format, the track, the encode -> marketing/attic/cant_play_alone_17_v4.mp4
S=${REEL_SCRATCH:-/tmp/claude-0/s/918918592775/scratchpad}; export REEL_SCRATCH=$S; HERE=$(cd "$(dirname "$0")" && pwd); W=$S/reel91
[ -n "$SKIP_POST" ] || { for j in 0 1 2 3; do python3 $HERE/post.py $W/raw $W/post $j 4 & done; wait; }
cd $HERE && python3 edit.py && python3 audio.py
rm -rf $W/final; N=$(python3 -c "import json;print(len(json.load(open('edit.json'))['frames']))"); Q=$(( (N + 3) / 4 ))
cd ../tools; for k in 0 1 2 3; do b=$(( (k + 1) * Q - 1 )); node comp_cantplay.mjs $HERE/edit.json $W/final $(( k * Q )) $(( b < N ? b : N - 1 )) > /dev/null & done; wait
# (a browser that ran out of memory leaves a hole: fill it, one at a time)
for t in 1 2 3; do python3 -c "
import os
m=[f for f in range($N) if not os.path.exists('$W/final/%04d.png' % f)]
if m: print(m[0], m[-1])" | while read a b; do node comp_cantplay.mjs $HERE/edit.json $W/final $a $b > /dev/null; done; done
ls $W/final | wc -l
ffmpeg -y -loglevel error -framerate 30 -i $W/final/%04d.png -i $HERE/reel_audio.wav -c:v libx264 -crf 18 -pix_fmt yuv420p -c:a aac -b:a 192k -shortest -movflags +faststart $HERE/../../attic/cant_play_alone_17_v4.mp4
ffprobe -v error -show_entries format=duration,size -of csv $HERE/../../attic/cant_play_alone_17_v4.mp4
