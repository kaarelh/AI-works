#!/bin/bash
# After the Phi-4 token states and direction edit (big_queue18.sh):
#   1. Phi-4: the output's coordinate at `answer` and its `:` taken from the paired prompt, in the seven layers that
#      end at the first layer at which the last gate's value accounts for more than 0.9 of the read-off's variance in
#      both forms at the `:` (the rule that gives layers 30 to 36 in the 14B model), and the whole state of the two
#      tokens from that layer on as the ceiling.
#   2. 14B: do(input) at the use sites in the 24 cells where the last gate hides the middle gate.  There the gate's
#      value is not "at least two of the three inputs are 1", which it is in the open cells (referee J, finding 4b).
#   3. 14B: do(input) with a fixed step in the 24 open cells: what is written does not depend on the other operand
#      or the gate word, which the flipped prompt's coordinate at the second operand's token does (finding 4a).
cd /workspace/AI-works/single-pass-circuits
source /workspace/venv/bin/activate
export OPENBLAS_NUM_THREADS=1 MKL_NUM_THREADS=1 OMP_NUM_THREADS=4
while [ ! -f runs/big_queue18.done ]; do sleep 20; done
while pgrep -f "^python -u src/" > /dev/null; do sleep 20; done
GP=/workspace/gguf/phi-4-Q5_K_M.gguf
G14=/workspace/gguf/Qwen2.5-Coder-14B-Instruct-Q5_K_M.gguf
S=results/lm_depth2_swap_phi4_q5.json
if [ ! -s $S ]; then
  B=$(python - <<'PY'
import json
r = json.load(open("results/lm_depth2_tokens_phi4_q5.json"))
t = r["last"]["ans_colon"]
ok = [l for k, l in enumerate(r["layers"]) if all(t[f]["own"][k] > 0.9 for f in ("AND>OR", "OR>AND"))]
print(ok[0])
PY
)
  A=$((B - 6))
  echo "Phi-4: output coordinate written at layers $A to $B $(date -u +%H:%M:%S)"
  python -u src/lm_depth2_swap.py --model $GP --acts runs/acts/phi4_q5_depth2.npz --cache runs/acts/phi4_q5_swap \
    --tokens_acts runs/acts/phi4_q5_tokens --threads 4 \
    --conds "full@answord+anscolon:$B,Oproj@answord+anscolon:$A-$B" --out $S > runs/lm_depth2_swap_phi4_q5.log 2>&1
  echo "$S exit $? $(date -u +%H:%M:%S)"
  python src/lm_depth2_swap.py --layout_only 1 --acts runs/acts/phi4_q5_depth2.npz --out $S >> runs/lm_depth2_swap_phi4_q5.log 2>&1
  echo "$S layout exit $? $(date -u +%H:%M:%S)"
fi
touch runs/big_queue19_phi.done
H=results/lm_depth2_cross_coder14b_q5_coord_hidden.json
if [ ! -s $H ]; then
  python -u src/lm_depth2_cross.py --model $G14 --acts runs/acts/coder14b_q5_depth2.npz --threads 4 --hidden 2 \
    --conds "Iproj@midarg1:16,Istep@midarg1:16,Istep@arg2:16" --out $H > runs/lm_depth2_cross_coder14b_q5_coord_hidden.log 2>&1
  echo "$H exit $? $(date -u +%H:%M:%S)"
fi
O=results/lm_depth2_cross_coder14b_q5_step.json
if [ ! -s $O ]; then
  python -u src/lm_depth2_cross.py --model $G14 --acts runs/acts/coder14b_q5_depth2.npz --threads 4 \
    --conds "Istep@midarg1:16,Istep@arg2:16" --out $O > runs/lm_depth2_cross_coder14b_q5_step.log 2>&1
  echo "$O exit $? $(date -u +%H:%M:%S)"
fi
echo "done $(date -u +%H:%M:%S)"; touch runs/big_queue19.done
