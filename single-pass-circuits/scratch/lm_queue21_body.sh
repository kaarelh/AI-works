#!/bin/bash
# After lm_queue19.sh (started by lm_queue21.sh).  Files made before the last-layer fix or before the count check
# changed are made again with the current code; the second model gets the per-line edits as well.
cd /workspace/AI-works/single-pass-circuits
source /workspace/venv/bin/activate
export OMP_NUM_THREADS=3 HF_HOME=/workspace/hf-cache HF_HUB_OFFLINE=1
M=Qwen/Qwen2.5-Coder-3B-Instruct
P=microsoft/Phi-4-mini-instruct
OLD=/tmp/claude-0/s/147155282820/scratchpad/before_last_layer_fix
mkdir -p $OLD
run() { out=$1; log=$2; shift 2; if [ ! -s "$out" ]; then python -u "$@" --out $out > $log 2>&1; fi; }
# second model: the one-gate run again, now with the held edits along the per-line directions
if [ -s results/lm_operands_phi4mini_allcells.json ] && ! grep -q '"held": {"' results/lm_operands_phi4mini_allcells.json; then
  mv results/lm_operands_phi4mini_allcells.json $OLD/lm_operands_phi4mini_allcells_base_only.json
fi
run results/lm_operands_phi4mini_allcells.json runs/lm_operands_phi4_allcells.log src/lm_operands.py --model $P --gates AND,OR,XOR --n 576 \
  --test_per_gate XOR:192,AND:64,OR:64 --vars x,out,xline,xother,u,rand,zero --held_from 0 --held_from_short 0 \
  --held_scales 1 --add_layers "" --save_acts runs/acts/phi4_allcells.npz --threads 3
# two levels, unedited geometry, both models (the stored files had the last layer after the final norm)
for f in lm_ans_coder3b_andor_geom lm_ans_phi4mini_andor_geom; do
  if [ -s results/$f.json ] && ! grep -q last_layer_before_final_norm results/$f.json; then mv results/$f.json $OLD/; fi
done
run results/lm_ans_phi4mini_andor_geom.json runs/lm_ans_phi4_geom.log src/lm_ans.py --model $P --n 160 --n_test 80 --gates AND,OR --naming seq --do geom --threads 3
run results/lm_ans_coder3b_andor_geom.json runs/lm_ans_geom.log src/lm_ans.py --model $M --n 160 --n_test 80 --gates AND,OR --naming seq --do geom --threads 3
# asymmetric prompt, all five gates, unedited: again with the current count check and the per-line geometry
if [ -s results/lm_operands_coder3b_asym_cells.json ] && ! grep -q '"lines"' results/lm_operands_coder3b_asym_cells.json; then
  mv results/lm_operands_coder3b_asym_cells.json $OLD/
fi
run results/lm_operands_coder3b_asym_cells.json runs/lm_operands_asym_cells.log src/lm_operands.py --model $M --gates AND,OR,XOR,GT,LT --n 960 --prompt asym --shots 6 --base_only 1 --threads 3
# probes again: one probe per kind of variable as well as the pooled ones, with the base rates
if [ -s results/lm_probe_coder3b_tree.json ] && ! grep -q '"sub"' results/lm_probe_coder3b_tree.json; then
  mv results/lm_probe_coder3b_tree.json $OLD/
fi
run results/lm_probe_coder3b_tree.json runs/lm_probe_tree.log src/lm_probe.py --model $M --n 600 --n_in 4 --n_gates 3 --depth 2 --gates AND,OR,XOR --naming seq --layer_step 2 --threads 3
echo finished > runs/lm_queue21.finished
