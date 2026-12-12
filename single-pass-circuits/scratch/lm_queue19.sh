#!/bin/bash
# After referee B's report.  lm.py now caches the block outputs with hooks, so the last layer is in the units
# the edits are written in; every run with a held edit is made again, with a zero-step control, flip rates by
# truth-table cell and directions taken from single input lines.  Then the remaining runs of lm_queue18.sh.
cd /workspace/AI-works/single-pass-circuits
source /workspace/venv/bin/activate
export OMP_NUM_THREADS=2 HF_HOME=/workspace/hf-cache HF_HUB_OFFLINE=1
M=Qwen/Qwen2.5-Coder-3B-Instruct
P=microsoft/Phi-4-mini-instruct
run() { out=$1; log=$2; shift 2; if [ ! -s "$out" ]; then python -u "$@" --out $out > $log 2>&1; fi; }
# one gate, all 576 circuits: cells, per-line geometry, edits (every XOR prompt answered correctly, 64 each of AND, OR)
run results/lm_operands_coder3b_allcells.json runs/lm_operands_allcells.log src/lm_operands.py --model $M --gates AND,OR,XOR --n 576 \
  --test_per_gate XOR:192,AND:64,OR:64 --vars x,y,out,xline,xother,u,rand,zero --held_from 0,24,28 --held_from_short 0,24 \
  --held_scales 1 --add_layers 24 --scales 1 --save_acts runs/acts/coder3b_allcells.npz --threads 2
# asymmetric gates: all GT and LT circuits, edits on the GT prompts
run results/lm_operands_coder3b_asym.json runs/lm_operands_asym.log src/lm_operands.py --model $M --gates GT,LT --n 384 \
  --test_per_gate GT:192,LT:0 --prompt asym --shots 6 --vars x,y,out,u,rand,zero --held_from 0,24 --held_from_short 24 \
  --held_scales 1 --add_layers 24 --scales 1 --save_acts runs/acts/coder3b_asym_gtlt.npz --threads 2
# two levels, AND and OR: edits at the answer tokens again
run results/lm_ans_coder3b_andor.json runs/lm_ans_andor.log src/lm_ans.py --model $M --n 160 --n_test 80 --gates AND,OR --naming seq \
  --steer_layers 22,24,26,28 --dirs mid,c,out,rand --held_from 0,20,24 --held_dirs mid,c,a,out,rand,zero --do readoff,steer,held,attn --threads 2
# second model: all one-gate circuits (cells and per-line geometry), wrapper checks
run results/lm_operands_phi4mini_allcells.json runs/lm_operands_phi4_allcells.log src/lm_operands.py --model $P --gates AND,OR,XOR --n 576 --base_only 1 \
  --save_acts runs/acts/phi4_allcells.npz --threads 2
python -u src/checks.py lm --model $P --threads 2 > runs/checks_lm_final_phi4.log 2>&1
# dependence on the solved examples
for S in 8 9; do
run results/lm_behavior_coder3b_andor_shots$S.json runs/lm_behavior_andor_shots$S.log src/lm_behavior.py --model $M --n 80 --depths 1,2 --naming seq --gates AND,OR --shot_seed $S --threads 2
done
run results/lm_operands_coder3b_allcells_shots8.json runs/lm_operands_allcells_shots8.log src/lm_operands.py --model $M --gates AND,OR,XOR --n 576 --base_only 1 --shot_seed 8 --threads 2
run results/lm_operands_phi4mini_asym_cells.json runs/lm_operands_phi4_asym_cells.log src/lm_operands.py --model $P --gates AND,OR,XOR,GT,LT --n 960 --prompt asym --shots 6 --base_only 1 --threads 2
echo finished > runs/lm_queue19.finished
