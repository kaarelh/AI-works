#!/bin/bash
# After big_queue3.sh: the 14B model on every two-level form (864 prompts), alone on the machine.
cd /workspace/AI-works/single-pass-circuits
source /workspace/venv/bin/activate
export OPENBLAS_NUM_THREADS=1 MKL_NUM_THREADS=1 OMP_NUM_THREADS=4
G14=/workspace/gguf/Qwen2.5-Coder-14B-Instruct-Q5_K_M.gguf
run() { out=$1; log=$2; shift 2; if [ ! -s "$out" ]; then python -u "$@" --threads 4 --out "$out" > "$log" 2>&1; echo "$out exit $? $(date +%T)"; fi; }
until [ -f runs/big_queue3.done ]; do sleep 5; done
while pgrep -f "^python -u src/" > /dev/null; do sleep 5; done
echo "start $(date +%T)"
run results/lm_depth2_forms_coder14b_q5.json runs/lm_depth2_forms_coder14b_q5.log src/lm_depth2_forms.py --model $G14
echo done > runs/big_queue4.done
