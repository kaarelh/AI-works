#!/bin/bash
# pretrained-LM experiments with sequential variable names (the setting in which the model works best)
cd /workspace/AI-works/single-pass-circuits
source /workspace/venv/bin/activate
export OMP_NUM_THREADS=2
M=Qwen/Qwen2.5-Coder-3B-Instruct
while pgrep -f "src/lm_" > /dev/null; do sleep 5; done
python -u src/checks.py lm --model $M --threads 2 > runs/checks_lm.log 2>&1
python -u src/lm_paths.py --model $M --n 240 --pairs 60 --gates AND,OR,XOR --naming seq --threads 2 \
  --src_layers 22,26,30,34 --dst_layers 6,10,14,18 --out results/lm_paths_coder3b_mixed.json > runs/lm_paths_mixed.log 2>&1
python -u src/lm_probe.py --model $M --n 600 --n_in 4 --n_gates 3 --depth 2 --gates AND,OR,XOR --naming seq --layer_step 2 \
  --threads 2 --out results/lm_probe_coder3b_tree.json > runs/lm_probe_tree.log 2>&1
python -u src/lm_ans.py --model $M --n 160 --n_test 80 --gates AND,OR --naming seq --layer_step 2 --steer_from 12 --scales 1,2 \
  --threads 2 --out results/lm_ans_coder3b_andor.json > runs/lm_ans_andor.log 2>&1
for S in 8 9; do
python -u src/lm_behavior.py --model $M --n 150 --depths 1,2 --naming seq --gates AND,OR,XOR --shot_seed $S --threads 2 \
  --out results/lm_behavior_coder3b_mixed_shots$S.json > runs/lm_behavior_mixed_shots$S.log 2>&1
done
