#!/bin/sh
# desk/test-preview-gate.sh: `clip.sh sweep` refuses to render a look with no preview, or a stale one, and renders once
# the preview matches. Hermetic: a copy of clip.sh beside a stub ./raytrace that only records it ran; no queue, no render.
set -e
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
mkdir -p "$T/desk" "$T/backpack" "$T/home"
cp "$(dirname "$0")/clip.sh" "$T/desk/clip.sh"
echo 'int main() {}' > "$T/main.cpp"; touch "$T/vec3.h"
printf '#!/bin/sh\ntouch "%s/rendered"; exit 7\n' "$T" > "$T/raytrace"; chmod +x "$T/raytrace"; touch "$T/raytrace" # newer than main.cpp: no rebuild
run() { HOME=$T/home sh "$T/desk/clip.sh" sweep "$T/out" 2>"$T/err"; }
fail() { echo "FAIL: $1" >&2; exit 1; }

rc=0; run || rc=$?; [ $rc -eq 3 ] || fail "sweep with no preview exited $rc, not 3"
grep -q "desk/clip.sh preview" "$T/err" || fail "the refusal does not say to run the preview"
[ -e "$T/rendered" ] && fail "the renderer ran with no preview"

echo stale > "$T/out/sweep/preview.key"
run && fail "sweep ran with a stale preview"
[ -e "$T/rendered" ] && fail "the renderer ran with a stale preview"

# The key preview() writes for this look; then the sweep goes ahead (the stub renderer exits 7 once it has run, which set -e passes up).
D=$T/desk; eval "$(grep '^look_key()' "$D/clip.sh")"; look_key | cksum > "$T/out/sweep/preview.key"
mkdir -p "$T/out/sweep/frames"; echo old > "$T/out/sweep/frames/anim_0000.ppm" # a frame left by an earlier look
rc=0; run || rc=$?; [ $rc -eq 7 ] || fail "sweep with a matching preview exited $rc, not the stub renderer's 7"
[ -e "$T/rendered" ] || fail "sweep did not render with a matching preview"
[ -e "$T/out/sweep/frames/anim_0000.ppm" ] && fail "sweep kept a frame from another look, which a resume would put in the clip"

echo 'int main() { return 0; }' > "$T/main.cpp"; rm "$T/rendered"; touch "$T/raytrace"
rc=0; run || rc=$?; [ $rc -eq 3 ] || fail "sweep after a source change exited $rc, not 3"
[ -e "$T/rendered" ] && fail "sweep rendered after the scene source changed"
echo "ok: the sweep renders only a previewed look, and never reuses frames of another"
