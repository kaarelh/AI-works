#!/bin/bash
source /workspace/venv/bin/activate
export OMP_NUM_THREADS=2 HF_HOME=/workspace/hf-cache
cd /workspace/AI-works/single-pass-circuits
M=Qwen/Qwen2.5-Coder-3B-Instruct
while pgrep -f lm_trace.py >/dev/null; do sleep 5; done
python -u src/lm_behavior.py --model $M --n 150 --shots 4 --threads 2 --depths 1,2 --out results/lm_behavior_coder3b_mixed.json > runs/lm_behavior_mixed.log 2>&1
python -u src/lm_probe.py --model $M --n 400 --n_in 3 --n_gates 2 --depth 2 --gates AND,OR --layer_step 2 --threads 2 --out results/lm_probe_coder3b_d2_andor.json > runs/lm_probe_d2_andor.log 2>&1
python -u src/lm_probe.py --model $M --n 400 --n_in 3 --n_gates 2 --depth 2 --gates AND,OR,XOR --layer_step 2 --threads 2 --out results/lm_probe_coder3b_d2_mixed.json > runs/lm_probe_d2_mixed.log 2>&1
echo queue1 done
