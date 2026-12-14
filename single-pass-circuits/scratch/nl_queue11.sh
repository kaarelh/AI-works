#!/bin/bash
# Part 4, after the nineteenth review (referee S, finding 18): the plain report of var4 with the other digit in the
# transcript and no edit.  It measures in logits how much of the report comes from the digit that the transcript shows,
# which the README settles only by counting right and wrong reports.  Stored in a file of its own, so that the file of
# queue 9 stays as it is.  Waits for queue 10 (first argument: its process id), since one large model fits in memory.
cd "$(dirname "$0")/.."
source /workspace/venv/bin/activate
export OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=4 MKL_NUM_THREADS=1
M=/workspace/gguf/Qwen2.5-Coder-14B-Instruct-Q5_K_M.gguf
A=runs/acts/coder14b_q5_depth2.npz
S=runs/acts/coder14b_q5_chat
C=results/lm_chat_swapvalue_coder14b_q5.json
while kill -0 "$1" 2>/dev/null; do sleep 15; done
date -u; echo "queue 10 ended"
python -u src/lm_chat_report.py --model $M --acts $A --states $S --threads 4 --stage run --conds swapdigit \
    --questions value,told --out $C > runs/logs/chat_swapvalue.log 2>&1
date -u; echo "queue 11 done"
