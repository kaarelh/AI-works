#!/bin/bash
# remaining pretrained-LM jobs after the container restart (one 3B-model process at a time)
cd /workspace/AI-works/single-pass-circuits
source /workspace/venv/bin/activate
export OMP_NUM_THREADS=2
M=Qwen/Qwen2.5-Coder-3B-Instruct
run() { out=$1; log=$2; shift 2; if [ ! -s "$out" ]; then python -u "$@" --out $out > $log 2>&1; fi; }
run results/lm_ans_coder3b_andor.json runs/lm_ans_andor.log src/lm_ans.py --model $M --n 160 --n_test 80 --gates AND,OR --naming seq --layer_step 2 --steer_from 12 --scales 1,2 --threads 2
run results/lm_paths_coder3b_andor_fine.json runs/lm_paths_andor_fine.log src/lm_paths.py --model $M --n 160 --pairs 80 --gates AND,OR --naming seq --threads 2 --do paths --fine 1
run results/lm_inplace_coder3b_andor.json runs/lm_inplace_andor.log src/lm_inplace.py --model $M --n 160 --pairs 120 --gates AND,OR --naming seq --threads 2
for S in 8 9; do
run results/lm_behavior_coder3b_mixed_shots$S.json runs/lm_behavior_mixed_shots$S.log src/lm_behavior.py --model $M --n 150 --depths 1,2 --naming seq --gates AND,OR,XOR --shot_seed $S --threads 2
done
run results/lm_paths_coder3b_mixed_fine.json runs/lm_paths_mixed_fine.log src/lm_paths.py --model $M --n 280 --pairs 100 --gates AND,OR,XOR --naming seq --threads 2 --do paths --fine 1 --seed 32
echo finished > runs/lm_queue7.finished
