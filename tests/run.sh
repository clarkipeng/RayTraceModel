#!/bin/sh
# tests/run.sh: compile and run each tests/*.cpp (headers only, no Assimp), then the desk script tests.
set -e
cd "$(dirname "$0")/.."
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
for t in tests/*.cpp; do
  g++ -std=c++17 -O1 -I . -I external "$t" -o "$T/t"
  "$T/t"
done
sh desk/test-preview-gate.sh
