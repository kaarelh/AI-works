#!/bin/bash
# full analysis of the trained small model, skipping steps whose output exists; usage: tiny_analysis2.sh <checkpoint> <tag>
cd /workspace/AI-works/single-pass-circuits
source /workspace/venv/bin/activate
export OMP_NUM_THREADS=2
CK=$1; TAG=$2
mkdir -p runs/$TAG
run() { out=$1; log=$2; shift 2; if [ ! -s "$out" ]; then python -u "$@" --out $out > $log 2>&1; fi; }
run results/${TAG}_behavior.json runs/$TAG/behavior.log src/exp_tiny.py behavior --ckpt $CK --n 2000
run results/${TAG}_trace.json runs/$TAG/trace.log src/exp_tiny.py trace --ckpt $CK --n 200
run results/${TAG}_sweep.json runs/$TAG/sweep.log src/exp_tiny.py sweep --ckpt $CK --n 400
run results/${TAG}_edge.json runs/$TAG/edge.log src/exp_tiny.py edge --ckpt $CK --n 400
run results/${TAG}_geometry.json runs/$TAG/geometry.log src/exp_tiny.py geometry --ckpt $CK --n 600
run results/${TAG}_readoff.json runs/$TAG/readoff.log src/exp_tiny.py readoff --ckpt $CK --n 300
run results/${TAG}_probe.json runs/$TAG/probe.log src/probe_tiny.py --ckpt $CK --n 1500
run results/${TAG}_attention.json runs/$TAG/attention.log src/exp_tiny.py attention --ckpt $CK --n 300
run results/${TAG}_das.json runs/$TAG/das.log src/exp_tiny.py das --ckpt $CK --n 400 --das_steps 200
for f in runs/snaps/tiny_L8_step*.pt; do
  st=$(basename $f .pt | sed 's/tiny_L8_step//')
  run results/${TAG}_dev_step$st.json runs/$TAG/dev_$st.log src/exp_tiny.py dev --ckpt $f --n 150 --n_dir 300
done
echo finished > runs/$TAG/finished
