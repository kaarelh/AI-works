#!/bin/bash
# after lm_queue15.sh: do the results depend on which solved examples are in the prompt?  Depth-2 AND/OR behaviour
# and the unedited depth-1 run (logit by cell, count check, cell geometry) with two other draws of the examples.
cd /workspace/AI-works/single-pass-circuits
source /workspace/venv/bin/activate
export OMP_NUM_THREADS=2 HF_HOME=/workspace/hf-cache HF_HUB_OFFLINE=1
M=Qwen/Qwen2.5-Coder-3B-Instruct
run() { out=$1; log=$2; shift 2; if [ ! -s "$out" ]; then python -u "$@" --out $out > $log 2>&1; fi; }
while [ ! -f runs/lm_queue15.finished ]; do sleep 10; done
for S in 8 9; do
run results/lm_behavior_coder3b_andor_shots$S.json runs/lm_behavior_andor_shots$S.log src/lm_behavior.py --model $M --n 80 --depths 1,2 --naming seq --gates AND,OR --shot_seed $S --threads 2
done
run results/lm_operands_coder3b_allcells_shots8.json runs/lm_operands_allcells_shots8.log src/lm_operands.py --model $M --gates AND,OR,XOR --n 576 --base_only 1 --shot_seed 8 --threads 2
echo finished > runs/lm_queue16.finished
