#!/bin/bash
# Part 4, after the split of the three tokens: the whole-state write-in at the first operand's token alone and at both
# operand tokens, on all moves of the open cells.  The split showed that the second operand's token holds something
# about both operands (its states of the assignment (1,0) hold an AND's answer down, and its states of (0,0), with the
# same second operand, do not).  These two runs test the reading that the token holds how the gate stands given what
# the first operand left open.  Waits for queue 9 (first argument: its process id), since one large model fits in
# memory at a time.
cd "$(dirname "$0")/.."
source /workspace/venv/bin/activate
export OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=4 MKL_NUM_THREADS=1
M=/workspace/gguf/Qwen2.5-Coder-14B-Instruct-Q5_K_M.gguf
A=runs/acts/coder14b_q5_depth2.npz
T=runs/acts/coder14b_q5_tokens
W=results/lm_depth2_write_coder14b_q5.json
while kill -0 "$1" 2>/dev/null; do sleep 15; done
date -u; echo "queue 9 ended"
python src/lm_depth2_write.py --model $M --acts $A --tokens_acts $T --out $W \
    --conds 'own@m_a+m_b:26,own@m_a:26' > runs/logs/write_operands.log 2>&1
date -u; echo "queue 10 done"
