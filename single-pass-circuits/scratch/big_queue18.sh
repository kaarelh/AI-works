#!/bin/bash
# Phi-4 (5-bit): the two edits that carry the main claims of the 14B model, repeated on a second model family.
#   1. the states of every token of the circuit block, layers 12 to 38, and the read-offs (the output's among them)
#   2. the middle gate's value coordinate moved by its gap at three tokens, with a random direction as control
# The edit starts two layers before the first layer at which the value's share along D exceeds 0.9 at either
# token (17 at the token naming the gate), the rule that gives layer 26 in the 14B model (28 at both tokens).
cd /workspace/AI-works/single-pass-circuits
source /workspace/venv/bin/activate
export OPENBLAS_NUM_THREADS=1 MKL_NUM_THREADS=1 OMP_NUM_THREADS=4
while [ ! -f runs/big_queue17.done ]; do sleep 20; done
while pgrep -f "^python -u src/" > /dev/null; do sleep 20; done
GP=/workspace/gguf/phi-4-Q5_K_M.gguf
T=results/lm_depth2_tokens_phi4_q5.json
if [ ! -s $T ]; then
  python -u src/lm_depth2_tokens.py --do states,analyse --model $GP --threads 4 --first_layer 12 \
    --ref runs/acts/phi4_q5_depth2.npz --acts runs/acts/phi4_q5_tokens --out $T > runs/lm_depth2_tokens_phi4_q5.log 2>&1
  echo "$T exit $? $(date -u +%H:%M:%S)"
  python -u src/lm_depth2_tokens.py --do last --ref runs/acts/phi4_q5_depth2.npz --acts runs/acts/phi4_q5_tokens --out $T >> runs/lm_depth2_tokens_phi4_q5.log 2>&1
  echo "$T last exit $? $(date -u +%H:%M:%S)"
fi
touch runs/big_queue18_tokens.done
D=results/lm_depth2_dir_phi4_q5.json
if [ ! -s $D ]; then
  python -u src/lm_depth2_dir.py --model $GP --acts runs/acts/phi4_q5_depth2.npz --threads 4 \
    --conds "D@arg2+nl+use:15,rand@arg2+nl+use:15" --out $D > runs/lm_depth2_dir_phi4_q5.log 2>&1
  echo "$D exit $? $(date -u +%H:%M:%S)"
fi
echo "done $(date -u +%H:%M:%S)"; touch runs/big_queue18.done
