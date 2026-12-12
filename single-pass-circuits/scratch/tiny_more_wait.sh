#!/bin/bash
# after tiny_extras.sh for a small-model run: the two remaining analyses that run_all.sh lists for every seed
# usage: bash scratch/tiny_more_wait.sh tiny_L8_s2
cd /workspace/AI-works/single-pass-circuits
source /workspace/venv/bin/activate
export OMP_NUM_THREADS=1
TAG=$1; CK=results/$TAG.pt
until [ -f runs/$TAG/extras.finished ]; do sleep 20; done
run() { out=$1; log=$2; shift 2; if [ ! -s "$out" ]; then python -u "$@" --threads 1 --out $out > $log 2>&1; fi; }
run results/${TAG}_edge.json runs/$TAG/edge.log src/exp_tiny.py edge --ckpt $CK --n 400
run results/${TAG}_sweep.json runs/$TAG/sweep.log src/exp_tiny.py sweep --ckpt $CK --n 400
echo finished > runs/$TAG/more.finished
