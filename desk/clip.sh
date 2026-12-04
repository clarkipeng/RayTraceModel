#!/bin/sh
# desk/clip.sh [preview|sweep|accum|bounces|all] [workdir]: the Raytracer hover clip for clarkipeng.github.io, from scratch.
#
# One camera on the chrome backpack in the coloured room, four stages; every stage keeps what it finished, so rerun to resume:
#   stills  2400x1600, 256 spp, at 2, 3, 5 and 9 max bounces           (bounces cut only)
#   accum   1200x800 converging from 1 to 256 spp, one frame per line of checkpoints.txt
#   orbit   46 frames swinging the camera 0 -> -45 degrees, 2400x1600 at 64 spp, rendered 4 frames per job
#   encode  accum (or the bounce stills) -> the orbit out and back -> 250 ms dissolve to the first frame (seamless loop)
#   sweep   180 frames, 1200x800: one full 360-degree orbit of the chrome backpack, no depth of field,
#           while samples grow from 2 to 256 per frame, fast through the noisy start (2^(7 sqrt t): 62 spp by mid-orbit,
#           2 s of 6 under 32), so the image clears as the camera moves; then 3 s held
#           on the converged last frame, and a 250 ms dissolve back to the first. A counter in the bottom-right corner shows
#           the samples per pixel and rays the renderer actually shot for each frame (its frames/anim_NNNN.spp).
#   preview the sweep itself, small: the same 180-frame orbit, counter and hold, at 400 px wide and 2 to 32 spp, into
#           preview.mp4 in well under an hour; sweep refuses to start until the current look has one, so hours of
#           rendering never go to a look nobody has seen.
#
# sweep.mp4 is the site clip; accum.mp4 and bounces.mp4 are alternates. Output: 1200x800, 30 fps, H.264 High, BT.709, no audio.
# The sizes read on the site card, which shows a frame about 280 px wide (type near its 13 px captions).
# Each render and encode runs through ~/.agentworld/bin/heavy when it exists, so it queues behind other heavy jobs on the machine.
set -e
D=$(cd "$(dirname "$0")" && pwd); R=$D/../raytrace
mode=${1:-sweep}; W=${2:-$D/../desk-out}
mkdir -p "$W/stills" "$W/accum" "$W/orbit" "$W/sweep"
for s in stills accum orbit sweep; do ln -sfn "$D/../backpack" "$W/$s/backpack"; done # the scene loads backpack/backpack.obj from the cwd
export PATH="$D/../.deps/dl-ffmpeg:$PATH" # the vendored ffmpeg from setup-deps.sh, if any
H=; [ -x "$HOME/.agentworld/bin/heavy" ] && H=$HOME/.agentworld/bin/heavy
# Rebuild when any source is newer than the binary, so an old ./raytrace never silently ignores a newer RT_* option.
if [ ! -x "$R" ] || [ -n "$(find "$D/.." -maxdepth 1 \( -name '*.cpp' -o -name '*.h' -o -name build.sh \) -newer "$R")" ]; then $H "$D/../build.sh"; fi
export HEAVY_WAIT=${HEAVY_WAIT:-36000}
renice -n 10 $$ >/dev/null # TASTE.md: renders run at nice 10 and 12 threads, so the shared PC stays usable
export RT_THREADS=12 RT_ASPECT=1.5 RT_LOOKFROM="-200 -40 -190" RT_LOOKAT="0 6 25" RT_VFOV=60 RT_APERTURE=16 RT_CLAMP=10
ORBIT_FRAMES=46

stills() {
  cd "$W/stills"
  for d in 2 3 5 9; do
    [ -s depth$d.ppm ] && continue
    $H env RT_MAXDEPTH=$d "$R" 10 1 2400 256 && mv image.ppm depth$d.ppm
  done
}

accum() {
  # Each frame is the running average so far, so a cut-off run starts over; frames land only when complete (.part, renamed).
  last=$(printf 'frames/frame_%04d.ppm' $(($(wc -l < "$D/checkpoints.txt") - 1)))
  cd "$W/accum"; [ -s "$last" ] && return
  mkdir -p frames; $H env RT_MAXDEPTH=9 RT_CHECKPOINTS="$D/checkpoints.txt" "$R" 10 2 1200 256
}

orbit() {
  cd "$W/orbit"; mkdir -p frames
  a=0
  while [ $a -lt $ORBIT_FRAMES ]; do
    b=$((a + 3)); f=$a; todo=
    while [ $f -le $b ] && [ $f -lt $ORBIT_FRAMES ]; do [ -s "$(printf frames/anim_%04d.ppm $f)" ] || todo=1; f=$((f + 1)); done
    [ -n "$todo" ] && $H env RT_MAXDEPTH=9 RT_ORBIT="0 -45" RT_FRAMES="$a $b" "$R" 10 1 2400 64 $ORBIT_FRAMES
    a=$((a + 4))
  done
}

# The sweep's look, shared by the preview and the full render. Centred on the backpack and close enough that a full circle
# stays inside the room (its walls are 273 from the centre).
# 40 bounces: a path bouncing around the chrome backpack often needs more than 9, and one cut short comes out black (measured
# at 400 px, 128 spp: 0.7% of pixels black at 9, 0.1% at 24, 0.04% at 40, for about 25% more time than 9).
sweep_look() { export RT_MAXDEPTH=40 RT_APERTURE=0 RT_LOOKFROM="-173 -40 -173" RT_LOOKAT="0 6 0" RT_VFOV=70 RT_ORBIT="0 360"; }
# Changes whenever the look can: the scene source, the global and sweep settings. Read from the files, never from memory.
look_key() { cat "$D"/../*.cpp "$D"/../*.h; grep -E '^(export RT_|sweep_look)' "$D/clip.sh"; }

orbit_clip() { # orbit_clip dir width max_spp out.mp4: the sweep's 180 frames into dir, 30 per job (frames on disk are
  # skipped, so rerun to resume), samples growing from 2 to max_spp (fast at first), then encoded with the counter and hold.
  # Frames from another look (or size, or sample count) are deleted first, so a resume never mixes two looks in one clip.
  key=$( (look_key; echo "$2 $3") | cksum); [ "$(cat "$1/look.key" 2>/dev/null)" = "$key" ] || rm -rf "$1/frames"
  sweep_look; mkdir -p "$1/frames"; echo "$key" > "$1/look.key"; ln -sfn "$D/../backpack" "$1/backpack"; cd "$1"
  awk -v m=$3 'BEGIN { for (f = 0; f < 180; f++) printf "%.3f\n", 2 * (m / 2) ^ sqrt(f / 179) }' > spp.txt
  for a in 0 30 60 90 120 150; do
    [ -s "$(printf frames/anim_%04d.ppm $((a + 29)))" ] && continue
    $H env RT_CHECKPOINTS="$1/spp.txt" RT_FRAMES="$a $((a + 29))" "$R" 10 1 $2 $3 180
  done
  sweep_encode "$4"
}

preview() { # the sweep at 400 px and 32 spp, so the look, counter and hold are seen before hours go into them
  rm -rf "$W/sweep/preview"; (orbit_clip "$W/sweep/preview" 400 32 "$W/preview.mp4")
  look_key | cksum > "$W/sweep/preview.key"
}

sweep() { # A full sweep costs hours of the shared PC, so it renders only a look someone has seen at low samples first.
  if [ "$(cat "$W/sweep/preview.key" 2>/dev/null)" != "$(look_key | cksum)" ]; then
    echo "desk/clip.sh sweep: no preview of this look yet. Run 'desk/clip.sh preview', check $W/preview.mp4 is the look the PI asked for, then rerun." >&2
    exit 3
  fi
  orbit_clip "$W/sweep" 1200 256 "$W/sweep.mp4"
}

counter() { # counter n s: ASS subtitles giving each of the n frames the count from its .spp ("<mean spp> <camera rays>"),
  # the last one held until second s (mid closing dissolve), then frame 0's, the frame the clip loops back to.
  # Burned in after the dissolve, so two counts never blend into one another.
  awk -v n=$1 -v sw=$2 'BEGIN {
    print "[Script Info]\nScriptType: v4.00+\nPlayResX: 1200\nPlayResY: 800\n\n[V4+ Styles]"
    print "Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding"
    print "Style: c,Inter Medium,44,&H00FFFFFF,&H00FFFFFF,&H00000000,&H80000000,0,0,0,0,100,100,0,0,1,0,3,3,0,52,44,1"
    print "\n[Events]\nFormat: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text"
    for (f = 0; f <= n; f++) {
      file = sprintf("frames/anim_%04d.spp", f < n ? f : 0); close(file)
      if ((getline line < file) <= 0) { print "missing " file > "/dev/stderr"; exit 1 }
      split(line, v, " "); spp = sprintf(v[1] < 10 ? "%.1f" : "%.0f", v[1]); rays = sprintf("%.1f", v[2] / 1e6)
      text = "{\\fnInter\\b1\\fs128}" spp "{\\fnInter Medium\\b0\\fs44}\\Nsamples per pixel  ·  " rays " M rays"
      t0 = f < n ? int(f * 100 / 30) : int(sw * 100); t1 = f < n - 1 ? int((f + 1) * 100 / 30) : f < n ? int(sw * 100) : 9999 # frame f shows over [f/30, (f+1)/30)
      printf "Dialogue: 0,0:%02d:%02d.%02d,0:%02d:%02d.%02d,c,,0,0,0,,%s\n", t0 / 6000, t0 / 100 % 60, t0 % 100, t1 / 6000, t1 / 100 % 60, t1 % 100, text
    }
  }'
}

sweep_encode() { # sweep_encode out.mp4, in an orbit_clip dir: the 180 frames, 3 s held on the last, a 250 ms dissolve to
  # the first, the counter burned in on top
  counter 180 8.875 > count.ass # midway through the dissolve below (offset 6 + 3 - 0.25, duration 0.25)
  $H ffmpeg -v error -y -framerate 30 -i frames/anim_%04d.ppm -loop 1 -framerate 30 -t 0.3 -i frames/anim_0000.ppm \
    -filter_complex "[0]$S,tpad=stop_mode=clone:stop_duration=3[a];[1]$S[z];[a][z]xfade=fade:duration=0.25:offset=8.75,subtitles=count.ass:fontsdir=$D/fonts,format=yuv420p,setparams=color_primaries=bt709:color_trc=bt709[v]" \
    -map "[v]" $ENC -maxrate 1.6M -bufsize 3.2M "$1" # 9.07 s at 1.6 Mb/s stays under the site's 2 MB per clip
  echo "$1"
}

ENC="-an -c:v libx264 -profile:v high -preset slow -crf 23 -maxrate 2M -bufsize 4M -colorspace bt709 -color_primaries bt709 -color_trc bt709 -color_range tv -movflags +faststart"
S="scale=1200:800:flags=lanczos,setsar=1,fps=30,format=yuv420p"

encode() { # encode accum|bounces
  tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT; i=0 # the orbit out and back: 0..45, 44..0
  for f in $(seq 0 $((ORBIT_FRAMES - 1))) $(seq $((ORBIT_FRAMES - 2)) -1 0); do
    ln -s "$W/orbit/$(printf frames/anim_%04d.ppm $f)" "$tmp/$(printf s_%04d.ppm $i)"; i=$((i + 1))
  done
  orbit=$(echo "$i / 30" | bc -l)
  if [ "$1" = accum ]; then # 90 converge frames (3 s); the orbit dissolves in over their last 250 ms
    first=$W/accum/frames/frame_0000.ppm; start=2.75
    IN="-framerate 30 -i $W/accum/frames/frame_%04d.ppm"
    CHAIN="[0]$S[a];[1]$S[o];[2]$S[z];[a][o]xfade=fade:duration=0.25:offset=2.75[ao]"
  else # one second per bounce count, 250 ms dissolves, then the orbit
    first=$W/stills/depth2.ppm; start=3; IN=
    for d in 2 3 5 9; do IN="$IN -loop 1 -framerate 30 -t 1 -i $W/stills/depth$d.ppm"; done
    CHAIN="[0]$S[a];[1]$S[b];[2]$S[c];[3]$S[d];[4]$S[o];[5]$S[z];[a][b]xfade=fade:duration=0.25:offset=0.75[ab];[ab][c]xfade=fade:duration=0.25:offset=1.5[abc];[abc][d]xfade=fade:duration=0.25:offset=2.25[abcd];[abcd][o]xfade=fade:duration=0.25:offset=3[ao]"
  fi
  $H ffmpeg -v error -y $IN -framerate 30 -i "$tmp/s_%04d.ppm" -loop 1 -framerate 30 -t 0.3 -i "$first" \
    -filter_complex "$CHAIN;[ao][z]xfade=fade:duration=0.25:offset=$(echo "$start + $orbit - 0.25" | bc -l),format=yuv420p,setparams=color_primaries=bt709:color_trc=bt709[v]" \
    -map "[v]" $ENC "$W/$1.mp4"
  rm -rf "$tmp"; echo "$W/$1.mp4"
}

case $mode in
  preview) (preview) ;;
  sweep)   (sweep) ;;
  accum)   (accum); (orbit); encode accum ;;
  bounces) (stills); (orbit); encode bounces ;;
  all)     (sweep); (accum); (stills); (orbit); encode accum; encode bounces ;;
  *) echo "usage: desk/clip.sh [preview|sweep|accum|bounces|all] [workdir]" >&2; exit 2 ;;
esac
