#!/bin/bash
# ./finish.sh -> comp.py over every frame (4 parallel), then the encode to marketing/attic/trailer_1.mp4
S=${REEL_SCRATCH:-/tmp/claude-0/s/918918592775/scratchpad}; HERE=$(cd "$(dirname "$0")" && pwd); W=$S/reel81
rm -rf $W/final
for j in 0 1 2 3; do python3 $HERE/comp.py $W/raw $W/final $((j*176)) $(( j == 3 ? 702 : j*176+175 )) & done; wait
python3 $HERE/audio.py $W/reel_audio.wav > /dev/null
ffmpeg -y -loglevel error -framerate 30 -i $W/final/%04d.png -i $W/reel_audio.wav -c:v libx264 -preset slow -crf 24 -pix_fmt yuv420p -c:a aac -b:a 192k -shortest -movflags +faststart $HERE/../../attic/trailer_1.mp4
ls $W/final | wc -l; ffprobe -v error -show_entries format=duration,size -of csv $HERE/../../attic/trailer_1.mp4
