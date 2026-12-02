#!/usr/bin/env bash
# Burns English captions onto a raw screen recording and exports 1080x1920 H.264 for YouTube.
# Usage: ./caption.sh raw.mp4 captions.tsv out.mp4
# captions.tsv: start_seconds <TAB> end_seconds <TAB> text   (one caption per line)
set -euo pipefail
IN="$1"; TSV="$2"; OUT="${3:-declaration-video.mp4}"
# The font must have the → and · glyphs; fc-match falls back to fonts that lack them on macOS.
FONT="/System/Library/Fonts/Supplemental/Arial Unicode.ttf"
[ -f "$FONT" ] || FONT="$(fc-match -f '%{file}' 'DejaVu Sans:bold' 2>/dev/null || true)"
FILTER="scale=1080:1920:force_original_aspect_ratio=decrease,pad=1080:1920:(ow-iw)/2:(oh-ih)/2:black"
i=0
TMP="$(mktemp -d)"
while IFS=$'\t' read -r s e text; do
  [ -z "${s:-}" ] && continue
  # drawtext does not wrap: break long captions into lines that fit the 1080 px frame.
  i=$((i+1)); printf '%s' "$text" | fold -s -w 34 | sed 's/ *$//' > "$TMP/c$i.txt"
  FILTER="$FILTER,drawtext=fontfile='$FONT':textfile='$TMP/c$i.txt':fontcolor=white:fontsize=44:borderw=1:bordercolor=white:line_spacing=10:text_align=C:box=1:boxcolor=black@0.75:boxborderw=22:x=(w-text_w)/2:y=90:enable='between(t,$s,$e)'"
done < "$TSV"
ffmpeg -y -i "$IN" -vf "$FILTER" -r 30 -c:v libx264 -preset veryfast -crf 18 -pix_fmt yuv420p -an "$OUT"
rm -rf "$TMP"
echo "Done: $OUT"
