#!/bin/bash
# After referee L's report, behind queue 21 (one large model at a time).
# Phi-4: (1) the output coordinate at the last token alone over the whole window 12 to 21 (finding 3.6: the earlier
#        last-token edit ended at layer 18, so the step from it to the three-token edit changed tokens and layers at once);
#        (2) the whole state of `answer` and its `:` from layer 12, before the last token holds the output (finding 3.3:
#        the like-for-like counterpart of the 14B's whole-state swap); (3) both gate lines as a whole (what the gate
#        lines carry of the answer at all; 0.54 in the 14B).  Then the three earlier coordinate edits again, unchanged,
#        so that the result file also holds what is read later on the direction along which the coordinate was written
#        ("on_end_dir", finding 2.2); the answers of those reruns are compared with the earlier ones in the tables.
# 14B:   the output-coordinate edit again for the same reason.
cd /workspace/AI-works/single-pass-circuits
source /workspace/venv/bin/activate
export OPENBLAS_NUM_THREADS=1 MKL_NUM_THREADS=1 OMP_NUM_THREADS=4
until [ -f runs/big_queue21.done ]; do sleep 10; done
echo "start $(date -u +%H:%M:%S)"
GP=/workspace/gguf/phi-4-Q5_K_M.gguf
G14=/workspace/gguf/Qwen2.5-Coder-14B-Instruct-Q5_K_M.gguf
python -u src/lm_depth2_swap.py --model $GP --acts runs/acts/phi4_q5_depth2.npz --cache runs/acts/phi4_q5_swap --tokens_acts runs/acts/phi4_q5_tokens \
  --threads 4 --conds "Oproj@anslast:12-21,full@answord+anscolon:12,full@midline+outline:0" \
  --out results/lm_depth2_swap_phi4_q5.json > runs/lm_depth2_swap_phi4_q5_more.log 2>&1
echo "phi-4 new conditions exit $? $(date -u +%H:%M:%S)"
python -u src/lm_depth2_swap.py --model $GP --acts runs/acts/phi4_q5_depth2.npz --cache runs/acts/phi4_q5_swap --tokens_acts runs/acts/phi4_q5_tokens \
  --threads 4 --conds "Oproj@anslast:12-18,Oproj@answord+anscolon:15-21,Oproj@answord+anscolon+anslast:12-21" \
  --out results/lm_depth2_swap_phi4_q5.json >> runs/lm_depth2_swap_phi4_q5_more.log 2>&1
echo "phi-4 reruns exit $? $(date -u +%H:%M:%S)"
python -u src/lm_depth2_swap.py --model $G14 --acts runs/acts/coder14b_q5_depth2.npz --cache runs/acts/coder14b_q5_swap --tokens_acts runs/acts/coder14b_q5_tokens \
  --threads 4 --conds "Oproj@answord+anscolon:30-36" \
  --out results/lm_depth2_swap_coder14b_q5.json > runs/lm_depth2_swap_coder14b_q5_more.log 2>&1
echo "14B rerun exit $? $(date -u +%H:%M:%S)"
echo "done $(date -u +%H:%M:%S)"; touch runs/big_queue22.done
