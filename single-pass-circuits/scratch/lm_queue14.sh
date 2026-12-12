#!/bin/bash
# after lm_queue13.sh: the unedited by-cell runs on the second model (gate shape at depth 1, sum at depth 2, shared direction)
cd /workspace/AI-works/single-pass-circuits
source /workspace/venv/bin/activate
export OMP_NUM_THREADS=2 HF_HOME=/workspace/hf-cache HF_HUB_OFFLINE=1
P=microsoft/Phi-4-mini-instruct
run() { out=$1; log=$2; shift 2; if [ ! -s "$out" ]; then python -u "$@" --out $out > $log 2>&1; fi; }
while [ ! -f runs/lm_queue13.finished ]; do sleep 10; done
run results/lm_operands_phi4mini_cells.json runs/lm_operands_phi4_cells.log src/lm_operands.py --model $P --n 240 --base_only 1 --threads 2
run results/lm_ans_phi4mini_andor_geom.json runs/lm_ans_phi4_geom.log src/lm_ans.py --model $P --n 160 --n_test 80 --gates AND,OR --naming seq --do geom --threads 2
echo finished > runs/lm_queue14.finished
