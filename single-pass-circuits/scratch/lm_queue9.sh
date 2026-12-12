#!/bin/bash
# pretrained-LM jobs, one model process at a time (replaces lm_queue8.sh after its first job)
cd /workspace/AI-works/single-pass-circuits
source /workspace/venv/bin/activate
export OMP_NUM_THREADS=2 HF_HOME=/workspace/hf-cache HF_HUB_OFFLINE=1
M=Qwen/Qwen2.5-Coder-3B-Instruct
P=microsoft/Phi-4-mini-instruct
run() { out=$1; log=$2; shift 2; if [ ! -s "$out" ]; then python -u "$@" --out $out > $log 2>&1; fi; }
while kill -0 1066 2>/dev/null; do sleep 10; done   # the answer-token run started by lm_queue8.sh
run results/lm_operands_coder3b.json runs/lm_operands.log src/lm_operands.py --model $M --n 240 --n_test 96 --threads 2
run results/lm_inplace_coder3b_andor.json runs/lm_inplace_andor.log src/lm_inplace.py --model $M --n 160 --pairs 120 --pairs_in 30 --gates AND,OR --naming seq --threads 2
run results/lm_paths_coder3b_andor_fine.json runs/lm_paths_andor_fine.log src/lm_paths.py --model $M --n 160 --pairs 80 --gates AND,OR --naming seq --threads 2 --do paths --fine 1
for S in 8 9; do
run results/lm_behavior_coder3b_mixed_shots$S.json runs/lm_behavior_mixed_shots$S.log src/lm_behavior.py --model $M --n 100 --depths 1,2 --naming seq --gates AND,OR,XOR --shot_seed $S --threads 2
done
python -u src/checks.py lm --model $P --threads 2 > runs/checks_lm_phi4.log 2>&1
run results/lm_behavior_phi4mini_mixed.json runs/lm_behavior_phi4_mixed.log src/lm_behavior.py --model $P --n 100 --depths 1,2 --naming seq --gates AND,OR,XOR --threads 2
run results/lm_paths_phi4mini_mixed.json runs/lm_paths_phi4_mixed.log src/lm_paths.py --model $P --n 240 --pairs 60 --gates AND,OR,XOR --naming seq --threads 2 --do paths
echo finished > runs/lm_queue9.finished
