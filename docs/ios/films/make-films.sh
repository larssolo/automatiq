#!/bin/zsh
# Builds the in-app how-to films (TextFox/Films/*.mp4) from the screenshots in shots/ and the
# step texts in <film>.json: each frame shows for a few seconds, with a short crossfade.
set -euo pipefail
HERE="${0:A:h}"
cd "$HERE"
OUT="${HERE:h:h:h}/ios/TextFox/Films"
mkdir -p "$OUT"
for film in send-automatically other-triggers; do
  tmp=$(mktemp -d)
  swift ../../../ios/scripts/film-frame.swift "$film.json" "$tmp" >/dev/null
  frames=($tmp/*.png)
  hold=5; fade=0.6
  inputs=(); for f in $frames; do inputs+=(-loop 1 -t $hold -i "$f"); done
  # Chain the frames with xfade; each one starts (hold - fade) after the previous.
  filter=""; last="[0:v]"
  for (( i = 1; i < ${#frames}; i++ )); do
    offset=$(( i * (hold - fade) ))
    filter+="${last}[${i}:v]xfade=transition=fade:duration=${fade}:offset=${offset}[v${i}];"
    last="[v${i}]"
  done
  filter+="${last}scale=720:1280,format=yuv420p[out]"
  ffmpeg -y -loglevel error "${inputs[@]}" -filter_complex "$filter" -map "[out]" -r 30 \
    -c:v libx264 -preset slow -crf 24 -movflags +faststart -an "$OUT/$film.mp4"
  rm -rf "$tmp"
  echo "$OUT/$film.mp4 $(du -h "$OUT/$film.mp4" | cut -f1)"
done
