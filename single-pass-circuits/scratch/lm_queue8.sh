#!/bin/bash
# pretrained-LM jobs, one model process at a time
cd /workspace/AI-works/single-pass-circuits
source /workspace/venv/bin/activate
export OMP_NUM_THREADS=2 HF_HOME=/workspace/hf-cache HF_HUB_OFFLINE=1
M=Qwen/Qwen2.5-Coder-3B-Instruct
P=microsoft/Phi-4-mini-instruct
run() { out=$1; log=$2; shift 2; if [ ! -s "$out" ]; then python -u "$@" --out $out > $log 2>&1; fi; }
rm -f results/lm_ans_coder3b_andor.json
run results/lm_ans_coder3b_andor.json runs/lm_ans_andor.log src/lm_ans.py --model $M --n 160 --n_test 80 --gates AND,OR --naming seq --layer_step 2 \
  --steer_layers 22,24,26,28 --dirs mid,c,out,rand --scales 1,2 --held_from 0,20,24 --held_dirs mid,c,a,out,rand --threads 2
run results/lm_paths_coder3b_andor_fine.json runs/lm_paths_andor_fine.log src/lm_paths.py --model $M --n 160 --pairs 80 --gates AND,OR --naming seq --threads 2 --do paths --fine 1
run results/lm_inplace_coder3b_andor.json runs/lm_inplace_andor.log src/lm_inplace.py --model $M --n 160 --pairs 120 --pairs_in 30 --gates AND,OR --naming seq --threads 2
for S in 8 9; do
run results/lm_behavior_coder3b_mixed_shots$S.json runs/lm_behavior_mixed_shots$S.log src/lm_behavior.py --model $M --n 100 --depths 1,2 --naming seq --gates AND,OR,XOR --shot_seed $S --threads 2
done
python -u src/checks.py lm --model $P --threads 2 > runs/checks_lm_phi4.log 2>&1
run results/lm_behavior_phi4mini_mixed.json runs/lm_behavior_phi4_mixed.log src/lm_behavior.py --model $P --n 100 --depths 1,2 --naming seq --gates AND,OR,XOR --threads 2
run results/lm_paths_phi4mini_mixed.json runs/lm_paths_phi4_mixed.log src/lm_paths.py --model $P --n 240 --pairs 60 --gates AND,OR,XOR --naming seq --threads 2 --do paths
echo finished > runs/lm_queue8.finished
