#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build
decode() {
    ffmpeg -nostdin -loglevel error -i Assets/Ivory.png -vf scale=1920:1080 -pix_fmt rgb24 -f rawvideo -
}
case "${1:-all}" in
    all|opening)
        clang++ -std=c++17 -O3 -ffast-math Render/Opening/movie.cpp -o .build/film
        decode | .build/film | ffmpeg -nostdin -v error -y -f rawvideo -pix_fmt rgb24 -s 1920x1200 -r 60 -i - \
          -i Assets/Greeting.m4a -map 0:v -map 1:a -vf 'scale=out_color_matrix=bt709,format=yuv420p' \
          -pix_fmt yuv420p -colorspace bt709 -color_primaries bt709 -color_trc bt709 \
          -c:v libx264 -preset fast -threads 5 -crf 16 -c:a copy -movflags +faststart .build/Intro.tmp.mp4
        mv .build/Intro.tmp.mp4 .build/Intro.mp4
        ;;
    lake) ;;
    *) echo 'Usage: bash Scripts/render.sh [all|opening|lake]' >&2; exit 2 ;;
esac
if [[ "${1:-all}" != opening ]]; then
    clang++ -std=c++17 -O3 -ffast-math Render/Lake/sky.cpp -lz -o .build/lake
    decode | (cd .build && ./lake >/dev/null)
fi
