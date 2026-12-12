#!/bin/bash
# after lm_queue14.sh: every depth-1 circuit of the form out = G(x, y) with four inputs (192 per gate), unedited,
# with the count check and the cell geometry; then the same with the asymmetric gates GT and LT in the prompt,
# edits along the operand directions for GT and LT, and the unedited asymmetric run on the second model
cd /workspace/AI-works/single-pass-circuits
source /workspace/venv/bin/activate
export OMP_NUM_THREADS=2 HF_HOME=/workspace/hf-cache HF_HUB_OFFLINE=1
M=Qwen/Qwen2.5-Coder-3B-Instruct
P=microsoft/Phi-4-mini-instruct
run() { out=$1; log=$2; shift 2; if [ ! -s "$out" ]; then python -u "$@" --out $out > $log 2>&1; fi; }
while [ ! -f runs/lm_queue14.finished ]; do sleep 10; done
run results/lm_operands_coder3b_allcells.json runs/lm_operands_allcells.log src/lm_operands.py --model $M --gates AND,OR,XOR --n 576 --base_only 1 --threads 2
run results/lm_operands_coder3b_asym_cells.json runs/lm_operands_asym_cells.log src/lm_operands.py --model $M --gates AND,OR,XOR,GT,LT --n 960 --prompt asym --shots 6 --base_only 1 --threads 2
run results/lm_operands_coder3b_asym.json runs/lm_operands_asym.log src/lm_operands.py --model $M --gates GT,LT --n 384 --n_test 192 --prompt asym --shots 6 --vars x,y,u,out,rand --held_from 0,16,24,28 --held_scales 1 --add_layers "" --threads 2
run results/lm_operands_phi4mini_asym_cells.json runs/lm_operands_phi4_asym_cells.log src/lm_operands.py --model $P --gates AND,OR,XOR,GT,LT --n 960 --prompt asym --shots 6 --base_only 1 --threads 2
echo finished > runs/lm_queue15.finished
