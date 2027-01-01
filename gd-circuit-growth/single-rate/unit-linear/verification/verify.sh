#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
cp ./*.py ./*.cpp ./*.hpp "$out/"
cd "$out"
for program in moments signs; do
    g++ -std=c++17 -ffp-contract=off -fno-fast-math -O3 "$program.cpp" -o "$program"
done
python3 tail.py
python3 forward.py
./moments
python3 reverse.py
./signs
