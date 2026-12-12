#!/bin/bash
# Replaces lm_queue15.sh to lm_queue17.sh (stopped): the unedited depth-1 runs again with the corrected cell
# geometry (finite-population factor; these runs hold every prompt of their form), then the remaining jobs.
cd /workspace/AI-works/single-pass-circuits
source /workspace/venv/bin/activate
export OMP_NUM_THREADS=2 HF_HOME=/workspace/hf-cache HF_HUB_OFFLINE=1
M=Qwen/Qwen2.5-Coder-3B-Instruct
P=microsoft/Phi-4-mini-instruct
run() { out=$1; log=$2; shift 2; if [ ! -s "$out" ]; then python -u "$@" --out $out > $log 2>&1; fi; }
run results/lm_operands_coder3b_asym_cells.json runs/lm_operands_asym_cells.log src/lm_operands.py --model $M --gates AND,OR,XOR,GT,LT --n 960 --prompt asym --shots 6 --base_only 1 --threads 2
run results/lm_operands_coder3b_allcells.json runs/lm_operands_allcells.log src/lm_operands.py --model $M --gates AND,OR,XOR --n 576 --base_only 1 --threads 2
run results/lm_operands_coder3b_asym.json runs/lm_operands_asym.log src/lm_operands.py --model $M --gates GT,LT --n 384 --n_test 192 --prompt asym --shots 6 --vars x,y,u,out,rand --held_from 0,16,24,28 --held_scales 1 --add_layers "" --threads 2
run results/lm_operands_phi4mini_allcells.json runs/lm_operands_phi4_allcells.log src/lm_operands.py --model $P --gates AND,OR,XOR --n 576 --base_only 1 --threads 2
run results/lm_operands_phi4mini_asym_cells.json runs/lm_operands_phi4_asym_cells.log src/lm_operands.py --model $P --gates AND,OR,XOR,GT,LT --n 960 --prompt asym --shots 6 --base_only 1 --threads 2
for S in 8 9; do
run results/lm_behavior_coder3b_andor_shots$S.json runs/lm_behavior_andor_shots$S.log src/lm_behavior.py --model $M --n 80 --depths 1,2 --naming seq --gates AND,OR --shot_seed $S --threads 2
done
run results/lm_operands_coder3b_allcells_shots8.json runs/lm_operands_allcells_shots8.log src/lm_operands.py --model $M --gates AND,OR,XOR --n 576 --base_only 1 --shot_seed 8 --threads 2
python -u src/checks.py lm --model $M --threads 2 > runs/checks_lm_final_coder3b.log 2>&1
python -u src/checks.py lm --model $P --threads 2 > runs/checks_lm_final_phi4.log 2>&1
echo finished > runs/lm_queue18.finished
