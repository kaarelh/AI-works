#!/bin/bash
# Part 4, after the 14B queue (scratch/nl_queue2.sh, whose process id is the first argument): the main write-ins
# on Phi-4, from the layer at which Part 3 moved Phi-4's value coordinate (15; its states are saved from 12 to 38).
cd "$(dirname "$0")/.."
source /workspace/venv/bin/activate
export OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=4 MKL_NUM_THREADS=1
while kill -0 "$1" 2>/dev/null; do sleep 20; done
date -u; echo "14B queue has ended"
python src/lm_depth2_write.py --model /workspace/gguf/phi-4-Q5_K_M.gguf --acts runs/acts/phi4_q5_depth2.npz \
    --tokens_acts runs/acts/phi4_q5_tokens --moves pairs --out results/lm_depth2_write_phi4_q5.json \
    --conds 'none@three:15,own@three:15,cell@three:15,xcell@three:15,val@three:15,dd@three:15,xdd@three:15' \
    > runs/logs/write_phi4.log 2>&1
date -u; echo "Phi-4 write-ins done"
