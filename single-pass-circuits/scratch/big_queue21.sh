#!/bin/bash
# After referee L's report.  14B model: the control that the input edit lacked.  The fixed step of Istep, with the same
# signs, is written along a random direction orthogonal to the input-value direction: Irand holds one random direction
# over the layers (a displacement of one step), Irandl draws a new one at every layer (the displacements add up, so it
# is larger than the edit).  First operand's token with both controls, second operand's token with the held one; in the
# cells where the last gate is open and in those where it hides the middle gate.
cd /workspace/AI-works/single-pass-circuits
source /workspace/venv/bin/activate
export OPENBLAS_NUM_THREADS=1 MKL_NUM_THREADS=1 OMP_NUM_THREADS=4
G14=/workspace/gguf/Qwen2.5-Coder-14B-Instruct-Q5_K_M.gguf
C="Irand@midarg1:16,Irandl@midarg1:16,Irand@arg2:16"
python -u src/lm_depth2_cross.py --model $G14 --acts runs/acts/coder14b_q5_depth2.npz --threads 4 --conds "$C" \
  --out results/lm_depth2_cross_coder14b_q5_rand.json > runs/lm_depth2_cross_coder14b_q5_rand.log 2>&1
echo "rand (open cells) exit $? $(date -u +%H:%M:%S)"
python -u src/lm_depth2_cross.py --model $G14 --acts runs/acts/coder14b_q5_depth2.npz --threads 4 --hidden 2 --conds "$C" \
  --out results/lm_depth2_cross_coder14b_q5_rand_hidden.json > runs/lm_depth2_cross_coder14b_q5_rand_hidden.log 2>&1
echo "rand (hidden cells) exit $? $(date -u +%H:%M:%S)"
echo "done $(date -u +%H:%M:%S)"; touch runs/big_queue21.done
