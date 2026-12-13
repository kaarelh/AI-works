#!/bin/bash
# After big_queue11.sh (start it when runs/big_queue11.done exists):
#   3B: the crossed routes, for comparison with the 14B model
#   Phi-4 and 7B: the two-level states and the value-or-count analysis
#   14B: swaps at the newline of the gate's line and at the middle line from later layers (batch 5)
#   14B: the two-level states with other solved examples
#   14B: the value coordinate moved by 4 and 8 times the gap between the gate's two values (every third prompt)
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
run results/lm_depth2_cross_coder3b_q8.json runs/lm_depth2_cross_coder3b_q8.log src/lm_depth2_cross.py --model $G3 --acts runs/acts/coder3b_q8_depth2.npz
run results/lm_depth2_phi4_q5.json runs/lm_depth2_phi4_q5.log src/lm_depth2.py --model $GP --save_acts runs/acts/phi4_q5_depth2.npz
cls phi4_q5_depth2 phi4_q5
run results/lm_depth2_coder7b_q8.json runs/lm_depth2_coder7b_q8.log src/lm_depth2.py --model $G7 --save_acts runs/acts/coder7b_q8_depth2.npz
cls coder7b_q8_depth2 coder7b_q8
# 14B, swap batch 5: is the newline of the gate's line the source of the copies, and by which layer has the middle line been read?
python -u src/lm_depth2_swap.py --model $G14 --acts runs/acts/coder14b_q5_depth2.npz --cache runs/acts/coder14b_q5_swap --threads 4 \
    --tokens_acts runs/acts/coder14b_q5_tokens --conds "full@nl:0,full@nl:26,full@arg2+nl:26,full@midline:28,full@midline:30" \
    --out results/lm_depth2_swap_coder14b_q5.json >> runs/lm_depth2_swap_coder14b_q5.log 2>&1
echo "swap batch 5 exit $? $(date +%T)"
rm -f runs/acts/coder14b_q5_swap/lines.f32 runs/acts/coder14b_q5_swap/info.json
run results/lm_depth2_coder14b_q5_shots8.json runs/lm_depth2_coder14b_q5_shots8.log src/lm_depth2.py --model $G14 --shot_seed 8 --save_acts runs/acts/coder14b_q5_depth2_shots8.npz
cls coder14b_q5_depth2_shots8 coder14b_q5_shots8
run results/lm_depth2_dir_coder14b_q5_dose.json runs/lm_depth2_dir_coder14b_q5_dose.log src/lm_depth2_dir.py --model $G14 --acts runs/acts/coder14b_q5_depth2.npz --stride 3 \
    --conds "D*4@arg2+nl+use:26,D*8@arg2+nl+use:26,rand*8@arg2+nl+use:26"
echo "done $(date +%T)"; echo done > runs/big_queue12.done
