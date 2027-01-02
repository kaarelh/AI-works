#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
src=$PWD
dest=$(mktemp -d)
trap 'rm -rf "$dest"' EXIT
cd "$dest"
python3 "$src/tables.py" --prepare --emit
g++ -I . -O2 -std=c++20 -ftrapv "$src/check.cc" -o check
./check
echo "All interval box tests passed."
