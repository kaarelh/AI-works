#!/bin/bash
# lm_queue32.sh: the two two-level edit runs made again after referee E's report, with the corrected scale statistics
# (every pair of prompts counted once; the part of the real change that goes with the gate) and with the random-direction
# control at the line's two tokens and at the token that names the middle gate (finding 8).  The earlier result files are
# kept outside the repository for a comparison of the conditions that both versions have.
cd /workspace/AI-works/single-pass-circuits
source /workspace/venv/bin/activate
export HF_HOME=/workspace/hf-cache HF_HUB_OFFLINE=1
M=Qwen/Qwen2.5-Coder-3B-Instruct
OLD=/tmp/claude-0/s/147155282820/scratchpad/before_referee_E
mkdir -p $OLD
for f in lm_depth2_edit_coder3b.json lm_depth2_edit_coder3b_shots8.json; do
  [ -s results/$f ] && [ ! -s $OLD/$f ] && mv results/$f $OLD/
done
run() { out=$1; log=$2; shift 2; if [ ! -s "$out" ]; then OMP_NUM_THREADS=3 python -u "$@" --threads 3 --out "$out" > $log 2>&1; fi; echo "$(date -u +%H:%M) done $out" >> runs/lm_queue32.progress; }
run results/lm_depth2_edit_coder3b.json runs/lm_depth2_edit.log src/lm_depth2_edit.py --model $M --ref_acts runs/acts/coder3b_depth2.npz
run results/lm_depth2_edit_coder3b_shots8.json runs/lm_depth2_edit_shots8.log src/lm_depth2_edit.py --model $M --shot_seed 8 --ref_acts runs/acts/coder3b_depth2_shots8.npz
echo "$(date -u +%H:%M) finished" >> runs/lm_queue32.progress
touch runs/lm_queue32.finished
