#!/bin/bash
# After big_queue4.sh, the 14B model alone: the edit test at the middle gate's line and use site (the default two forms),
# then the states of the two forms with an XOR as the last gate, then the route test.
cd /workspace/AI-works/single-pass-circuits
source /workspace/venv/bin/activate
export OPENBLAS_NUM_THREADS=1 MKL_NUM_THREADS=1 OMP_NUM_THREADS=4
G14=/workspace/gguf/Qwen2.5-Coder-14B-Instruct-Q5_K_M.gguf
run() { out=$1; log=$2; shift 2; if [ ! -s "$out" ]; then python -u "$@" --threads 4 --out "$out" > "$log" 2>&1; echo "$out exit $? $(date +%T)"; fi; }
until [ -f runs/big_queue4.done ]; do sleep 5; done
while pgrep -f "^python -u src/" > /dev/null; do sleep 5; done
echo "start $(date +%T)"
run results/lm_depth2_edit_coder14b_q5.json runs/lm_depth2_edit_coder14b_q5.log src/lm_depth2_edit.py --model $G14 --ref_acts runs/acts/coder14b_q5_depth2.npz --conds "zero@nl,D1@nl,rand@nl,cmflip@nl,D1@use,cmflip@use,rand@use,cm@nl,D2@nl,Dac@nl"
run results/lm_depth2_coder14b_q5_xorlast.json runs/lm_depth2_coder14b_q5_xorlast.log src/lm_depth2.py --model $G14 --forms "AND>XOR,OR>XOR" --save_acts runs/acts/coder14b_q5_depth2_xorlast.npz
run results/lm_paths_coder14b_q5_mixed.json runs/lm_paths_coder14b_q5_mixed.log src/lm_paths.py --model $G14 --n 160 --pairs 60 --gates AND,OR,XOR --naming seq --do paths
echo done > runs/big_queue5.done
