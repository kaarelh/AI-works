#!/bin/bash
# After big_queue12.sh.  The 14B model:
#   the two routes crossed again with the last gate held fixed across the two middle gates (AND>AND with c at 1, OR>OR with c at 0)
#   the value coordinate moved by 4 and 8 times the gap between the gate's two values (every third prompt)
#   swap batch 5: the middle gate's line split into the tokens before its second operand (which cannot hold the gate's value)
#   and the two tokens that can (second operand, newline), each at all layers and from layer 26 on; the newline alone
cd /workspace/AI-works/single-pass-circuits
source /workspace/venv/bin/activate
export OPENBLAS_NUM_THREADS=1 MKL_NUM_THREADS=1 OMP_NUM_THREADS=4
G3=/workspace/gguf/own-qwen2.5-coder-3b-instruct-q8_0.gguf
G7=/workspace/gguf/own-qwen2.5-coder-7b-instruct-q8_0.gguf
G14=/workspace/gguf/Qwen2.5-Coder-14B-Instruct-Q5_K_M.gguf
GP=/workspace/gguf/phi-4-Q5_K_M.gguf
run() { out=$1; log=$2; shift 2; if [ ! -s "$out" ]; then python -u "$@" --threads 4 --out "$out" > "$log" 2>&1; echo "$out exit $? $(date +%T)"; fi; }
cls() { if [ -s runs/acts/$1.npz ] && [ ! -s results/lm_depth2_classes_$2.json ]; then OMP_NUM_THREADS=1 python -u src/lm_depth2_classes.py --acts runs/acts/$1.npz --out results/lm_depth2_classes_$2.json > runs/lm_depth2_classes_$2.log 2>&1; fi; }
while pgrep -f "^python -u src/" > /dev/null; do sleep 5; done
echo "start $(date +%T)"
run results/lm_depth2_coder14b_q5_same.json runs/lm_depth2_coder14b_q5_same.log src/lm_depth2.py --model $G14 --forms "AND>AND,OR>OR" --save_acts runs/acts/coder14b_q5_depth2_same.npz
run results/lm_depth2_cross_coder14b_q5_same.json runs/lm_depth2_cross_coder14b_q5_same.log src/lm_depth2_cross.py --model $G14 --forms "AND>AND,OR>OR" --acts runs/acts/coder14b_q5_depth2_same.npz
run results/lm_depth2_dir_coder14b_q5_dose.json runs/lm_depth2_dir_coder14b_q5_dose.log src/lm_depth2_dir.py --model $G14 --acts runs/acts/coder14b_q5_depth2.npz --stride 3 \
    --conds "D*4@arg2+nl+use:26,D*8@arg2+nl+use:26,rand*8@arg2+nl+use:26"
python -u src/lm_depth2_swap.py --model $G14 --acts runs/acts/coder14b_q5_depth2.npz --cache runs/acts/coder14b_q5_swap --threads 4 \
    --tokens_acts runs/acts/coder14b_q5_tokens --conds "full@arg2+nl:0,full@midpre:0,full@midpre:26,full@arg2+nl:26,full@midline:26,full@nl:0" \
    --out results/lm_depth2_swap_coder14b_q5.json >> runs/lm_depth2_swap_coder14b_q5.log 2>&1
echo "swap batch 5 exit $? $(date +%T)"
rm -f runs/acts/coder14b_q5_swap/lines.f32 runs/acts/coder14b_q5_swap/info.json
echo "done $(date +%T)"; echo done > runs/big_queue13.done
