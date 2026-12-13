#!/bin/bash
# big_queue12.sh (the other models), then the 14B model's two routes crossed again with the last gate held fixed
# across the two middle gates (AND>AND with c at 1, OR>OR with c at 0): first the states, then the cross.
cd /workspace/AI-works/single-pass-circuits
./scratch/big_queue12.sh
source /workspace/venv/bin/activate
export OPENBLAS_NUM_THREADS=1 MKL_NUM_THREADS=1 OMP_NUM_THREADS=4
G14=/workspace/gguf/Qwen2.5-Coder-14B-Instruct-Q5_K_M.gguf
run() { out=$1; log=$2; shift 2; if [ ! -s "$out" ]; then python -u "$@" --threads 4 --out "$out" > "$log" 2>&1; echo "$out exit $? $(date +%T)"; fi; }
run results/lm_depth2_coder14b_q5_same.json runs/lm_depth2_coder14b_q5_same.log src/lm_depth2.py --model $G14 --forms "AND>AND,OR>OR" --save_acts runs/acts/coder14b_q5_depth2_same.npz
run results/lm_depth2_cross_coder14b_q5_same.json runs/lm_depth2_cross_coder14b_q5_same.log src/lm_depth2_cross.py --model $G14 --forms "AND>AND,OR>OR" --acts runs/acts/coder14b_q5_depth2_same.npz
echo "done $(date +%T)"; echo done > runs/big_queue16.done
