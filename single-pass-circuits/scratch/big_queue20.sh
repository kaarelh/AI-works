#!/bin/bash
# After big_queue19.sh.  Phi-4: the output's coordinate written at the last token, and at all three answer tokens.
# Chosen AFTER the read-offs of Phi-4 were seen (so not one of the two edits fixed in advance): in Phi-4 the last
# token itself holds the output from layer 18 on (AUC 1.00, shares above 0.9 under both last gates), where the 14B
# model's last token holds it only in the last two layers saved.  The window at the last token follows the same rule
# as at the `:`: the seven layers that end at the first layer at which both shares exceed 0.9 (18, so 12 to 18).  The
# third condition takes the three tokens over the union of the two windows (12 to 21).
cd /workspace/AI-works/single-pass-circuits
source /workspace/venv/bin/activate
export OPENBLAS_NUM_THREADS=1 MKL_NUM_THREADS=1 OMP_NUM_THREADS=4
while [ ! -f runs/big_queue19.done ]; do sleep 20; done
while pgrep -f "^python -u src/" > /dev/null; do sleep 20; done
GP=/workspace/gguf/phi-4-Q5_K_M.gguf
S=results/lm_depth2_swap_phi4_q5.json
python -u src/lm_depth2_swap.py --model $GP --acts runs/acts/phi4_q5_depth2.npz --cache runs/acts/phi4_q5_swap \
  --tokens_acts runs/acts/phi4_q5_tokens --threads 4 \
  --conds "Oproj@anslast:12-18,Oproj@answord+anscolon+anslast:12-21" --out $S >> runs/lm_depth2_swap_phi4_q5.log 2>&1
echo "$S follow-up exit $? $(date -u +%H:%M:%S)"
python src/lm_depth2_swap.py --layout_only 1 --acts runs/acts/phi4_q5_depth2.npz --out $S >> runs/lm_depth2_swap_phi4_q5.log 2>&1
echo "$S layout exit $? $(date -u +%H:%M:%S)"
echo "done $(date -u +%H:%M:%S)"; touch runs/big_queue20.done
