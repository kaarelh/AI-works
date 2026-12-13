#!/bin/bash
# Other models, one at a time and alone on the machine (run after the 14B queues named in $1, a .done file):
# the 3B model on the direction edit; the 7B model and Phi-4 on the two-level states and the forms.
cd /workspace/AI-works/single-pass-circuits
source /workspace/venv/bin/activate
export OPENBLAS_NUM_THREADS=1 MKL_NUM_THREADS=1 OMP_NUM_THREADS=4
G3=/workspace/gguf/own-qwen2.5-coder-3b-instruct-q8_0.gguf
G7=/workspace/gguf/own-qwen2.5-coder-7b-instruct-q8_0.gguf
GP=/workspace/gguf/phi-4-Q5_K_M.gguf
run() { out=$1; log=$2; shift 2; if [ ! -s "$out" ]; then python -u "$@" --threads 4 --out "$out" > "$log" 2>&1; echo "$out exit $? $(date +%T)"; fi; }
cls() { if [ -s runs/acts/$1.npz ] && [ ! -s results/lm_depth2_classes_$2.json ]; then OMP_NUM_THREADS=1 python -u src/lm_depth2_classes.py --acts runs/acts/$1.npz --out results/lm_depth2_classes_$2.json > runs/lm_depth2_classes_$2.log 2>&1; fi; }
until [ -f "$1" ]; do sleep 5; done
while pgrep -f "^python -u src/" > /dev/null; do sleep 5; done
echo "start $(date +%T)"
run results/lm_depth2_dir_coder3b_q8.json runs/lm_depth2_dir_coder3b_q8.log src/lm_depth2_dir.py --model $G3 --acts runs/acts/coder3b_q8_depth2.npz \
    --conds "D@arg2+nl+use:20,rand@arg2+nl+use:20,D@nl:20,D@use:20,D@arg2:20"
run results/lm_depth2_coder7b_q8.json runs/lm_depth2_coder7b_q8.log src/lm_depth2.py --model $G7 --save_acts runs/acts/coder7b_q8_depth2.npz
cls coder7b_q8_depth2 coder7b_q8
run results/lm_depth2_phi4_q5.json runs/lm_depth2_phi4_q5.log src/lm_depth2.py --model $GP --save_acts runs/acts/phi4_q5_depth2.npz
cls phi4_q5_depth2 phi4_q5
run results/lm_behavior_phi4_q5_mixed_n100.json runs/lm_behavior_phi4_q5_mixed_n100.log src/lm_behavior.py --model $GP --n 100 --depths 1,2,3,4 --naming seq --gates AND,OR,XOR
run results/lm_depth2_forms_coder7b_q8.json runs/lm_depth2_forms_coder7b_q8.log src/lm_depth2_forms.py --model $G7
echo done > runs/big_queue7.done
