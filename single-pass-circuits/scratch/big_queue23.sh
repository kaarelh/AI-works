#!/bin/bash
# After referee M's report.  14B model: the random-direction controls of the input edit a second time, with another
# draw of the directions (--seed 1), and with the larger control (Irandl, a new direction at every layer) at the second
# operand's token as well, where the first runs had only the smaller one.  The first runs' two files (open and hidden
# cells) share one draw, because both were made with --seed 0 and the directions are drawn in a fixed order.
cd /workspace/AI-works/single-pass-circuits
source /workspace/venv/bin/activate
export OPENBLAS_NUM_THREADS=1 MKL_NUM_THREADS=1 OMP_NUM_THREADS=4
G14=/workspace/gguf/Qwen2.5-Coder-14B-Instruct-Q5_K_M.gguf
C="Irand@midarg1:16,Irandl@midarg1:16,Irand@arg2:16,Irandl@arg2:16"
python -u src/lm_depth2_cross.py --model $G14 --acts runs/acts/coder14b_q5_depth2.npz --threads 4 --seed 1 --conds "$C" \
  --out results/lm_depth2_cross_coder14b_q5_rand_s1.json > runs/lm_depth2_cross_coder14b_q5_rand_s1.log 2>&1
echo "rand, second draw (open cells) exit $? $(date -u +%H:%M:%S)"
python -u src/lm_depth2_cross.py --model $G14 --acts runs/acts/coder14b_q5_depth2.npz --threads 4 --seed 1 --hidden 2 --conds "$C" \
  --out results/lm_depth2_cross_coder14b_q5_rand_s1_hidden.json > runs/lm_depth2_cross_coder14b_q5_rand_s1_hidden.log 2>&1
echo "rand, second draw (hidden cells) exit $? $(date -u +%H:%M:%S)"
echo "done $(date -u +%H:%M:%S)"; touch runs/big_queue23.done
