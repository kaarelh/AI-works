#!/bin/bash
# After big_queue11.sh.  The 14B model: the coordinate along D at the three tokens (second operand and newline of the
# middle gate's line, token naming the gate in the last line), from layer 26 on, crossed between the four assignments
# of the middle gate's operands in every open cell; and do(input) at a use site: the coordinate of "the value of the
# named input" at the token naming the middle gate's first (second) operand, from layer 16 on, set to that of the prompt
# with the operand flipped, with the read-offs of the gate's value downstream.
cd /workspace/AI-works/single-pass-circuits
source /workspace/venv/bin/activate
export OPENBLAS_NUM_THREADS=1 MKL_NUM_THREADS=1 OMP_NUM_THREADS=4
G14=/workspace/gguf/Qwen2.5-Coder-14B-Instruct-Q5_K_M.gguf
while pgrep -f "^python -u src/" > /dev/null; do sleep 5; done
echo "start $(date +%T)"
if [ ! -s results/lm_depth2_cross_coder14b_q5_coord.json ]; then
  python -u src/lm_depth2_cross.py --model $G14 --acts runs/acts/coder14b_q5_depth2.npz --conds "Dproj@arg2+nl+use:26,Iproj@midarg1:16,Iproj@arg2:16,Iset@midarg1:16" --threads 4 \
      --out results/lm_depth2_cross_coder14b_q5_coord.json > runs/lm_depth2_cross_coder14b_q5_coord.log 2>&1
  echo "coordinate cross exit $? $(date +%T)"
fi
echo "done $(date +%T)"; echo done > runs/big_queue14.done
