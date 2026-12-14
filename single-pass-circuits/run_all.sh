#!/bin/bash
# Every run behind the README, in order, with the arguments used.  Results go to results/, logs to runs/.
# The whole list takes about 10 hours on 4 CPU cores (2 or 3 threads per process, as each line says: the 16-bit
# results depend on the thread count); a step whose output exists is skipped.
# The pretrained models are downloaded from the Hugging Face hub on first use (about 6 GB each).
cd "$(dirname "$0")"
mkdir -p runs runs/acts results verification
M=Qwen/Qwen2.5-Coder-3B-Instruct
P=microsoft/Phi-4-mini-instruct
run() { out=$1; log=$2; shift 2; if [ ! -s "$out" ]; then python -u "$@" --out $out > $log 2>&1; fi; }

# ---- checks of the code (print PASS/FAIL lines)
python src/checks.py circuits
python src/checks.py geometry
python src/checks.py lm --model $M --threads 2
python src/checks.py lm --model $P --threads 3

# ---- small model: train three seeds (about 70 minutes each on a free machine), then analyse
# (the stored results/tiny_L8.pt also carries the training log and arguments of the first run)
for S in 0 1 2; do
  TAG=tiny_L8; [ $S != 0 ] && TAG=tiny_L8_s$S
  if [ ! -s results/$TAG.pt ]; then
    SNAP=""; [ $S = 0 ] && SNAP="--snaps runs/snaps"   # weights at every evaluation step, for "During training"
    python -u src/train_tiny.py --layers 8 --d 128 --steps 10000 --pre 20000 --ramp 3000 --named 4 --named_until 5000 \
      --lookup_until 4000 --threads 2 --seed $S $SNAP --out runs/$TAG > runs/$TAG.log 2>&1
    python -c "import torch; ck = torch.load('runs/$TAG.pt', map_location='cpu'); torch.save({'cfg': ck['cfg'], 'model': ck['model']}, 'results/$TAG.pt')"
  fi
done
# the control: seed 0 again with the named queries of the curriculum restricted to input lines
if [ ! -s results/tiny_L8_inq.pt ]; then
  python -u src/train_tiny.py --layers 8 --d 128 --steps 10000 --pre 20000 --ramp 3000 --named 4 --named_until 5000 \
    --lookup_until 4000 --threads 2 --seed 0 --named_inputs_only 1 --out runs/tiny_L8_inq > runs/tiny_L8_inq.log 2>&1
  python -c "import torch; ck = torch.load('runs/tiny_L8_inq.pt', map_location='cpu'); torch.save({'cfg': ck['cfg'], 'model': ck['model']}, 'results/tiny_L8_inq.pt')"
fi
for TAG in tiny_L8 tiny_L8_s1 tiny_L8_s2 tiny_L8_inq; do
  CK=results/$TAG.pt
  python src/checks.py tiny --ckpt $CK --threads 2
  run results/${TAG}_behavior.json runs/${TAG}_behavior.log src/exp_tiny.py behavior --ckpt $CK --n 2000
  run results/${TAG}_named.json runs/${TAG}_named.log src/exp_tiny.py named --ckpt $CK --n 1000
  run results/${TAG}_routes.json runs/${TAG}_routes.log src/exp_tiny.py routes --ckpt $CK --n 400
  run results/${TAG}_routes_big.json runs/${TAG}_routes_big.log src/exp_tiny.py routes --ckpt $CK --n 2000 --l0s 3
  run results/${TAG}_role_routes.json runs/${TAG}_role_routes.log src/exp_tiny.py role_routes --ckpt $CK --n 400
  run results/${TAG}_query_vars.json runs/${TAG}_query_vars.log src/exp_tiny.py query_vars --ckpt $CK --n 300 --n_dir 600
  run results/${TAG}_edge_readoff.json runs/${TAG}_edge_readoff.log src/exp_tiny.py edge_readoff --ckpt $CK --n 400
  run results/${TAG}_node_edges.json runs/${TAG}_node_edges.log src/exp_tiny.py node_edges --ckpt $CK --n 400
  run results/${TAG}_trace.json runs/${TAG}_trace.log src/exp_tiny.py trace --ckpt $CK --n 200
  run results/${TAG}_sweep.json runs/${TAG}_sweep.log src/exp_tiny.py sweep --ckpt $CK --n 400
  run results/${TAG}_edge.json runs/${TAG}_edge.log src/exp_tiny.py edge --ckpt $CK --n 400
  run results/${TAG}_probe.json runs/${TAG}_probe.log src/probe_tiny.py --ckpt $CK --n 1500
  run results/${TAG}_attention.json runs/${TAG}_attention.log src/exp_tiny.py attention --ckpt $CK --n 300
done
run results/tiny_L8_das.json runs/tiny_L8_das.log src/exp_tiny.py das --ckpt results/tiny_L8.pt --n 400 --das_steps 200
# checkpoints of the first seed during training.  For the stored results these were copies of runs/tiny_L8.pt made
# by hand while it trained (steps 3500 to 10000); --snaps above writes the same files at every evaluation step.
for f in runs/snaps/tiny_L8_step*.pt; do
  st=$(basename $f .pt | sed 's/tiny_L8_step//')
  run results/tiny_L8_dev2_step$st.json runs/tiny_L8_dev2_$st.log src/exp_tiny.py dev2 --ckpt $f --n 200 --n_dir 400
done

# ---- pretrained models: screening (one file per model in results/screen/; results/lm_screen.json is those files
# merged by hand, and the per-model files were not kept)
mkdir -p results/screen
for N in Qwen/Qwen2.5-Coder-3B-Instruct microsoft/Phi-4-mini-instruct Qwen/Qwen2.5-3B-Instruct google/gemma-2-2b-it \
         meta-llama/Llama-3.2-3B-Instruct Qwen/Qwen3-4B-Instruct-2507; do
  python src/lm_screen.py $N 60 3 seq
done
python src/lm_screen.py Qwen/Qwen2.5-1.5B-Instruct 40 3 seq

# ---- pretrained model: behaviour
run results/lm_behavior_coder3b_mixed_n300.json runs/lm_behavior_mixed_n300.log src/lm_behavior.py --model $M --n 300 --depths 1,2,3 --naming seq --gates AND,OR,XOR --threads 2
run "results/lm_behavior_coder3b_spec_AND,OR.json" runs/lm_behavior_andor.log src/lm_behavior.py --model $M --n 80 --depths 1,2,3,4 --naming seq --gates AND,OR --threads 3
run results/lm_behavior_coder3b_spec_XOR.json runs/lm_behavior_xor.log src/lm_behavior.py --model $M --n 80 --depths 1,2,3,4 --naming seq --gates XOR --threads 3
# names shuffled in the test circuit: with other example circuits as well (randnames), and with the default
# example circuits and only their names shuffled (randnames_same)
run results/lm_behavior_coder3b_andor_randnames.json runs/lm_behavior_andor_rand.log src/lm_behavior.py --model $M --n 200 --depths 1,2 --naming random --gates AND,OR --threads 3
run results/lm_behavior_coder3b_andor_randnames_same.json runs/lm_behavior_andor_rand_same.log src/lm_behavior.py --model $M --n 200 --depths 1,2 --naming random --shots_naming random_same --gates AND,OR --threads 3
run results/lm_behavior_coder3b_spec.json runs/lm_behavior_spec.log src/lm_behavior.py --model $M --n 60 --depths 1,2,3,4 --naming seq --gates AND,OR,XOR --threads 3
run results/lm_behavior_coder3b_spec_8.json runs/lm_behavior_spec_8.log src/lm_behavior.py --model $M --n 60 --shots 8 --depths 1,2,3 --naming seq --gates AND,OR,XOR --threads 3
run results/lm_behavior_coder3b_py_4.json runs/lm_behavior_py_4.log src/lm_behavior.py --model $M --n 60 --fmt py --depths 1,2,3 --naming seq --gates AND,OR,XOR --threads 3
run results/lm_behavior_coder3b_py_8.json runs/lm_behavior_py_8.log src/lm_behavior.py --model $M --n 60 --fmt py --shots 8 --depths 1,2,3 --naming seq --gates AND,OR,XOR --threads 3
for S in 8 9; do  # other draws of the solved examples
  run results/lm_behavior_coder3b_mixed_shots$S.json runs/lm_behavior_mixed_shots$S.log src/lm_behavior.py --model $M --n 100 --depths 1,2 --naming seq --gates AND,OR,XOR --shot_seed $S --threads 2
  run results/lm_behavior_coder3b_andor_shots$S.json runs/lm_behavior_andor_shots$S.log src/lm_behavior.py --model $M --n 80 --depths 1,2 --naming seq --gates AND,OR --shot_seed $S --threads 3
done
run results/lm_behavior_phi4mini_mixed.json runs/lm_behavior_phi4_mixed.log src/lm_behavior.py --model $P --n 100 --depths 1,2 --naming seq --gates AND,OR,XOR --threads 2

# ---- pretrained model: where an input's effect travels
run results/lm_trace_coder3b_d2.json runs/lm_trace_d2.log src/lm_trace.py --model $M --pairs 24 --n_in 3 --n_gates 2 --depth 2 --gates AND,OR --layer_step 3 --threads 2
run results/lm_trace_coder3b_d2_path.json runs/lm_trace_d2_path.log src/lm_trace.py --model $M --pairs 16 --n_in 3 --n_gates 2 --depth 2 --gates AND,OR --layer_step 3 --threads 2 --prefer_path 2 --seed 2
run results/lm_paths_coder3b_mixed.json runs/lm_paths_mixed.log src/lm_paths.py --model $M --n 240 --pairs 60 --gates AND,OR,XOR --naming seq --threads 2 --do paths,backpatch --src_layers 22,26,30,34 --dst_layers 6,10,14,18
run results/lm_paths_coder3b_andor_fine.json runs/lm_paths_andor_fine.log src/lm_paths.py --model $M --n 160 --pairs 80 --gates AND,OR --naming seq --threads 2 --do paths --fine 1
run results/lm_paths_phi4mini_mixed.json runs/lm_paths_phi4_mixed.log src/lm_paths.py --model $P --n 240 --pairs 60 --gates AND,OR,XOR --naming seq --threads 2 --do paths

# ---- pretrained model: readoffs at the gate lines
run results/lm_probe_coder3b_tree.json runs/lm_probe_tree.log src/lm_probe.py --model $M --n 600 --n_in 4 --n_gates 3 --depth 2 --gates AND,OR,XOR --naming seq --layer_step 2 --threads 3
# the same line a second time, with the states at the gate lines saved (about 0.8 GB) for the split analysis.
# (The stored file of this second run was written to runs/lm_probe_tree_rerun.json and copied to results/.)
run results/lm_probe_coder3b_tree_run2.json runs/lm_probe_tree_run2.log src/lm_probe.py --model $M --n 600 --n_in 4 --n_gates 3 --depth 2 --gates AND,OR,XOR --naming seq --layer_step 2 --threads 3 --save_acts runs/acts/coder3b_probe_tree.npz
# the same probes on splits that keep repeated text prefixes and repeated combinations out of the test (no model;
# reads the states stored by the line above)
run results/lm_probe_splits_coder3b_tree.json runs/lm_probe_splits.log src/lm_probe_splits.py --acts runs/acts/coder3b_probe_tree.npz --check results/lm_probe_coder3b_tree.json --workers 2
run results/lm_probe_counts_coder3b_tree.json runs/lm_probe_counts.log src/lm_probe_splits.py --acts runs/acts/coder3b_probe_tree.npz --counts_only
run results/lm_probe_iters_coder3b_tree.json runs/lm_probe_iters.log src/lm_probe_splits.py --acts runs/acts/coder3b_probe_tree.npz --iters_only
# which fits of the three runs above raised scikit-learn's convergence warning, read from their logs (no model).
# (The stored file was made from my logs of these three runs, kept gzipped in verification/logs/.)
run results/lm_probe_warnings_coder3b_tree.json runs/lm_probe_warnings.log src/probe_log_warnings.py \
  --run runs/lm_probe_tree.log results/lm_probe_coder3b_tree.json \
  --run runs/lm_probe_tree_run2.log results/lm_probe_coder3b_tree_run2.json --count runs/lm_probe_splits.log

# ---- pretrained model, one gate: every circuit out = G(x, y) with four inputs (192 per gate).  Logit by cell, the
# effect of each input line's value at the last prompt token, and edits at the answer tokens of the prompts the model
# answers correctly (all XOR prompts, 64 each of AND and OR)
run results/lm_operands_coder3b_allcells.json runs/lm_operands_allcells.log src/lm_operands.py --model $M --gates AND,OR,XOR --n 576 \
  --test_per_gate XOR:192,AND:64,OR:64 --vars x,y,out,xline,xother,u,rand,zero --held_from 0,24,28 --held_from_short 0,24 \
  --held_scales 1 --add_layers 24 --scales 1 --save_acts runs/acts/coder3b_allcells.npz --threads 2
# exact decomposition of the last-token state and of the logit difference over the 16 input assignments (no model run)
python src/lm_anova.py --acts runs/acts/coder3b_allcells.npz --out results/lm_anova_coder3b_allcells.json
# the answer tokens' states swapped with those of the prompt in which the first operand is really flipped, layer by layer
run results/lm_window_coder3b_allcells.json runs/lm_window_allcells.log src/lm_window.py --model $M --swap_layers 12,16,20,22,24,26,28,35 \
  --self_layers 20 --coord_edits line:8-20,spec:0-99,xo:0-99,probe:0-99,probe:8-20 --read_layers 22,24,26,28,32 --threads 2
# partial swaps: which terms of the exact decomposition carry what the swap finds (own term, pair term, the rest)
run results/lm_terms_coder3b_allcells.json runs/lm_terms_allcells.log src/lm_window.py --model $M --swap_layers 24,26,28 --self_layers "" --coord_edits "" \
  --term_swaps "x@24,xy@24,x+xy@24,rest@24,x@26,xy@26,x+xy@26,rest@26,x@28,xy@28,x+xy@28,rest@28" --read_layers 26,28,32 --threads 2
# the same partial swaps with three threads, kept for the note on thread counts (table lm_threads)
run results/lm_terms_coder3b_allcells_threads3.json runs/lm_terms_allcells_threads3.log src/lm_window.py --model $M --swap_layers "" --self_layers "" --coord_edits "" \
  --term_swaps "x@24,xy@24,x+xy@24,rest@24,x@26,xy@26,x+xy@26,rest@26,x@28,xy@28,x+xy@28,rest@28" --read_layers 26,28,32 --threads 3
# the same after the last layer: what holding a term to the end amounts to
run results/lm_terms35_coder3b_allcells.json runs/lm_terms35_allcells.log src/lm_window.py --model $M --swap_layers 35 --self_layers "" --coord_edits "" \
  --term_swaps "x@35,xy@35,x+xy@35,rest@35" --read_layers 28,32 --threads 2
# one-direction edits added once after layers 24, 26 and 28: like for like with the swaps in parts
run results/lm_addonce_coder3b_allcells.json runs/lm_addonce_allcells.log src/lm_operands.py --model $M --gates AND,OR,XOR --n 576 \
  --test_per_gate XOR:192,AND:64,OR:64 --vars x,xline,xother --held_from "" --held_from_short "" --add_layers 24,26,28 --scales 1 --threads 2
# the same circuits with another draw of the solved examples, unedited
run results/lm_operands_coder3b_allcells_shots8.json runs/lm_operands_allcells_shots8.log src/lm_operands.py --model $M --gates AND,OR,XOR --n 576 --base_only 1 --shot_seed 8 \
  --save_acts runs/acts/coder3b_allcells_shots8.npz --threads 3
python src/lm_anova.py --acts runs/acts/coder3b_allcells_shots8.npz --out results/lm_anova_coder3b_allcells_shots8.json
# asymmetric gates GT and LT (their own instruction text and six solved examples): all five gates unedited, then edits on GT
run results/lm_operands_coder3b_asym_cells.json runs/lm_operands_asym_cells.log src/lm_operands.py --model $M --gates AND,OR,XOR,GT,LT --n 960 --prompt asym --shots 6 --base_only 1 --threads 2
run results/lm_operands_coder3b_asym.json runs/lm_operands_asym.log src/lm_operands.py --model $M --gates GT,LT --n 384 \
  --test_per_gate GT:192,LT:0 --prompt asym --shots 6 --vars x,y,out,u,rand,zero --held_from 0,24 --held_from_short 24 \
  --held_scales 1 --add_layers 24 --scales 1 --save_acts runs/acts/coder3b_asym_gtlt.npz --threads 2
python src/lm_anova.py --acts runs/acts/coder3b_asym_gtlt.npz --out results/lm_anova_coder3b_asym.json
# the same circuits with a draw of the six solved examples in which GT and LT each end one example with the answer 0
# and one with the answer 1 (in the default draw three examples end in LT with the answer 0 and none in GT)
run results/lm_operands_coder3b_asym_shots11.json runs/lm_operands_asym_shots11.log src/lm_operands.py --model $M --gates GT,LT --n 384 \
  --test_per_gate GT:192,LT:192 --prompt asym --shots 6 --shot_seed 11 --vars x,y,u,rand,zero --held_from 0 --held_from_short 0 \
  --held_scales 1 --add_layers "" --save_acts runs/acts/coder3b_asym_gtlt_shots11.npz --threads 3
python src/lm_anova.py --acts runs/acts/coder3b_asym_gtlt_shots11.npz --out results/lm_anova_coder3b_asym_shots11.json
run results/lm_terms_coder3b_asym.json runs/lm_terms_asym.log src/lm_window.py --model $M --gates GT,LT --n 384 --prompt asym --shots 6 \
  --test_per_gate GT:192,LT:0 --swap_layers 24,28 --self_layers "" --coord_edits "" --term_swaps "x@24,xy@24,x+xy@24,x@28,xy@28,x+xy@28" --read_layers 26,28,32 --threads 2

# ---- pretrained model, two gates (AND and OR): every prompt unedited with the exact decomposition over the three inputs
#      (default examples and another draw), edits at the answer tokens, unedited geometry, edits at the gate lines
run results/lm_depth2_coder3b.json runs/lm_depth2.log src/lm_depth2.py --model $M --save_acts runs/acts/coder3b_depth2.npz --threads 3
run results/lm_depth2_coder3b_shots8.json runs/lm_depth2_shots8.log src/lm_depth2.py --model $M --shot_seed 8 --save_acts runs/acts/coder3b_depth2_shots8.npz --threads 3
# the middle gate's line moved along the gate-word part of its pair term (three threads, like the decomposition it uses)
run results/lm_depth2_edit_coder3b.json runs/lm_depth2_edit.log src/lm_depth2_edit.py --model $M --ref_acts runs/acts/coder3b_depth2.npz --threads 3
run results/lm_depth2_edit_coder3b_shots8.json runs/lm_depth2_edit_shots8.log src/lm_depth2_edit.py --model $M --shot_seed 8 --ref_acts runs/acts/coder3b_depth2_shots8.npz --threads 3
run results/lm_ans_coder3b_andor.json runs/lm_ans_andor.log src/lm_ans.py --model $M --n 160 --n_test 80 --gates AND,OR --naming seq \
  --steer_layers 22,24,26,28 --dirs mid,c,out,rand --held_from 0,20,24 --held_dirs mid,c,a,out,rand,zero --do readoff,steer,held,attn --threads 2
run results/lm_ans_coder3b_andor_geom.json runs/lm_ans_geom.log src/lm_ans.py --model $M --n 160 --n_test 80 --gates AND,OR --naming seq --do geom --threads 2
run results/lm_inplace_coder3b_andor.json runs/lm_inplace_andor.log src/lm_inplace.py --model $M --n 160 --pairs 120 --pairs_in 30 --gates AND,OR --naming seq --threads 2

# ---- second pretrained model
run results/lm_operands_phi4mini_allcells.json runs/lm_operands_phi4_allcells.log src/lm_operands.py --model $P --gates AND,OR,XOR --n 576 \
  --test_per_gate XOR:192,AND:64,OR:64 --vars x,out,xline,xother,u,rand,zero --held_from 0 --held_from_short 0 \
  --held_scales 1 --add_layers "" --save_acts runs/acts/phi4_allcells.npz --threads 3
python src/lm_anova.py --acts runs/acts/phi4_allcells.npz --out results/lm_anova_phi4mini_allcells.json
run results/lm_depth2_phi4mini.json runs/lm_depth2_phi4.log src/lm_depth2.py --model $P --save_acts runs/acts/phi4_depth2.npz --threads 3
run results/lm_window_phi4mini_allcells.json runs/lm_window_phi4_allcells.log src/lm_window.py --model $P --swap_layers 12,16,20,24,28,31 \
  --self_layers 16 --coord_edits "" --term_swaps "x@20,xy@20,x+xy@20,x@24,xy@24,x+xy@24" --read_layers 20,24,28 --threads 3
run results/lm_ans_phi4mini_andor_geom.json runs/lm_ans_phi4_geom.log src/lm_ans.py --model $P --n 160 --n_test 80 --gates AND,OR --naming seq --do geom --threads 2

# ---- Part 3: larger models, run from quantized files through llama.cpp (pip install llama-cpp-python; 4 threads;
#      32-bit activations).  The 8-bit files are conversions of the published weights with the script
#      convert_hf_to_gguf.py that ships with llama.cpp (--outtype q8_0); the 5-bit files are published conversions
#      (bartowski/Qwen2.5-Coder-14B-Instruct-GGUF and bartowski/phi-4-GGUF, the files named Q5_K_M).
#      One model is loaded at a time: the 14B file needs about 12 GB of memory.  About 6 hours in all.  Each line
#      gives the number of threads the run was made with (2 for the first runs of the 3B and 7B files, 4 after).
GG=${GGUF_DIR:-/workspace/gguf}
G05=$GG/own-qwen2.5-coder-0.5b-instruct-q8_0.gguf
G3=$GG/own-qwen2.5-coder-3b-instruct-q8_0.gguf
G7=$GG/own-qwen2.5-coder-7b-instruct-q8_0.gguf
G14=$GG/Qwen2.5-Coder-14B-Instruct-Q5_K_M.gguf
GP=$GG/phi-4-Q5_K_M.gguf
run4() { out=$1; log=$2; shift 2; if [ ! -s "$out" ]; then OMP_NUM_THREADS=4 python -u "$@" --threads 4 --out $out > $log 2>&1; fi; }
run2() { out=$1; log=$2; shift 2; if [ ! -s "$out" ]; then OMP_NUM_THREADS=2 python -u "$@" --threads 2 --out $out > $log 2>&1; fi; }
cls() { if [ ! -s results/lm_depth2_classes_$2.json ]; then python -u src/lm_depth2_classes.py --acts runs/acts/$1.npz --out results/lm_depth2_classes_$2.json > runs/lm_depth2_classes_$2.log 2>&1; fi; }
# The wrapper for these files, on the smallest model of the family.  The checks that an edit which should change
# nothing changes nothing need weights that are not quantized, so they were run on a 32-bit float conversion
# (convert_hf_to_gguf.py --outtype f32; 2 GB, deleted afterwards): 22 pass.  On the 8-bit file 6 of the 22 fail at the
# same tolerance, by up to 0.055 logits, which is the noise floor that lm_noise_floor.py measures (last lines below).
python src/checks.py lm --model $GG/own-qwen2.5-coder-0.5b-instruct-f32.gguf --threads 2 --dtype f32 > verification/checks_lm_gguf_coder05b_f32.txt
python src/checks.py lm --model $G05 --threads 2 --dtype f32 > verification/checks_lm_gguf_coder05b_q8.txt || true
# Token positions are checked by checks.py on the 0.5B model; the larger files of the family give the same token ids
# for every prompt of the experiments (vocabularies only, no weights are loaded):
python src/check_tokens_same.py $G05 $G3 $G7 $G14 > verification/check_tokens_same.txt
# Phi-4 has another tokenizer: is each of the 31 labelled tokens of a two-level prompt the text its label names?
python src/check_token_labels.py $G05 $G14 $GP > verification/check_token_labels.txt
# the analysis code on made-up states with known answers
python src/lm_depth2_classes.py --selftest 1 > verification/selftest_depth2_classes.txt
python src/lm_depth2_tokens.py --do selftest > verification/selftest_depth2_tokens.txt
python src/lm_depth2_cross.py --selftest 1 > verification/selftest_depth2_cross.txt
python src/lm_depth3_chain.py --do selftest > verification/selftest_depth3_chain.txt
# behaviour: accuracy by depth, and every prompt of the nine two-level forms
run2 results/lm_behavior_coder3b_q8_mixed_n300.json runs/lm_behavior_coder3b_q8_mixed_n300.log src/lm_behavior.py --model $G3 --n 300 --depths 1,2,3,4 --naming seq --gates AND,OR,XOR
run2 results/lm_behavior_coder3b_q8_mixed_shots8.json runs/lm_behavior_coder3b_q8_mixed_shots8.log src/lm_behavior.py --model $G3 --n 100 --depths 1,2,3 --naming seq --gates AND,OR,XOR --shot_seed 8
run2 results/lm_behavior_coder7b_q8_mixed_n100.json runs/lm_behavior_coder7b_q8_mixed_n100.log src/lm_behavior.py --model $G7 --n 100 --depths 1,2,3,4 --naming seq --gates AND,OR,XOR
run4 results/lm_behavior_coder14b_q5_mixed_n100.json runs/lm_behavior_coder14b_q5_mixed_n100.log src/lm_behavior.py --model $G14 --n 100 --depths 1,2,3,4 --naming seq --gates AND,OR,XOR
run4 results/lm_behavior_phi4_q5_mixed_n100.json runs/lm_behavior_phi4_q5_mixed_n100.log src/lm_behavior.py --model $GP --n 100 --depths 1,2,3,4 --naming seq --gates AND,OR,XOR
run2 results/lm_depth2_forms_coder3b_q8.json runs/lm_depth2_forms_coder3b_q8.log src/lm_depth2_forms.py --model $G3
run4 results/lm_depth2_forms_coder14b_q5.json runs/lm_depth2_forms_coder14b_q5.log src/lm_depth2_forms.py --model $G14
# the 192 prompts of the two mixed forms, unedited, with the states of six tokens; value or count along held-out directions
run2 results/lm_depth2_coder3b_q8.json runs/lm_depth2_coder3b_q8.log src/lm_depth2.py --model $G3 --save_acts runs/acts/coder3b_q8_depth2.npz
run2 results/lm_depth2_coder3b_q8_shots8.json runs/lm_depth2_coder3b_q8_shots8.log src/lm_depth2.py --model $G3 --shot_seed 8 --save_acts runs/acts/coder3b_q8_depth2_shots8.npz
run4 results/lm_depth2_coder7b_q8.json runs/lm_depth2_coder7b_q8.log src/lm_depth2.py --model $G7 --save_acts runs/acts/coder7b_q8_depth2.npz
run4 results/lm_depth2_coder14b_q5.json runs/lm_depth2_coder14b_q5.log src/lm_depth2.py --model $G14 --save_acts runs/acts/coder14b_q5_depth2.npz
run4 results/lm_depth2_coder14b_q5_shots8.json runs/lm_depth2_coder14b_q5_shots8.log src/lm_depth2.py --model $G14 --shot_seed 8 --save_acts runs/acts/coder14b_q5_depth2_shots8.npz
run4 results/lm_depth2_phi4_q5.json runs/lm_depth2_phi4_q5.log src/lm_depth2.py --model $GP --save_acts runs/acts/phi4_q5_depth2.npz
cls coder3b_q8_depth2 coder3b_q8; cls coder3b_q8_depth2_shots8 coder3b_q8_shots8; cls coder7b_q8_depth2 coder7b_q8
cls coder14b_q5_depth2 coder14b_q5; cls coder14b_q5_depth2_shots8 coder14b_q5_shots8; cls phi4_q5_depth2 phi4_q5
# 14B: every token of the circuit block at layers 22 to 46 (1.5 GB under runs/acts/), the token map, the output's read-off
run4 results/lm_depth2_tokens_coder14b_q5.json runs/lm_depth2_tokens_coder14b_q5.log src/lm_depth2_tokens.py --do states,analyse --model $G14 \
  --ref runs/acts/coder14b_q5_depth2.npz --acts runs/acts/coder14b_q5_tokens
python src/lm_depth2_tokens.py --do last --ref runs/acts/coder14b_q5_depth2.npz --acts runs/acts/coder14b_q5_tokens \
  --out results/lm_depth2_tokens_coder14b_q5.json >> runs/lm_depth2_tokens_coder14b_q5.log 2>&1
python src/lm_depth2_tokens.py --do geometry --ref runs/acts/coder14b_q5_depth2.npz --acts runs/acts/coder14b_q5_tokens \
  --out results/lm_depth2_tokens_coder14b_q5.json >> runs/lm_depth2_tokens_coder14b_q5.log 2>&1
# what "one threshold separates the value" depends on: centring, open and hidden prompts, the direction from hidden prompts (no model)
python src/lm_depth2_tokens.py --do sep --ref runs/acts/coder14b_q5_depth2.npz --acts runs/acts/coder14b_q5_tokens \
  --out results/lm_depth2_tokens_coder14b_q5.json >> runs/lm_depth2_tokens_coder14b_q5.log 2>&1
# 14B: the value direction moved by its gap (the run was stopped after its first two conditions)
run4 results/lm_depth2_dir_coder14b_q5.json runs/lm_depth2_dir_coder14b_q5.log src/lm_depth2_dir.py --model $G14 --acts runs/acts/coder14b_q5_depth2.npz \
  --conds "D@arg2+nl+use:26,rand@arg2+nl+use:26"
# how far the edit and its random control displace the state if each layer's addition is carried on (no model; added
# to the result file after the thirteenth referee's report)
python src/lm_depth2_dir.py --sizes_only 1 --acts runs/acts/coder14b_q5_depth2.npz --out results/lm_depth2_dir_coder14b_q5.json >> runs/lm_depth2_dir_coder14b_q5.log 2>&1
# 14B: states taken from the paired prompt (the cache of the gate lines' states takes 1.9 GB; the conditions were run
#      in four batches that append to one result file; the last two batches use the directions of every token)
SW="python -u src/lm_depth2_swap.py --model $G14 --acts runs/acts/coder14b_q5_depth2.npz --cache runs/acts/coder14b_q5_swap --threads 4 --out results/lm_depth2_swap_coder14b_q5.json"
if [ ! -s results/lm_depth2_swap_coder14b_q5.json ]; then
  export OMP_NUM_THREADS=4
  $SW --conds "full@midline+outline:0,full@arg2+nl+use:26,Dfix@arg2+nl+use:26,rest@arg2+nl+use:26" > runs/lm_depth2_swap_coder14b_q5.log 2>&1
  $SW --conds "Gfix@arg2+nl+use:26,Vfix@arg2+nl+use:26,Grest@arg2+nl+use:26,full@midline+outline:26,full@midline:0" >> runs/lm_depth2_swap_coder14b_q5.log 2>&1
  $SW --tokens_acts runs/acts/coder14b_q5_tokens --conds "full@arg2+nl+outline:28,Dfix@arg2+nl+outline:28,rest@arg2+nl+outline:28,Gfix@arg2+nl+outline:28,full@outline:0" >> runs/lm_depth2_swap_coder14b_q5.log 2>&1
  $SW --tokens_acts runs/acts/coder14b_q5_tokens --conds "full@answord+anscolon:36,Ofix@answord+anscolon:36,Orest@answord+anscolon:36,Oproj@answord+anscolon:30-36,Dproj@nl:28,full@nl:28" >> runs/lm_depth2_swap_coder14b_q5.log 2>&1
fi
# the operands' values of every prompt written into the result file (no model), for the tables by base and source assignment
python src/lm_depth2_swap.py --layout_only 1 --acts runs/acts/coder14b_q5_depth2.npz --out results/lm_depth2_swap_coder14b_q5.json
# the code of an input's value at the tokens that name it (no model)
python src/lm_depth2_tokens.py --do usesites --ref runs/acts/coder14b_q5_depth2.npz --acts runs/acts/coder14b_q5_tokens \
  --out results/lm_depth2_tokens_coder14b_q5.json >> runs/lm_depth2_tokens_coder14b_q5.log 2>&1
# the two routes crossed, 14B and 3B
run4 results/lm_depth2_cross_coder14b_q5.json runs/lm_depth2_cross_coder14b_q5.log src/lm_depth2_cross.py --model $G14 --acts runs/acts/coder14b_q5_depth2.npz
run4 results/lm_depth2_cross_coder3b_q8.json runs/lm_depth2_cross_coder3b_q8.log src/lm_depth2_cross.py --model $G3 --acts runs/acts/coder3b_q8_depth2.npz
# 14B: the cross again on the two forms whose gates are the same word (AND>AND, OR>OR), so that with the mixed forms
#      the middle gate and the last gate are crossed in full (0.5 GB of states)
run4 results/lm_depth2_coder14b_q5_same.json runs/lm_depth2_coder14b_q5_same.log src/lm_depth2.py --model $G14 --forms "AND>AND,OR>OR" --save_acts runs/acts/coder14b_q5_depth2_same.npz
run4 results/lm_depth2_cross_coder14b_q5_same.json runs/lm_depth2_cross_coder14b_q5_same.log src/lm_depth2_cross.py --model $G14 --forms "AND>AND,OR>OR" --acts runs/acts/coder14b_q5_depth2_same.npz
cls coder14b_q5_depth2_same coder14b_q5_same
# 14B: one coordinate crossed (the value coordinate at three tokens), and an input's value coordinate or the whole
#      state written at the token that names an operand of the middle gate, with the read-offs of the gate's value
run4 results/lm_depth2_cross_coder14b_q5_coord.json runs/lm_depth2_cross_coder14b_q5_coord.log src/lm_depth2_cross.py --model $G14 --acts runs/acts/coder14b_q5_depth2.npz \
  --conds "Dproj@arg2+nl+use:26,Iproj@midarg1:16,Iproj@arg2:16,Iset@midarg1:16"
# 14B: the edit of an input's coordinate again, (a) in the 24 cells where the last gate hides the middle gate, where the
#      gate's value differs from "at least two of the three inputs are 1", and (b) with a fixed step in place of the
#      flipped prompt's coordinate, so that what is written depends on neither the other operand nor the gate word
run4 results/lm_depth2_cross_coder14b_q5_coord_hidden.json runs/lm_depth2_cross_coder14b_q5_coord_hidden.log src/lm_depth2_cross.py --model $G14 --acts runs/acts/coder14b_q5_depth2.npz \
  --hidden 2 --conds "Iproj@midarg1:16,Istep@midarg1:16,Istep@arg2:16"
run4 results/lm_depth2_cross_coder14b_q5_step.json runs/lm_depth2_cross_coder14b_q5_step.log src/lm_depth2_cross.py --model $G14 --acts runs/acts/coder14b_q5_depth2.npz \
  --conds "Istep@midarg1:16,Istep@arg2:16"
# 14B: the control that the twelfth referee found missing: the step of Istep, with the same signs, along a random
#      direction orthogonal to the input's direction (Irand: one direction held over the layers; Irandl: a new one at
#      every layer), in the open cells and in the hidden cells
run4 results/lm_depth2_cross_coder14b_q5_rand.json runs/lm_depth2_cross_coder14b_q5_rand.log src/lm_depth2_cross.py --model $G14 --acts runs/acts/coder14b_q5_depth2.npz \
  --conds "Irand@midarg1:16,Irandl@midarg1:16,Irand@arg2:16"
run4 results/lm_depth2_cross_coder14b_q5_rand_hidden.json runs/lm_depth2_cross_coder14b_q5_rand_hidden.log src/lm_depth2_cross.py --model $G14 --acts runs/acts/coder14b_q5_depth2.npz \
  --hidden 2 --conds "Irand@midarg1:16,Irandl@midarg1:16,Irand@arg2:16"
# 14B: both controls with a second draw of the random directions (--seed 1), and the larger one at the second
#      operand's token as well.  Added after the thirteenth referee's report: the two files above share one draw
#      (both use --seed 0 and the directions are drawn in a fixed order), and had Irandl at the first operand only.
run4 results/lm_depth2_cross_coder14b_q5_rand_s1.json runs/lm_depth2_cross_coder14b_q5_rand_s1.log src/lm_depth2_cross.py --model $G14 --acts runs/acts/coder14b_q5_depth2.npz \
  --seed 1 --conds "Irand@midarg1:16,Irandl@midarg1:16,Irand@arg2:16,Irandl@arg2:16"
run4 results/lm_depth2_cross_coder14b_q5_rand_s1_hidden.json runs/lm_depth2_cross_coder14b_q5_rand_s1_hidden.log src/lm_depth2_cross.py --model $G14 --acts runs/acts/coder14b_q5_depth2.npz \
  --seed 1 --hidden 2 --conds "Irand@midarg1:16,Irandl@midarg1:16,Irand@arg2:16,Irandl@arg2:16"
# 14B: three-level chains (the states take 1.8 GB); the analysis was run again from the saved states after it was extended
if [ ! -s results/lm_depth3_coder14b_q5.json ]; then
  OMP_NUM_THREADS=4 python -u src/lm_depth3_chain.py --do states --model $G14 --threads 4 --first_layer 24 --acts runs/acts/coder14b_q5_depth3 \
    --out results/lm_depth3_coder14b_q5.json > runs/lm_depth3_coder14b_q5.log 2>&1
  python -u src/lm_depth3_chain.py --do analyse --acts runs/acts/coder14b_q5_depth3 --out results/lm_depth3_coder14b_q5.json > runs/lm_depth3_coder14b_q5_analyse.log 2>&1
fi
run4 results/lm_depth3_edit_coder14b_q5.json runs/lm_depth3_edit_coder14b_q5.log src/lm_depth3_chain.py --do edit --model $G14 --acts runs/acts/coder14b_q5_depth3 --stride 7 \
  --conds "v1@g1_arg2+g1_nl+v1_use:26,rand:v1@g1_arg2+g1_nl+v1_use:26,v2@g2_arg2+g2_nl+v2_use:28,rand:v2@g2_arg2+g2_nl+v2_use:28,out@ans_word+ans_colon:30-36,rand:out@ans_word+ans_colon:30-36"
# Phi-4: every token of the circuit block at layers 12 to 38 (1.6 GB), the token map, the output's read-off, and the
#        two main edits of the 14B model.  The layers of the edits follow two rules fixed before the edits were run:
#        the value coordinate is moved from two layers before the first layer at which the value's share along D is
#        above 0.9 in both forms at either token (17 at the token naming the gate, so from 15; in the 14B: 28 and 26);
#        the output coordinate is written in the seven layers that end at the first layer at which both shares at the
#        `:` of answer are above 0.9 (21, so 15 to 21; in the 14B: 36 and 30 to 36), and the whole state of the two
#        tokens is taken from that layer on.  The last two conditions were chosen after Phi-4's read-offs had shown
#        that its last token holds the output from layer 18: the same seven-layer rule at the last token (12 to 18),
#        and the three answer tokens, each over layers 12 to 21.  They were run in a second call that appends.
#        A third call, after the twelfth referee's report, adds: the last token alone over layers 12 to 21, the whole
#        state of `answer` and its `:` from layer 12 (before the last token holds the output), and both gate lines.
run4 results/lm_depth2_tokens_phi4_q5.json runs/lm_depth2_tokens_phi4_q5.log src/lm_depth2_tokens.py --do states,analyse --model $GP --first_layer 12 \
  --ref runs/acts/phi4_q5_depth2.npz --acts runs/acts/phi4_q5_tokens
python src/lm_depth2_tokens.py --do last --ref runs/acts/phi4_q5_depth2.npz --acts runs/acts/phi4_q5_tokens \
  --out results/lm_depth2_tokens_phi4_q5.json >> runs/lm_depth2_tokens_phi4_q5.log 2>&1
python src/lm_depth2_tokens.py --do sep --ref runs/acts/phi4_q5_depth2.npz --acts runs/acts/phi4_q5_tokens \
  --out results/lm_depth2_tokens_phi4_q5.json >> runs/lm_depth2_tokens_phi4_q5.log 2>&1
run4 results/lm_depth2_dir_phi4_q5.json runs/lm_depth2_dir_phi4_q5.log src/lm_depth2_dir.py --model $GP --acts runs/acts/phi4_q5_depth2.npz \
  --conds "D@arg2+nl+use:15,rand@arg2+nl+use:15"
python src/lm_depth2_dir.py --sizes_only 1 --acts runs/acts/phi4_q5_depth2.npz --out results/lm_depth2_dir_phi4_q5.json >> runs/lm_depth2_dir_phi4_q5.log 2>&1
SWP="python -u src/lm_depth2_swap.py --model $GP --acts runs/acts/phi4_q5_depth2.npz --cache runs/acts/phi4_q5_swap --tokens_acts runs/acts/phi4_q5_tokens --threads 4 --out results/lm_depth2_swap_phi4_q5.json"
if [ ! -s results/lm_depth2_swap_phi4_q5.json ]; then
  export OMP_NUM_THREADS=4
  $SWP --conds "full@answord+anscolon:21,Oproj@answord+anscolon:15-21" > runs/lm_depth2_swap_phi4_q5.log 2>&1
  $SWP --conds "Oproj@anslast:12-18,Oproj@answord+anscolon+anslast:12-21" >> runs/lm_depth2_swap_phi4_q5.log 2>&1
  $SWP --conds "Oproj@anslast:12-21,full@answord+anscolon:12,full@midline+outline:0" > runs/lm_depth2_swap_phi4_q5_more.log 2>&1
fi
# The read-offs of the output in the state's own units, and what is read later on the direction along which a
# coordinate was written, are stored by the swap script for every condition that it runs with --tokens_acts.  The
# result files of this repository were made before the script stored them: the first were added from the saved states
# (--raw_only 1, no model), and the four conditions that write the output's coordinate (three on Phi-4, one on the
# 14B) were run a second time for the second (logs runs/lm_depth2_swap_*_more.log; scratch/big_queue22.sh).
# The second runs gave the same logit differences as the first in every pair.
# what any edit does to the answer of a quantized model: one state changed by a negligible amount
if [ ! -s results/lm_noise_floor_coder05b_q8.json ]; then OMP_NUM_THREADS=1 python src/lm_noise_floor.py --model $G05 --threads 1 --out results/lm_noise_floor_coder05b_q8.json; fi
run4 results/lm_noise_floor_coder14b_q5.json runs/lm_noise_floor_coder14b_q5.log src/lm_noise_floor.py --model $G14

# ---- Part 4: the 14B model's gate lines without an assumed direction
mkdir -p runs/logs
# From the saved states of Part 3, with no model: what a token's state is a function of (shares of its variation over
# the input assignments, with the value that the other gate word would give as the control), the exact split, the
# shape of the classes, and each gate word's own vector; the same on Phi-4's states; the shares for the three-gate
# chains; and the shares computed a second time with the variables worked out again from the prompts.
geom() { if [ ! -s results/lm_depth2_geom_$1.json ]; then python -u src/lm_depth2_geom.py --acts runs/acts/$1_depth2.npz --tokens_acts runs/acts/$1_tokens \
  --tokens m_gate,m_a,m_b,m_nl,use,cuse,o_nl,ans_word,ans_colon,ans_last --layers $2 --out results/lm_depth2_geom_$1.json > runs/logs/geom_$1.log 2>&1; fi; }
geom coder14b_q5 22,24,26,28,30,34,40,46
geom phi4_q5 12,14,16,18,20,22,24,28,32,38
# The same measures at every layer from 22 to 46 at the three tokens that the depth-2 files hold for both draws of the
# solved examples (the states are read from the .npz files themselves), the check that the two files of the first draw
# hold the same states, and the check that the script's self-test fails when an error is planted in a measure.
DENSE=22,23,24,25,26,27,28,29,30,31,32,33,34,35,36,37,38,39,40,41,42,43,44,45,46
geomd() { if [ ! -s results/lm_depth2_geom_coder14b_q5_$1.json ]; then python -u src/lm_depth2_geom.py --acts runs/acts/$2 --tokens m_b,m_nl,use \
  --layers $DENSE --out results/lm_depth2_geom_coder14b_q5_$1.json > runs/logs/geom_coder14b_q5_$1.log 2>&1; fi; }
geomd dense coder14b_q5_depth2.npz
geomd shots8 coder14b_q5_depth2_shots8.npz
python src/check_draw2_states.py > verification/check_draw2_states.txt
python src/check_selftest_mutations.py > verification/selftest_mutations.txt
if [ ! -s results/lm_depth3_shares_coder14b_q5.json ]; then
  python -u src/lm_depth3_shares.py --acts runs/acts/coder14b_q5_depth3 --out results/lm_depth3_shares_coder14b_q5.json > runs/logs/shares_14b.log 2>&1
fi
( python src/check_shares.py --tokens_acts runs/acts/coder14b_q5_tokens --acts runs/acts/coder14b_q5_depth2.npz \
    --chain_acts runs/acts/coder14b_q5_depth3 --tag coder14b_q5
  python src/check_shares.py --tokens_acts runs/acts/phi4_q5_tokens --acts runs/acts/phi4_q5_depth2.npz --tag phi4_q5 ) > verification/check_shares.txt
( for s in lm_depth2_geom lm_depth3_shares lm_depth2_write lm_chat_axis; do echo "## python src/$s.py --selftest 1"; python src/$s.py --selftest 1 2>&1; echo; done ) > verification/selftest_part4.txt
# The eight states of a token in one form and placement are affinely independent, so inside a placement every function
# of the inputs has a perfect linear read-off (no model)
( for t in coder14b_q5 phi4_q5; do echo "## python src/check_general_position.py ($t)"; python src/check_general_position.py --acts runs/acts/${t}_depth2.npz --tokens_acts runs/acts/${t}_tokens; echo; done ) > verification/check_general_position.txt
# Write-ins made of mean differences of saved states (nothing fitted), at the three tokens of Part 3's value edit from
# layer 26.  Eight calls append to one file.  Every move of the open cells (the first call was started with a longer
# list and stopped after its sixth condition, so that the three of the second call could run first); every move
# again with the three tokens split in two (the second operand's own token, and the other two); the pairs of the
# whole-state swaps in the cells where the last gate hides the middle gate; the pairs in the open cells with doses
# along the line between two real states, each word's own vector doubled, reversed, at two thirds and from the cells
# with the other value of c, the other word's vector reversed, from its own open cells and at the doses that give it
# the own vector's length, and the mean difference and the value vector doubled; then, on the pairs, the sources
# with the other gate word and the other value of c, all tokens of the two gate lines, and single tokens; and last,
# every move of the open cells with the whole state written at the two operand tokens of the middle gate's line and at
# the first operand's token alone.
# (The runs were made in this order by scratch/nl_queue7.sh, nl_queue8.sh and nl_queue10.sh, with the Phi-4 runs below
# before the sixth call and the chat controls before the last.)
WR="python -u src/lm_depth2_write.py --model $G14 --acts runs/acts/coder14b_q5_depth2.npz --tokens_acts runs/acts/coder14b_q5_tokens --threads 4 --out results/lm_depth2_write_coder14b_q5.json"
if [ ! -s results/lm_depth2_write_coder14b_q5.json ]; then
  export OMP_NUM_THREADS=4
  $WR --conds 'none@three:26,own@three:26,cell@three:26,xcell@three:26,val@three:26,cnt@three:26' > runs/logs/write_three.log 2>&1
  $WR --conds 'dd@three:26,xdd@three:26,xval@three:26' > runs/logs/write_three_b.log 2>&1
  $WR --conds 'own@m_b:26,own@m_nl+use:26,dd@m_nl+use:26,xdd@m_nl+use:26' > runs/logs/write_split.log 2>&1
  $WR --moves pairs --cells hidden --conds 'own@three:26,cell@three:26,xcell@three:26,val@three:26,dd@three:26,xdd@three:26' > runs/logs/write_hidden.log 2>&1
  $WR --moves pairs --conds 'own*0.25@three:26,own*0.5@three:26,own*0.75@three:26,own@three:26,own*1.5@three:26,dd@three:26,dd*2@three:26,dd*-1@three:26,dd*0.66@three:26,ddc@three:26,xdd@three:26,xdd*-1@three:26,xddc@three:26,xdd*0.75@three:26,xdd*1.15@three:26,cell@three:26,cell*2@three:26,val@three:26,val*2@three:26' \
    > runs/logs/write_pairs.log 2>&1
  $WR --moves pairs --conds 'xcell@three:26,cellc@three:26,xcellc@three:26,own@lines:26,cell@lines:26,xcell@lines:26,val@lines:26,dd@lines:26,own@use:26,dd@use:26,xdd@use:26,own@m_nl:26,dd@m_nl:26' \
    > runs/logs/write_pairs_b.log 2>&1
  $WR --moves pairs --conds 'xdd@m_nl:26' > runs/logs/write_pairs_c.log 2>&1
  $WR --conds 'own@m_a+m_b:26,own@m_a:26' > runs/logs/write_operands.log 2>&1
fi
# The same write-ins on Phi-4, from the layer at which Part 3 moved its value coordinate
run4 results/lm_depth2_write_phi4_q5.json runs/logs/write_phi4.log src/lm_depth2_write.py --model $GP --acts runs/acts/phi4_q5_depth2.npz --tokens_acts runs/acts/phi4_q5_tokens \
  --moves pairs --conds 'none@three:15,own@three:15,cell@three:15,xcell@three:15,val@three:15,dd@three:15,xdd@three:15'
# How long each written vector is and where it points, from the saved states (no model)
sizes() { if [ ! -s results/lm_depth2_write_sizes_$1.json ]; then python -u src/lm_depth2_write_sizes.py --acts runs/acts/$1_depth2.npz --tokens_acts runs/acts/$1_tokens \
  --layers $2 --out results/lm_depth2_write_sizes_$1.json > runs/logs/write_sizes_$3.log 2>&1; fi; }
sizes coder14b_q5 26,28,30,34,40,46 14b
sizes phi4_q5 16,18,20,24,28,32 phi4
# The model asked in words (chat format): the unedited states of the two gate lines of every prompt (1.1 GB); a check
# on 12 runs that a line set to its own stored states leaves the replies where they are; the questions after each
# edit; free text.  The queue went on from the states to the runs only if the model answers the circuits in this
# format (first-turn answer right in at least 0.9 of the prompts, at least half of the probability on the two digits).
CH="python -u src/lm_chat_report.py --model $G14 --acts runs/acts/coder14b_q5_depth2.npz --states runs/acts/coder14b_q5_chat --threads 4"
if [ ! -s results/lm_chat_report_coder14b_q5.json ]; then
  export OMP_NUM_THREADS=4
  $CH --stage peek --limit 4 --gen_tokens 60 --out results/lm_chat_report_coder14b_q5.json > runs/logs/chat_peek.log 2>&1
  $CH --stage states --out results/lm_chat_report_coder14b_q5.json > runs/logs/chat_states.log 2>&1
  $CH --stage run --limit 12 --conds none,self --questions value,detect --out results/lm_chat_selfcheck_coder14b_q5.json > runs/logs/chat_selfcheck.log 2>&1
  $CH --stage run --conds none,flip,flip5,noise,same --questions value,told,detect,where --out results/lm_chat_report_coder14b_q5.json > runs/logs/chat_run.log 2>&1
  $CH --stage write --conds none,flip --gen_pairs 8 --gen_tokens 60 --out results/lm_chat_report_coder14b_q5.json > runs/logs/chat_write.log 2>&1
fi
# The description without a direction, on the states stored in the chat format (no model)
if [ ! -s results/lm_depth2_geom_coder14b_q5_chat.json ]; then python -u src/lm_depth2_geom.py --acts runs/acts/coder14b_q5_depth2.npz --tokens_acts runs/acts/coder14b_q5_chat \
  --tokens m_gate,m_a,m_b,m_nl,use,cuse,o_nl --layers 22,24,26,28,30,34,40,46 --out results/lm_depth2_geom_coder14b_q5_chat.json > runs/logs/geom_coder14b_q5_chat.log 2>&1; fi
# Where var4's own line puts the prompts whose spoken report of var4 is at chance (no model; self-test first)
if [ ! -s results/lm_chat_axis_coder14b_q5.json ]; then python src/lm_chat_axis.py --selftest 1 > runs/logs/chat_axis_selftest.log 2>&1 && \
  python -u src/lm_chat_axis.py --acts runs/acts/coder14b_q5_depth2.npz --states runs/acts/coder14b_q5_chat --raw runs/acts/coder14b_q5_tokens \
  --chat results/lm_chat_report_coder14b_q5.json --out results/lm_chat_axis_coder14b_q5.json > runs/logs/chat_axis.log 2>&1; fi
# Controls for the chat runs, in a file of their own: the random change at 4 and 16 times the flip's length (can the
# yes-or-no reply move at all?), no edit with the other digit in the transcript, and the unedited replies of the
# prompts that `same` takes its states from
if [ ! -s results/lm_chat_controls_coder14b_q5.json ]; then
  export OMP_NUM_THREADS=4
  $CH --stage run --conds noise4,noise16 --questions value,detect,where --out results/lm_chat_controls_coder14b_q5.json > runs/logs/chat_controls.log 2>&1
  $CH --stage run --conds swapdigit --questions detect,where --out results/lm_chat_controls_coder14b_q5.json >> runs/logs/chat_controls.log 2>&1
  $CH --stage run --conds srcnone --questions value,told --out results/lm_chat_controls_coder14b_q5.json >> runs/logs/chat_controls.log 2>&1
fi
# The two reports of var4 with no edit and the other digit in the transcript: how much of a report comes from the
# digit that the transcript gives as the answer to the circuit.  A file of its own, because the run stage replaces a
# condition in the file it writes to and the controls file holds `swapdigit` with the two questions about an edit.
# (Made by scratch/nl_queue11.sh.)
if [ ! -s results/lm_chat_swapvalue_coder14b_q5.json ]; then
  export OMP_NUM_THREADS=4
  $CH --stage run --conds swapdigit --questions value,told --out results/lm_chat_swapvalue_coder14b_q5.json > runs/logs/chat_swapvalue.log 2>&1
fi
# The model told before it reads the circuit that the middle variable's line will be overwritten, and the edit made
run4 results/lm_chat_warn_coder14b_q5.json runs/logs/chat_warn.log src/lm_chat_warn.py --model $G14 --acts runs/acts/coder14b_q5_depth2.npz \
  --notices kept,warned,told --check results/lm_chat_report_coder14b_q5.json

# ---- tables and figures of the README and of PART4.md, and the check of their numbers against the tables
python src/report_tables.py > verification/tables.md
python src/figures.py all
python src/check_readme.py
# A second computation, with code that shares nothing with the table code, of the Part 4 tables that no referee
# recomputed (the write-ins at the operand tokens, the control runs of the chat questions), compared cell by cell
python src/check_nl_second.py > verification/nl_second_computation.txt
