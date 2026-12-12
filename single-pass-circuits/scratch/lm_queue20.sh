#!/bin/bash
# After lm_queue19.sh: the behaviour files that stored no raw logit differences, run again so that a tie counts
# one half everywhere, and the shuffled-names test with the default example circuits (only the names shuffled).
cd /workspace/AI-works/single-pass-circuits
source /workspace/venv/bin/activate
export OMP_NUM_THREADS=3 HF_HOME=/workspace/hf-cache HF_HUB_OFFLINE=1
M=Qwen/Qwen2.5-Coder-3B-Instruct
until [ -f runs/lm_queue19.finished ]; do sleep 30; done
OLD=/tmp/claude-0/s/147155282820/scratchpad/behavior_old_tie_rule
run() { out=$1; log=$2; shift 2; if [ ! -s "$out" ]; then python -u "$@" --out "$out" > $log 2>&1; fi; }
again() { out=$1; if [ -s "$out" ] && ! grep -q n_ties "$out"; then mv "$out" $OLD/; fi; run "$@"; }
again results/lm_behavior_coder3b_andor_randnames.json runs/lm_behavior_andor_rand.log src/lm_behavior.py --model $M --n 200 --depths 1,2 --naming random --gates AND,OR --threads 3
run results/lm_behavior_coder3b_andor_randnames_same.json runs/lm_behavior_andor_rand_same.log src/lm_behavior.py --model $M --n 200 --depths 1,2 --naming random --shots_naming random_same --gates AND,OR --threads 3
again "results/lm_behavior_coder3b_spec_AND,OR.json" runs/lm_behavior_andor.log src/lm_behavior.py --model $M --n 80 --depths 1,2,3,4 --naming seq --gates AND,OR --threads 3
again results/lm_behavior_coder3b_spec_XOR.json runs/lm_behavior_xor.log src/lm_behavior.py --model $M --n 80 --depths 1,2,3,4 --naming seq --gates XOR --threads 3
again results/lm_behavior_coder3b_spec_8.json runs/lm_behavior_spec_8.log src/lm_behavior.py --model $M --n 60 --shots 8 --depths 1,2,3 --naming seq --gates AND,OR,XOR --threads 3
again results/lm_behavior_coder3b_py_4.json runs/lm_behavior_py_4.log src/lm_behavior.py --model $M --n 60 --fmt py --depths 1,2,3 --naming seq --gates AND,OR,XOR --threads 3
again results/lm_behavior_coder3b_py_8.json runs/lm_behavior_py_8.log src/lm_behavior.py --model $M --n 60 --fmt py --shots 8 --depths 1,2,3 --naming seq --gates AND,OR,XOR --threads 3
again results/lm_behavior_coder3b_spec.json runs/lm_behavior_spec.log src/lm_behavior.py --model $M --n 60 --depths 1,2,3,4 --naming seq --gates AND,OR,XOR --threads 3
again results/lm_behavior_coder3b_mixed_randnames.json runs/lm_behavior_mixed_rand.log src/lm_behavior.py --model $M --n 300 --depths 1,2 --naming random --gates AND,OR,XOR --threads 3
echo finished > runs/lm_queue20.finished
