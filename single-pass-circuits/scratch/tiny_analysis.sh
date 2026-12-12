#!/bin/bash
# full analysis of the trained small model; usage: tiny_analysis.sh <checkpoint> <tag>
cd /workspace/AI-works/single-pass-circuits
source /workspace/venv/bin/activate
export OMP_NUM_THREADS=2
CK=$1; TAG=$2
mkdir -p runs/$TAG
python -u src/checks.py tiny --ckpt $CK --threads 2 > runs/$TAG/checks.log 2>&1
python -u src/exp_tiny.py behavior --ckpt $CK --out results/${TAG}_behavior.json --n 2000 > runs/$TAG/behavior.log 2>&1
python -u src/exp_tiny.py trace --ckpt $CK --out results/${TAG}_trace.json --n 200 > runs/$TAG/trace.log 2>&1
python -u src/exp_tiny.py sweep --ckpt $CK --out results/${TAG}_sweep.json --n 400 > runs/$TAG/sweep.log 2>&1
python -u src/exp_tiny.py edge --ckpt $CK --out results/${TAG}_edge.json --n 400 > runs/$TAG/edge.log 2>&1
python -u src/exp_tiny.py geometry --ckpt $CK --out results/${TAG}_geometry.json --n 600 > runs/$TAG/geometry.log 2>&1
python -u src/exp_tiny.py readoff --ckpt $CK --out results/${TAG}_readoff.json --n 300 > runs/$TAG/readoff.log 2>&1
python -u src/probe_tiny.py --ckpt $CK --n 1500 --out results/${TAG}_probe.json > runs/$TAG/probe.log 2>&1
python -u src/exp_tiny.py attention --ckpt $CK --out results/${TAG}_attention.json --n 300 > runs/$TAG/attention.log 2>&1
python -u src/exp_tiny.py das --ckpt $CK --out results/${TAG}_das.json --n 400 --das_steps 200 > runs/$TAG/das.log 2>&1
for f in runs/snaps/tiny_L8_step*.pt; do
  st=$(basename $f .pt | sed 's/tiny_L8_step//')
  python -u src/exp_tiny.py dev --ckpt $f --out results/${TAG}_dev_step$st.json --n 150 --n_dir 300 > runs/$TAG/dev_$st.log 2>&1
done
echo finished > runs/$TAG/finished
