#!/bin/bash
# Part 4, after the notices (scratch/nl_queue4.sh, whose process id is the first argument): write-ins on the pairs at
# single tokens, two codes of a GIVEN input's value written at the token that names the middle gate, and the gate
# word's vector taken from the cells with the other value of c, and that vector at two thirds of its length, which
# is about what the coordinate swap of Part 3 writes of it (14B model).
cd "$(dirname "$0")/.."
source /workspace/venv/bin/activate
export OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=4 MKL_NUM_THREADS=1
M=/workspace/gguf/Qwen2.5-Coder-14B-Instruct-Q5_K_M.gguf
A=runs/acts/coder14b_q5_depth2.npz
T=runs/acts/coder14b_q5_tokens
W=results/lm_depth2_write_coder14b_q5.json
while kill -0 "$1" 2>/dev/null; do sleep 20; done
date -u; echo "notices queue has ended"
python src/lm_depth2_write.py --model $M --acts $A --tokens_acts $T --moves pairs --out $W \
    --conds 'own@use:26,dd@use:26,xdd@use:26,inp@use:26,inp*0.5@use:26,inpa@use:26,inpa*0.5@use:26,own@m_nl:26,dd@m_nl:26,ddc@three:26,dd*0.66@three:26' \
    > runs/logs/write_pairs_b.log 2>&1
date -u; echo "single-token write-ins on the pairs done"
python src/lm_depth2_write.py --model $M --acts $A --tokens_acts $T --moves pairs --cells hidden --out $W \
    --conds 'dd@use:26,inp@use:26,inpa@use:26' > runs/logs/write_hidden_b.log 2>&1
date -u; echo "queue 5 done"
