#!/bin/bash
# Part 4, after scratch/nl_queue5.sh (whose process id is the first argument): the controls asked for by referee O.
# All moves of the open cells with the three tokens split in two: the second operand's own token alone, and the two
# tokens that hold the gate's value without being an operand's token (the newline of the middle line and the token
# that names the middle gate in the last line), for the whole state and for each word's own vector.  Then, on the
# pairs: the two words' vectors with the sign reversed, the other word's vector taken from its own open cells, and
# the other word's vector at the doses that give it the own vector's length (14B model).
cd "$(dirname "$0")/.."
source /workspace/venv/bin/activate
export OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=4 MKL_NUM_THREADS=1
M=/workspace/gguf/Qwen2.5-Coder-14B-Instruct-Q5_K_M.gguf
A=runs/acts/coder14b_q5_depth2.npz
T=runs/acts/coder14b_q5_tokens
W=results/lm_depth2_write_coder14b_q5.json
while kill -0 "$1" 2>/dev/null; do sleep 20; done
date -u; echo "queue 5 has ended"
python src/lm_depth2_write.py --model $M --acts $A --tokens_acts $T --out $W \
    --conds 'own@m_b:26,own@m_nl+use:26,dd@m_nl+use:26,xdd@m_nl+use:26' > runs/logs/write_split.log 2>&1
date -u; echo "token split on all moves done"
python src/lm_depth2_write.py --model $M --acts $A --tokens_acts $T --moves pairs --out $W \
    --conds 'dd*-1@three:26,xdd*-1@three:26,xddc@three:26,xdd*0.75@three:26,xdd*1.15@three:26' > runs/logs/write_pairs_c.log 2>&1
date -u; echo "queue 6 done"
