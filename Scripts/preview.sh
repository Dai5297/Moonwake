#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
swiftc -O -module-cache-path .build/cache Scripts/Preview/main.swift Sources/Launch/{Motion,Title}.swift \
    Sources/Lake/{SequencePlayer,Night,Scene}.swift .build/Frames.o -lz -o .build/preview
ffmpeg -nostdin -v error -i .build/Intro.mp4 -vf 'fps=30,scale=1152:720' -frames:v 285 -pix_fmt bgra -f rawvideo - | \
    .build/preview | ffmpeg -nostdin -v error -y -f rawvideo -pix_fmt bgra -s 1152x720 -r 30 -i - \
    -i Assets/Greeting.m4a -map 0:v -map 1:a -af apad -shortest -c:v libx264 -crf 17 -pix_fmt yuv420p -c:a aac \
    -movflags +faststart .build/Moonwake-preview.mp4
for shot in opening:5.6 welcome:8.8 lake:12; do
    ffmpeg -nostdin -v error -y -ss "${shot#*:}" -i .build/Moonwake-preview.mp4 -frames:v 1 -q:v 2 "Docs/${shot%:*}.jpg"
done
