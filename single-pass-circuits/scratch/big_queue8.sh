#!/bin/bash
# The 14B model alone: whole states of tokens of the gate lines taken from the prompt with the other value of the
# middle gate (lm_depth2_swap.py): the routes, the reference for the direction edit, and its split into the
# coordinate along D and the rest of the state.  Conditions are given as the first argument; the output file is
# extended, and the saved states of the gate lines are reused.
cd /workspace/AI-works/single-pass-circuits
source /workspace/venv/bin/activate
export OPENBLAS_NUM_THREADS=1 MKL_NUM_THREADS=1 OMP_NUM_THREADS=4
G14=/workspace/gguf/Qwen2.5-Coder-14B-Instruct-Q5_K_M.gguf
while pgrep -f "^python -u src/" > /dev/null; do sleep 5; done
echo "start $(date +%T)"
python -u src/lm_depth2_swap.py --model $G14 --acts runs/acts/coder14b_q5_depth2.npz --cache runs/acts/coder14b_q5_swap \
    --threads 4 --conds "$1" --out results/lm_depth2_swap_coder14b_q5.json >> runs/lm_depth2_swap_coder14b_q5.log 2>&1
echo "exit $? $(date +%T)"
echo done > runs/big_queue8.done
