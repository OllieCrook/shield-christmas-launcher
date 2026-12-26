#!/usr/bin/env bash
# Builds a looping 4K fireplace video with a frosted dock drawn into it.
#
#   ./build-wallpaper.sh                 download the fireplace clip, then build
#   ./build-wallpaper.sh my-clip.mp4     build from your own clip instead
#   APPS=8 ./build-wallpaper.sh          size the dock for 8 apps
set -euo pipefail

# Settings. Override any of them on the command line, like APPS=8 above.
APPS=${APPS:-10}                # apps in your row, 1 to 10
VIDEO_URL=${VIDEO_URL:-https://www.youtube.com/watch?v=J1xbHuZEUgE}
CLIP_SECONDS=${CLIP_SECONDS:-60}
OUT=${OUT:-fireplace-dock-4k.mp4}

die() { echo "Error: $*" >&2; exit 1; }

command -v ffmpeg >/dev/null || die "install ffmpeg first"
command -v ffprobe >/dev/null || die "install ffprobe first (it comes with ffmpeg)"
[[ ${APPS} =~ ^([1-9]|10)$ ]] || die "APPS must be a whole number from 1 to 10"

# Dock position in 4K pixels (3840x2160). A 1080p position is half of these.
CARD_PITCH=${CARD_PITCH:-340}   # distance from one app card to the next
DOCK_X=${DOCK_X:-140}
DOCK_Y=${DOCK_Y:-1672}
DOCK_H=${DOCK_H:-232}
DOCK_W=${DOCK_W:-$((APPS * CARD_PITCH + 64))}
RADIUS=${RADIUS:-64}

# H.264 4:2:0 video needs even positions and sizes.
for v in "${DOCK_X}" "${DOCK_Y}" "${DOCK_W}" "${DOCK_H}"; do
  (( v % 2 == 0 )) || die "dock positions and sizes must be even numbers"
done
(( DOCK_X + DOCK_W <= 3840 && DOCK_Y + DOCK_H <= 2160 )) || die "the dock runs off the screen"

work=$(mktemp -d)
trap 'rm -rf "${work}"' EXIT

if [[ $# -gt 0 ]]; then
  clip=$1
  [[ -f ${clip} ]] || die "can't find ${clip}"
else
  command -v yt-dlp >/dev/null || die "install yt-dlp first, or pass your own clip"
  yt-dlp --download-sections "*0-${CLIP_SECONDS}" -f "bestvideo[ext=mp4]/bestvideo" \
    -o "${work}/clip.%(ext)s" "${VIDEO_URL}"
  clip=$(ls "${work}"/clip.*)
fi

length=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "${clip}")
length=$(awk -v a="${length}" -v b="${CLIP_SECONDS}" 'BEGIN { print (a < b) ? a : b }')
awk -v l="${length}" 'BEGIN { exit !(l > 5) }' || die "the clip needs to be longer than 5 seconds"
fade_at=$(awk -v l="${length}" 'BEGIN { print l - 4 }')

# Draw the still layers once. Working them out for every frame would be very slow.
# corner is the distance outside the rounded rectangle, so 0 or less is inside it.
corner="hypot(max(abs(X-W/2+0.5)-W/2+${RADIUS}\,0)\,max(abs(Y-H/2+0.5)-H/2+${RADIUS}\,0))-${RADIUS}"
size="${DOCK_W}x${DOCK_H}"
ffmpeg -v error -y \
  -f lavfi -i "color=black:s=${size},format=gray,geq=lum='255*clip(0.5-(${corner})\,0\,1)'" \
  -f lavfi -i "color=black:s=${size},format=rgba,geq=r=255:g=230:b=200:a='25.5*clip(0.5-(${corner})\,0\,1)*clip(3.5+(${corner})\,0\,1)'" \
  -f lavfi -i "color=black:s=3840x700,format=rgba,geq=r=5:g=3:b=2:a='255*0.72*Y/H'" \
  -map 0 -frames:v 1 "${work}/mask.png" \
  -map 1 -frames:v 1 "${work}/border.png" \
  -map 2 -frames:v 1 "${work}/fade.png"

echo "Building ${OUT}. This can take several minutes."
# The last 2 seconds fade into the first 2, so the loop has no visible jump.
ffmpeg -v error -stats -y -i "${clip}" \
  -loop 1 -framerate 24 -i "${work}/mask.png" \
  -loop 1 -framerate 24 -i "${work}/border.png" \
  -loop 1 -framerate 24 -i "${work}/fade.png" \
  -filter_complex "
    [0:v]trim=0:${length},setpts=PTS-STARTPTS,fps=24,settb=1/24,
      scale=3840:2160:force_original_aspect_ratio=increase,crop=3840:2160,setsar=1,format=yuv420p,split[a][b];
    [a]trim=start=2,setpts=PTS-STARTPTS[main];
    [b]trim=0:2,setpts=PTS-STARTPTS[start];
    [main][start]xfade=transition=fade:duration=2:offset=${fade_at}[loop];
    [loop][3:v]overlay=0:H-h:shortest=1,split[bg][under];
    [under]crop=${DOCK_W}:${DOCK_H}:${DOCK_X}:${DOCK_Y},gblur=sigma=36,
      format=gbrp,lutrgb=r=val*0.55+14*0.45:g=val*0.55+8*0.45:b=val*0.55+5*0.45,format=yuva420p[glass];
    [1:v]format=gray[mask];
    [glass][mask]alphamerge=shortest=1[dock];
    [bg][dock]overlay=${DOCK_X}:${DOCK_Y}:shortest=1[docked];
    [docked][2:v]overlay=${DOCK_X}:${DOCK_Y}:shortest=1,format=yuv420p[v]" \
  -map "[v]" -an -c:v libx264 -preset "${PRESET:-medium}" -crf "${CRF:-20}" -profile:v high \
  -movflags +faststart "${OUT}"

echo "Done: ${OUT}"
