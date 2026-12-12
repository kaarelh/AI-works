#!/bin/bash
# pretrained-LM jobs in order of importance, one model process at a time (replaces lm_queue9.sh and lm_queue10.sh)
cd /workspace/AI-works/single-pass-circuits
source /workspace/venv/bin/activate
export OMP_NUM_THREADS=2 HF_HOME=/workspace/hf-cache HF_HUB_OFFLINE=1
M=Qwen/Qwen2.5-Coder-3B-Instruct
P=microsoft/Phi-4-mini-instruct
run() { out=$1; log=$2; shift 2; if [ ! -s "$out" ]; then python -u "$@" --out $out > $log 2>&1; fi; }
run results/lm_operands_coder3b.json runs/lm_operands.log src/lm_operands.py --model $M --n 240 --n_test 96 --dirs_from own --held_from 0 --held_scales 1,2 --add_layers 24,26 --scales 1,2 --threads 2
run results/lm_ans_coder3b_andor_geom.json runs/lm_ans_geom.log src/lm_ans.py --model $M --n 160 --n_test 80 --gates AND,OR --naming seq --do geom --threads 2
run results/lm_inplace_coder3b_andor.json runs/lm_inplace_andor.log src/lm_inplace.py --model $M --n 160 --pairs 120 --pairs_in 30 --gates AND,OR --naming seq --threads 2
run results/lm_operands_coder3b_pooled.json runs/lm_operands_pooled.log src/lm_operands.py --model $M --n 240 --n_test 96 --dirs_from pooled --vars x,u,out,rand --held_from 0 --held_scales 1,2 --add_layers 26 --scales 1,2 --threads 2
for S in 8 9; do
run results/lm_behavior_coder3b_mixed_shots$S.json runs/lm_behavior_mixed_shots$S.log src/lm_behavior.py --model $M --n 100 --depths 1,2 --naming seq --gates AND,OR,XOR --shot_seed $S --threads 2
done
python -u src/checks.py lm --model $P --threads 2 > runs/checks_lm_phi4.log 2>&1
run results/lm_behavior_phi4mini_mixed.json runs/lm_behavior_phi4_mixed.log src/lm_behavior.py --model $P --n 100 --depths 1,2 --naming seq --gates AND,OR,XOR --threads 2
run results/lm_paths_phi4mini_mixed.json runs/lm_paths_phi4_mixed.log src/lm_paths.py --model $P --n 240 --pairs 60 --gates AND,OR,XOR --naming seq --threads 2 --do paths
run results/lm_paths_coder3b_andor_fine.json runs/lm_paths_andor_fine.log src/lm_paths.py --model $M --n 160 --pairs 80 --gates AND,OR --naming seq --threads 2 --do paths --fine 1
echo finished > runs/lm_queue11.finished
