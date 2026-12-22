#!/usr/bin/env bash
# Keep results and checkpoints distributed with the paper unchanged.
set -euo pipefail
cd "$(dirname "$0")"
out="$(mktemp -d "$PWD/reproduction.XXXXXX")"
echo "Experiment output directory $out"
cp -- *.py "$out"/
cd "$out"
python sweep.py
python deep.py
python control.py
python displacement.py
python train_tube.py
python -c 'from exact import run; run(); run(deep=True)'
python stress.py
python attack.py
python search.py
python pack.py
python confirm.py
python summary.py
python deep_check.py
python replay.py --save
