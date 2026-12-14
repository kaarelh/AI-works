#!/bin/bash
# Referee P: the saved-state measures again with the added fields, and on the second draw of the solved examples.
cd /workspace/AI-works/single-pass-circuits
source /workspace/venv/bin/activate
export OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 MKL_NUM_THREADS=1
S=/tmp/claude-0/s/147155282820/scratchpad/p4fix
L=runs/logs/p4_geom_rerun.log
date -u > $L
DENSE=22,23,24,25,26,27,28,29,30,31,32,33,34,35,36,37,38,39,40,41,42,43,44,45,46
nice -n 10 python -u src/lm_depth2_geom.py --acts runs/acts/coder14b_q5_depth2_shots8.npz --tokens m_b,m_nl,use --layers $DENSE \
  --out $S/geom_14b_shots8.json > runs/logs/geom_coder14b_q5_shots8.log 2>&1; echo "second draw done $(date -u)" >> $L
nice -n 10 python -u src/lm_depth2_geom.py --acts runs/acts/coder14b_q5_depth2.npz --tokens m_b,m_nl,use --layers $DENSE \
  --out $S/geom_14b_dense.json > runs/logs/geom_coder14b_q5_dense.log 2>&1; echo "first draw dense done $(date -u)" >> $L
nice -n 10 python -u src/lm_depth2_geom.py --acts runs/acts/coder14b_q5_depth2.npz --tokens_acts runs/acts/coder14b_q5_tokens \
  --tokens m_gate,m_a,m_b,m_nl,use,cuse,o_nl,ans_word,ans_colon,ans_last --layers 22,24,26,28,30,34,40,46 \
  --out $S/geom_14b.json > $S/geom_14b.log 2>&1; echo "first draw done $(date -u)" >> $L
nice -n 10 python -u src/lm_depth2_geom.py --acts runs/acts/phi4_q5_depth2.npz --tokens_acts runs/acts/phi4_q5_tokens \
  --tokens m_gate,m_a,m_b,m_nl,use,cuse,o_nl,ans_word,ans_colon,ans_last --layers 12,14,16,18,20,22,24,28,32,38 \
  --out $S/geom_phi4.json > $S/geom_phi4.log 2>&1; echo "phi4 done $(date -u)" >> $L
echo "geometry rerun done" >> $L
