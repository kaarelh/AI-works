#!/bin/bash
# finer route split, after queue 4
cd /workspace/AI-works/single-pass-circuits
source /workspace/venv/bin/activate
export OMP_NUM_THREADS=2
M=Qwen/Qwen2.5-Coder-3B-Instruct
while pgrep -f "lm_queue4.sh" > /dev/null || pgrep -f "src/lm_" > /dev/null; do sleep 5; done
python -u src/lm_paths.py --model $M --n 160 --pairs 80 --gates AND,OR --naming seq --threads 2 --do paths --fine 1 \
  --out results/lm_paths_coder3b_andor_fine.json > runs/lm_paths_andor_fine.log 2>&1
python -u src/lm_paths.py --model $M --n 280 --pairs 100 --gates AND,OR,XOR --naming seq --threads 2 --do paths --fine 1 --seed 32 \
  --out results/lm_paths_coder3b_mixed_fine.json > runs/lm_paths_mixed_fine.log 2>&1
