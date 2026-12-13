#!/bin/bash
# After big_queue10.sh.  The 14B model only:
#   the read-off direction of the OUTPUT at the first two answer tokens: its coordinate, the rest of the state and
#     the whole state taken from the paired prompt (does the answer follow the coordinate?)
#   the middle gate's coordinate at the newline of its own line alone (do the copies in the last line follow?)
#   three-level chains: states of ten tokens, read-off directions of the two inner variables and of the output
cd /workspace/AI-works/single-pass-circuits
source /workspace/venv/bin/activate
export OPENBLAS_NUM_THREADS=1 MKL_NUM_THREADS=1 OMP_NUM_THREADS=4
G14=/workspace/gguf/Qwen2.5-Coder-14B-Instruct-Q5_K_M.gguf
while pgrep -f "^python -u src/" > /dev/null; do sleep 5; done
echo "start $(date +%T)"
python -u src/lm_depth2_swap.py --model $G14 --acts runs/acts/coder14b_q5_depth2.npz --cache runs/acts/coder14b_q5_swap --threads 4 \
    --tokens_acts runs/acts/coder14b_q5_tokens \
    --conds "full@answord+anscolon:36,Ofix@answord+anscolon:36,Orest@answord+anscolon:36,Oproj@answord+anscolon:30-36,Dproj@nl:28,full@nl:28,Dproj@arg2+nl+use:28" \
    --out results/lm_depth2_swap_coder14b_q5.json >> runs/lm_depth2_swap_coder14b_q5.log 2>&1
echo "swap batch 4 exit $? $(date +%T)"
# the cache of the gate lines' states (1.9 GB) is rebuilt in five minutes when a later swap needs it
rm -f runs/acts/coder14b_q5_swap/lines.f32 runs/acts/coder14b_q5_swap/info.json
if [ ! -s results/lm_depth3_coder14b_q5.json ]; then
  python -u src/lm_depth3_chain.py --do states --model $G14 --threads 4 --first_layer 24 --acts runs/acts/coder14b_q5_depth3 \
      --out results/lm_depth3_coder14b_q5.json > runs/lm_depth3_coder14b_q5.log 2>&1
  echo "three-level states exit $? $(date +%T)"
fi
echo "done $(date +%T)"; echo done > runs/big_queue11.done
