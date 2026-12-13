#!/bin/bash
# The 14B model alone (it does not fit in memory next to another loaded model): accuracy by depth, then the two-level
# decomposition.  Waits until no other model run is alive.
cd /workspace/AI-works/single-pass-circuits
source /workspace/venv/bin/activate
export OPENBLAS_NUM_THREADS=1 MKL_NUM_THREADS=1 OMP_NUM_THREADS=4
G14=/workspace/gguf/Qwen2.5-Coder-14B-Instruct-Q5_K_M.gguf
run() { out=$1; log=$2; shift 2; if [ ! -s "$out" ]; then python -u "$@" --threads 4 --out "$out" > "$log" 2>&1; echo "$out exit $? $(date +%T)"; fi; }
while pgrep -f "src/(_old_)?lm_" > /dev/null; do sleep 5; done
echo "start $(date +%T)"
run results/lm_behavior_coder14b_q5_mixed_n100.json runs/lm_behavior_coder14b_q5_mixed_n100.log src/lm_behavior.py --model $G14 --n 100 --depths 1,2,3,4 --naming seq --gates AND,OR,XOR
run results/lm_depth2_coder14b_q5.json runs/lm_depth2_coder14b_q5.log src/lm_depth2.py --model $G14 --save_acts runs/acts/coder14b_q5_depth2.npz
echo done > runs/big_queue3.done
