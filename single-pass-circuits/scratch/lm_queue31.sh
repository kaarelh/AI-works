#!/bin/bash
# lm_queue31.sh: lm_queue30.sh with R3 moved before the second model's runs (its result decides a headline claim).
# lm_queue30.sh: lm_queue29.sh with three runs that referee C's report asked for, placed by how much the report depends on them.
# (R1) one-direction edits added once at layers 24, 26, 28, like for like with the swaps in parts (two threads, like those);
# (R2) the swaps in parts at the last layer, which is what holding a term to the end amounts to (two threads);
# (R3) the middle gate's line moved along the gate-word part of the pair term, two-level circuits (three threads, like the
#      two-level decomposition); runs only if runs/d_edit.ready exists (the script is tested on a small model first).
# Below, the header of lm_queue29.sh.
# lm_queue29.sh: lm_queue28.sh with the second model's swap run extended by swaps in parts (own term, pair term, both; after
# layers 20 and 24), and without the last step (the five-gate run with the asymmetric prompt, which no table of the report
# needs again).  Below, the header of lm_queue28.sh.
# lm_queue28.sh: lm_queue27.sh with the two partial-swap runs made with two threads, like the runs they are compared with
# (in 16-bit floats the thread count moves a few logit differences across zero, and with them the choice of test prompts), and with
# the full swaps of the same layers in the same run.  lm_queue27.sh was lm_queue26.sh with the second model's two-level decomposition added: lm_queue24.sh with the two-level decomposition (2a) and the partial swaps (2c) added.  lm_queue24.sh replaced lm_queue23.sh (same list; added: the asymmetric gates with a balanced draw of the solved examples, and the
# decompositions of the saved activations).  That one replaced lm_queue22.sh (same list, with the asymmetric-gate run added again): what was left of lm_queue19.sh,
# lm_queue21_body.sh and lm_queue20.sh, in the order of how much the
# report depends on each run.  Waits for the process id in $1 (the run in progress) to end first,
# because only one 3B model fits in memory at a time.
cd /workspace/AI-works/single-pass-circuits
source /workspace/venv/bin/activate
export HF_HOME=/workspace/hf-cache HF_HUB_OFFLINE=1
M=Qwen/Qwen2.5-Coder-3B-Instruct
P=microsoft/Phi-4-mini-instruct
OLD=/tmp/claude-0/s/147155282820/scratchpad/before_last_layer_fix
OLDB=/tmp/claude-0/s/147155282820/scratchpad/behavior_old_tie_rule
mkdir -p $OLD $OLDB
while kill -0 "$1" 2>/dev/null; do sleep 20; done
rm -f results/lm_operands_phi4mini_asym_cells.json   # placeholder that made lm_queue19.sh skip that run
# two threads while the small model's control run is still training, three after
T() { if pgrep -f train_tiny.py > /dev/null; then echo 2; else echo 3; fi; }
run() { out=$1; log=$2; shift 2; if [ ! -s "$out" ]; then t=$(T); OMP_NUM_THREADS=$t python -u "$@" --threads $t --out "$out" > $log 2>&1; fi; echo "$(date -u +%H:%M) done $out" >> runs/lm_queue23.progress; }
run2() { out=$1; log=$2; shift 2; if [ ! -s "$out" ]; then OMP_NUM_THREADS=2 python -u "$@" --threads 2 --out "$out" > $log 2>&1; fi; echo "$(date -u +%H:%M) done $out" >> runs/lm_queue23.progress; }
again() { out=$1; if [ -s "$out" ] && ! grep -q n_ties "$out"; then mv "$out" $OLDB/; fi; run "$@"; }

# 1. one gate: the answer tokens' states swapped with those of the really flipped prompt, layer by layer, and
#    one-coordinate edits in a window of layers
run results/lm_window_coder3b_allcells.json runs/lm_window_allcells.log src/lm_window.py --model $M --swap_layers 12,16,20,22,24,26,28,35 \
  --self_layers 20 --coord_edits line:8-20,spec:0-99,xo:0-99,probe:0-99,probe:8-20 --read_layers 22,24,26,28,32
# 1b. asymmetric gates: all GT and LT circuits, edits on the GT prompts (the first attempt, in lm_queue19.sh, stopped
#     at a print statement for the gate type without test prompts)
run results/lm_operands_coder3b_asym.json runs/lm_operands_asym.log src/lm_operands.py --model $M --gates GT,LT --n 384 \
  --test_per_gate GT:192,LT:0 --prompt asym --shots 6 --vars x,y,out,u,rand,zero --held_from 0,24 --held_from_short 24 \
  --held_scales 1 --add_layers 24 --scales 1 --save_acts runs/acts/coder3b_asym_gtlt.npz
# 2. two levels, AND and OR: edits at the answer tokens again
run results/lm_ans_coder3b_andor.json runs/lm_ans_andor.log src/lm_ans.py --model $M --n 160 --n_test 80 --gates AND,OR --naming seq \
  --steer_layers 22,24,26,28 --dirs mid,c,out,rand --held_from 0,20,24 --held_dirs mid,c,a,out,rand,zero --do readoff,steer,held,attn
# 2a. two levels, AND and OR: all 192 prompts unedited, states at the gate lines and at the last token saved, and the
#     exact decomposition over the three inputs; again with another draw of the solved examples
run results/lm_depth2_coder3b.json runs/lm_depth2.log src/lm_depth2.py --model $M --save_acts runs/acts/coder3b_depth2.npz
run results/lm_depth2_coder3b_shots8.json runs/lm_depth2_shots8.log src/lm_depth2.py --model $M --shot_seed 8 --save_acts runs/acts/coder3b_depth2_shots8.npz
# 2b. asymmetric gates with another draw of the six solved examples (seed 11: GT and LT each end one example with the
#     answer 0 and one with the answer 1; in the default draw three examples end in LT with the answer 0 and none in GT)
run results/lm_operands_coder3b_asym_shots11.json runs/lm_operands_asym_shots11.log src/lm_operands.py --model $M --gates GT,LT --n 384 \
  --test_per_gate GT:192,LT:192 --prompt asym --shots 6 --shot_seed 11 --vars x,y,u,rand,zero --held_from 0 --held_from_short 0 \
  --held_scales 1 --add_layers "" --save_acts runs/acts/coder3b_asym_gtlt_shots11.npz
anova() { if [ -s "$1" ]; then OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 MKL_NUM_THREADS=1 python -u src/lm_anova.py --acts "$1" --out "$2" > "$3" 2>&1; echo "$(date -u +%H:%M) done $2" >> runs/lm_queue23.progress; fi; }
anova runs/acts/coder3b_asym_gtlt_shots11.npz results/lm_anova_coder3b_asym_shots11.json runs/lm_anova_asym_shots11.log
# 2c. one gate: partial swaps.  Which terms of the exact decomposition carry what the swap test finds at the answer
#     tokens: the operand's own term, the term of the operand pair, or the terms that involve an unused input
run2 results/lm_terms_coder3b_allcells.json runs/lm_terms_allcells.log src/lm_window.py --model $M --swap_layers 24,26,28 --self_layers "" --coord_edits "" \
  --term_swaps "x@24,xy@24,x+xy@24,rest@24,x@26,xy@26,x+xy@26,rest@26,x@28,xy@28,x+xy@28,rest@28" --read_layers 26,28,32
run2 results/lm_terms_coder3b_asym.json runs/lm_terms_asym.log src/lm_window.py --model $M --gates GT,LT --n 384 --prompt asym --shots 6 \
  --test_per_gate GT:192,LT:0 --swap_layers 24,28 --self_layers "" --coord_edits "" --term_swaps "x@24,xy@24,x+xy@24,x@28,xy@28,x+xy@28" --read_layers 26,28,32
# 3. second model: all one-gate circuits, with the held edits along the per-line directions; swap test; wrapper checks
run results/lm_operands_phi4mini_allcells.json runs/lm_operands_phi4_allcells.log src/lm_operands.py --model $P --gates AND,OR,XOR --n 576 \
  --test_per_gate XOR:192,AND:64,OR:64 --vars x,out,xline,xother,u,rand,zero --held_from 0 --held_from_short 0 \
  --held_scales 1 --add_layers "" --save_acts runs/acts/phi4_allcells.npz
# R1, R2 (referee C, finding 2)
run2 results/lm_addonce_coder3b_allcells.json runs/lm_addonce_allcells.log src/lm_operands.py --model $M --gates AND,OR,XOR --n 576 \
  --test_per_gate XOR:192,AND:64,OR:64 --vars x,xline,xother --held_from "" --held_from_short "" --add_layers 24,26,28 --scales 1
run2 results/lm_terms35_coder3b_allcells.json runs/lm_terms35_allcells.log src/lm_window.py --model $M --swap_layers 35 --self_layers "" --coord_edits "" \
  --term_swaps "x@35,xy@35,x+xy@35,rest@35" --read_layers 28,32
# R3 (referee C, finding 1)
if [ -e runs/d_edit.ready ]; then
run results/lm_depth2_edit_coder3b.json runs/lm_depth2_edit.log src/lm_depth2_edit.py --model $M --ref_acts runs/acts/coder3b_depth2.npz
run results/lm_depth2_edit_coder3b_shots8.json runs/lm_depth2_edit_shots8.log src/lm_depth2_edit.py --model $M --shot_seed 8 --ref_acts runs/acts/coder3b_depth2_shots8.npz
fi
run results/lm_window_phi4mini_allcells.json runs/lm_window_phi4_allcells.log src/lm_window.py --model $P --swap_layers 12,16,20,24,28,31 \
  --self_layers 16 --coord_edits "" --term_swaps "x@20,xy@20,x+xy@20,x@24,xy@24,x+xy@24" --read_layers 20,24,28
if [ ! -s runs/checks_lm_final_phi4.log ] || ! grep -q "ALL PASS\|FAIL" runs/checks_lm_final_phi4.log; then
  t=$(T); OMP_NUM_THREADS=$t python -u src/checks.py lm --model $P --threads $t > runs/checks_lm_final_phi4.log 2>&1
fi
echo "$(date -u +%H:%M) done checks phi4" >> runs/lm_queue23.progress
anova runs/acts/phi4_allcells.npz results/lm_anova_phi4mini_allcells.json runs/lm_anova_phi4_allcells.log
run results/lm_depth2_phi4mini.json runs/lm_depth2_phi4.log src/lm_depth2.py --model $P --save_acts runs/acts/phi4_depth2.npz
# 4. dependence on the solved examples: the one-gate circuits with another draw of the examples
run results/lm_operands_coder3b_allcells_shots8.json runs/lm_operands_allcells_shots8.log src/lm_operands.py --model $M --gates AND,OR,XOR --n 576 --base_only 1 --shot_seed 8 \
  --save_acts runs/acts/coder3b_allcells_shots8.npz
anova runs/acts/coder3b_allcells_shots8.npz results/lm_anova_coder3b_allcells_shots8.json runs/lm_anova_allcells_shots8.log
# 5. probes again: one probe per kind of variable as well as the pooled ones, with the base rates
if [ -s results/lm_probe_coder3b_tree.json ] && ! grep -q '"sub"' results/lm_probe_coder3b_tree.json; then
  mv results/lm_probe_coder3b_tree.json $OLD/
fi
run results/lm_probe_coder3b_tree.json runs/lm_probe_tree.log src/lm_probe.py --model $M --n 600 --n_in 4 --n_gates 3 --depth 2 --gates AND,OR,XOR --naming seq --layer_step 2
echo finished > runs/lm_queue23.essential
# 6. behaviour: other example draws, and the files that stored no raw logit differences, run again so that a tie
#    counts one half everywhere; the shuffled-names test with the default example circuits (only the names shuffled)
for S in 8 9; do
run results/lm_behavior_coder3b_andor_shots$S.json runs/lm_behavior_andor_shots$S.log src/lm_behavior.py --model $M --n 80 --depths 1,2 --naming seq --gates AND,OR --shot_seed $S
done
again results/lm_behavior_coder3b_andor_randnames.json runs/lm_behavior_andor_rand.log src/lm_behavior.py --model $M --n 200 --depths 1,2 --naming random --gates AND,OR
run results/lm_behavior_coder3b_andor_randnames_same.json runs/lm_behavior_andor_rand_same.log src/lm_behavior.py --model $M --n 200 --depths 1,2 --naming random --shots_naming random_same --gates AND,OR
again "results/lm_behavior_coder3b_spec_AND,OR.json" runs/lm_behavior_andor.log src/lm_behavior.py --model $M --n 80 --depths 1,2,3,4 --naming seq --gates AND,OR
again results/lm_behavior_coder3b_spec_XOR.json runs/lm_behavior_xor.log src/lm_behavior.py --model $M --n 80 --depths 1,2,3,4 --naming seq --gates XOR
again results/lm_behavior_coder3b_spec_8.json runs/lm_behavior_spec_8.log src/lm_behavior.py --model $M --n 60 --shots 8 --depths 1,2,3 --naming seq --gates AND,OR,XOR
again results/lm_behavior_coder3b_py_4.json runs/lm_behavior_py_4.log src/lm_behavior.py --model $M --n 60 --fmt py --depths 1,2,3 --naming seq --gates AND,OR,XOR
again results/lm_behavior_coder3b_py_8.json runs/lm_behavior_py_8.log src/lm_behavior.py --model $M --n 60 --fmt py --shots 8 --depths 1,2,3 --naming seq --gates AND,OR,XOR
again results/lm_behavior_coder3b_spec.json runs/lm_behavior_spec.log src/lm_behavior.py --model $M --n 60 --depths 1,2,3,4 --naming seq --gates AND,OR,XOR
echo finished > runs/lm_queue23.finished
