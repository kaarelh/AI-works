#!/bin/bash
# Behaviour of a larger model given as a GGUF file: accuracy by depth, and the 192 two-level prompts unedited.
# usage: scratch/big_screen.sh <gguf file> <tag> <threads> [full|short]
cd /workspace/AI-works/single-pass-circuits
source /workspace/venv/bin/activate
export OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=$3 MKL_NUM_THREADS=1
G=$1; T=$2; TH=$3; MODE=${4:-full}
run() { out=$1; log=$2; shift 2; if [ ! -s "$out" ]; then python -u "$@" --out "$out" > "$log" 2>&1; fi; }
if [ $MODE = full ]; then N=300; else N=100; fi
run results/lm_behavior_${T}_mixed_n$N.json runs/lm_behavior_${T}_mixed_n$N.log src/lm_behavior.py --model $G --n $N --depths 1,2,3,4 --naming seq --gates AND,OR,XOR --threads $TH
run results/lm_depth2_${T}.json runs/lm_depth2_${T}.log src/lm_depth2.py --model $G --save_acts runs/acts/${T}_depth2.npz --threads $TH
run results/lm_depth2_${T}_shots8.json runs/lm_depth2_${T}_shots8.log src/lm_depth2.py --model $G --shot_seed 8 --save_acts runs/acts/${T}_depth2_shots8.npz --threads $TH
for S in 8 9; do
  run results/lm_behavior_${T}_mixed_shots$S.json runs/lm_behavior_${T}_mixed_shots$S.log src/lm_behavior.py --model $G --n 100 --depths 1,2,3 --naming seq --gates AND,OR,XOR --shot_seed $S --threads $TH
done
run results/lm_behavior_${T}_andor.json runs/lm_behavior_${T}_andor.log src/lm_behavior.py --model $G --n 80 --depths 1,2,3,4 --naming seq --gates AND,OR --threads $TH
run results/lm_behavior_${T}_xor.json runs/lm_behavior_${T}_xor.log src/lm_behavior.py --model $G --n 80 --depths 1,2,3,4 --naming seq --gates XOR --threads $TH
echo done > runs/big_screen_${T}.done
