#!/bin/bash
# After big_queue5.sh, the 14B model alone: every prompt of the three-level chains, unedited, with the states of eight
# tokens saved (lm_depth3_chain.py --do states; the analysis of the saved states follows in the same call).
cd /workspace/AI-works/single-pass-circuits
source /workspace/venv/bin/activate
export OPENBLAS_NUM_THREADS=1 MKL_NUM_THREADS=1 OMP_NUM_THREADS=4
G14=/workspace/gguf/Qwen2.5-Coder-14B-Instruct-Q5_K_M.gguf
until [ -f runs/big_queue5.done ]; do sleep 5; done
while pgrep -f "^python -u src/" > /dev/null; do sleep 5; done
echo "start $(date +%T)"
if [ ! -s results/lm_depth3_coder14b_q5.json ]; then
  python -u src/lm_depth3_chain.py --do states --model $G14 --threads 4 --acts runs/acts/coder14b_q5_depth3 --first_layer 16 \
      --out results/lm_depth3_coder14b_q5.json > runs/lm_depth3_coder14b_q5.log 2>&1
  echo "states exit $? $(date +%T)"
fi
echo done > runs/big_queue6.done
