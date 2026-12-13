#!/bin/bash
# Replaces the rest of big_queue9.sh (stopped after its first five swap conditions).  One model at a time:
#   14B: swaps of the value coordinate at every token where the token map shows the value (second operand of the
#        middle line, its newline, the whole last line), against the whole state and against the rest of the state
#   14B: the two routes crossed (lm_depth2_cross.py)
#   Phi-4 and 7B: the two-level states and the value-or-count analysis
#   14B: the same states with other solved examples
#   3B: the swaps and the crossed routes, for comparison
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
python -u src/lm_depth2_swap.py --model $G14 --acts runs/acts/coder14b_q5_depth2.npz --cache runs/acts/coder14b_q5_swap --threads 4 \
    --tokens_acts runs/acts/coder14b_q5_tokens \
    --conds "full@arg2+nl+outline:28,Dfix@arg2+nl+outline:28,rest@arg2+nl+outline:28,Gfix@arg2+nl+outline:28,full@outline:0" \
    --out results/lm_depth2_swap_coder14b_q5.json >> runs/lm_depth2_swap_coder14b_q5.log 2>&1
echo "swap batch 3 exit $? $(date +%T)"
run results/lm_depth2_cross_coder14b_q5.json runs/lm_depth2_cross_coder14b_q5.log src/lm_depth2_cross.py --model $G14 --acts runs/acts/coder14b_q5_depth2.npz
run results/lm_depth2_phi4_q5.json runs/lm_depth2_phi4_q5.log src/lm_depth2.py --model $GP --save_acts runs/acts/phi4_q5_depth2.npz
cls phi4_q5_depth2 phi4_q5
run results/lm_depth2_coder7b_q8.json runs/lm_depth2_coder7b_q8.log src/lm_depth2.py --model $G7 --save_acts runs/acts/coder7b_q8_depth2.npz
cls coder7b_q8_depth2 coder7b_q8
run results/lm_depth2_coder14b_q5_shots8.json runs/lm_depth2_coder14b_q5_shots8.log src/lm_depth2.py --model $G14 --shot_seed 8 --save_acts runs/acts/coder14b_q5_depth2_shots8.npz
cls coder14b_q5_depth2_shots8 coder14b_q5_shots8
run results/lm_depth2_swap_coder3b_q8.json runs/lm_depth2_swap_coder3b_q8.log src/lm_depth2_swap.py --model $G3 --acts runs/acts/coder3b_q8_depth2.npz \
    --cache runs/acts/coder3b_q8_swap --conds "full@midline+outline:0,full@arg2+nl+use:20,Dfix@arg2+nl+use:20,full@midline:0,full@outline:0"
run results/lm_depth2_cross_coder3b_q8.json runs/lm_depth2_cross_coder3b_q8.log src/lm_depth2_cross.py --model $G3 --acts runs/acts/coder3b_q8_depth2.npz
echo "done $(date +%T)"; echo done > runs/big_queue10.done
