#!/bin/bash
# one-coordinate interventions at the gate lines, after queue 5
cd /workspace/AI-works/single-pass-circuits
source /workspace/venv/bin/activate
export OMP_NUM_THREADS=2
M=Qwen/Qwen2.5-Coder-3B-Instruct
while pgrep -f "lm_queue4.sh" > /dev/null || pgrep -f "lm_queue5.sh" > /dev/null || pgrep -f "src/lm_" > /dev/null; do sleep 5; done
python -u src/lm_inplace.py --model $M --n 160 --pairs 120 --gates AND,OR --naming seq --threads 2 \
  --out results/lm_inplace_coder3b_andor.json > runs/lm_inplace_andor.log 2>&1
