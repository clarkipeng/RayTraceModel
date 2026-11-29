# AGENTS.md

Mechanics for this repo; judgment is in TASTE.md.

- Run `./setup-deps.sh` once (Linux x86-64: it vendors CMake, Assimp and ffmpeg into `.deps`), then `./build.sh`, which builds `./raytrace`.
- Render at `nice -n 10` with `RT_THREADS=12` (never above 16): the variable only lowers the thread count, so the shared PC stays usable.
