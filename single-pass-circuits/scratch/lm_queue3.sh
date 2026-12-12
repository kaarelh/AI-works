#!/bin/bash
# waits for the running LM job, then: behaviour with randomly ordered variable names
cd /workspace/AI-works/single-pass-circuits
source /workspace/venv/bin/activate
export OMP_NUM_THREADS=2
while pgrep -f "src/lm_" > /dev/null; do sleep 5; done
M=Qwen/Qwen2.5-Coder-3B-Instruct
python -u src/lm_behavior.py --model $M --n 200 --depths 1,2 --naming random --gates AND,OR --threads 2 --out results/lm_behavior_coder3b_andor_randnames.json > runs/lm_behavior_andor_rand.log 2>&1
python -u src/lm_behavior.py --model $M --n 300 --depths 1,2 --naming random --gates AND,OR,XOR --threads 2 --out results/lm_behavior_coder3b_mixed_randnames.json > runs/lm_behavior_mixed_rand.log 2>&1
python -u src/lm_behavior.py --model $M --n 300 --depths 1,2,3 --naming seq --gates AND,OR,XOR --threads 2 --out results/lm_behavior_coder3b_mixed_n300.json > runs/lm_behavior_mixed_n300.log 2>&1
