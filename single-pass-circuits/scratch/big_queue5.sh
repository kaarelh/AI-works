#!/bin/bash
# After big_queue4.sh, the 14B model alone: the read-off direction of the middle gate's value moved to the other value
# (lm_depth2_dir.py), then the states of the two forms with an XOR as the last gate, then the states with other solved
# examples; the value-or-count analysis of each saved file follows its run (no model is loaded for it).
cd /workspace/AI-works/single-pass-circuits
source /workspace/venv/bin/activate
export OPENBLAS_NUM_THREADS=1 MKL_NUM_THREADS=1 OMP_NUM_THREADS=4
G14=/workspace/gguf/Qwen2.5-Coder-14B-Instruct-Q5_K_M.gguf
run() { out=$1; log=$2; shift 2; if [ ! -s "$out" ]; then python -u "$@" --threads 4 --out "$out" > "$log" 2>&1; echo "$out exit $? $(date +%T)"; fi; }
cls() { if [ -s runs/acts/$1.npz ] && [ ! -s results/lm_depth2_classes_$2.json ]; then OMP_NUM_THREADS=1 python -u src/lm_depth2_classes.py --acts runs/acts/$1.npz --out results/lm_depth2_classes_$2.json > runs/lm_depth2_classes_$2.log 2>&1; fi; }
until [ -f runs/big_queue4.done ]; do sleep 5; done
while pgrep -f "^python -u src/" > /dev/null; do sleep 5; done
echo "start $(date +%T)"
run results/lm_depth2_dir_coder14b_q5.json runs/lm_depth2_dir_coder14b_q5.log src/lm_depth2_dir.py --model $G14 --acts runs/acts/coder14b_q5_depth2.npz \
    --conds "D@arg2+nl+use:26,rand@arg2+nl+use:26,D@nl:26,D@use:26,D@arg2:26,D@nl:28-28"
run results/lm_depth2_coder14b_q5_xorlast.json runs/lm_depth2_coder14b_q5_xorlast.log src/lm_depth2.py --model $G14 --forms "AND>XOR,OR>XOR" --save_acts runs/acts/coder14b_q5_depth2_xorlast.npz
cls coder14b_q5_depth2_xorlast coder14b_q5_xorlast
run results/lm_depth2_coder14b_q5_shots8.json runs/lm_depth2_coder14b_q5_shots8.log src/lm_depth2.py --model $G14 --shot_seed 8 --save_acts runs/acts/coder14b_q5_depth2_shots8.npz
cls coder14b_q5_depth2_shots8 coder14b_q5_shots8
echo done > runs/big_queue5.done
