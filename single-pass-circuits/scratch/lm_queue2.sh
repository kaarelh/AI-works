#!/bin/bash
source /workspace/venv/bin/activate
export OMP_NUM_THREADS=2 HF_HOME=/workspace/hf-cache
cd /workspace/AI-works/single-pass-circuits
M=Qwen/Qwen2.5-Coder-3B-Instruct
while pgrep -f "lm_queue1.sh|lm_probe.py|lm_behavior.py|lm_trace.py" >/dev/null; do sleep 5; done
python -u src/lm_trace.py --model $M --pairs 16 --n_in 3 --n_gates 2 --depth 2 --gates AND,OR --layer_step 3 --threads 2 --prefer_path 2 --seed 2 --out results/lm_trace_coder3b_d2_path.json > runs/lm_trace_d2_path.log 2>&1
python -u src/lm_trace.py --model $M --pairs 12 --n_in 4 --n_gates 3 --depth 3 --gates AND,OR --layer_step 3 --threads 2 --prefer_path 2 --seed 3 --out results/lm_trace_coder3b_d3_path.json > runs/lm_trace_d3_path.log 2>&1
echo queue2 done
