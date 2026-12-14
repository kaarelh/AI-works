#!/bin/bash
# Part 4, after the Phi-4 write-ins (scratch/nl_queue3.sh, whose process id is the first argument): the 14B model is
# told before it reads the circuit that the middle variable's line will be overwritten, and the edit is then made.
cd "$(dirname "$0")/.."
source /workspace/venv/bin/activate
export OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=4 MKL_NUM_THREADS=1
while kill -0 "$1" 2>/dev/null; do sleep 20; done
date -u; echo "Phi-4 queue has ended"
if [ -s results/lm_chat_report_coder14b_q5.json ]; then CHK="--check results/lm_chat_report_coder14b_q5.json"; else CHK=""; fi
python src/lm_chat_warn.py --model /workspace/gguf/Qwen2.5-Coder-14B-Instruct-Q5_K_M.gguf --acts runs/acts/coder14b_q5_depth2.npz \
    --notices kept,warned,told $CHK --out results/lm_chat_warn_coder14b_q5.json > runs/logs/chat_warn.log 2>&1
date -u; echo "notices done"
