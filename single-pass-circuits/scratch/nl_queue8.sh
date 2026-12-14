#!/bin/bash
# Part 4: one run that scratch/nl_queue7.sh leaves out (referee O, 2.11): the other gate word's vector written at the
# newline of the middle line alone, on the pairs.  The newline comes before the last line is read, so the other word's
# vector is free there of the asymmetry it has at the token in the last line.  Waits for queue 7 (first argument: its
# process id), since one large model fits in memory at a time.
cd "$(dirname "$0")/.."
source /workspace/venv/bin/activate
export OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=4 MKL_NUM_THREADS=1
M=/workspace/gguf/Qwen2.5-Coder-14B-Instruct-Q5_K_M.gguf
A=runs/acts/coder14b_q5_depth2.npz
T=runs/acts/coder14b_q5_tokens
W=results/lm_depth2_write_coder14b_q5.json
while kill -0 "$1" 2>/dev/null; do sleep 15; done
date -u; echo "queue 7 ended"
python src/lm_depth2_write.py --model $M --acts $A --tokens_acts $T --moves pairs --out $W \
    --conds 'xdd@m_nl:26' > runs/logs/write_pairs_c.log 2>&1
date -u; echo "queue 8 done"
