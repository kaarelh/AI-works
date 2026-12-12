#!/bin/bash
# second seed of the small model: the remaining analyses, once training and the first analyses have finished
cd /workspace/AI-works/single-pass-circuits
source /workspace/venv/bin/activate
export OMP_NUM_THREADS=2
while [ ! -f runs/tiny_L8_s1/finished ]; do sleep 20; done
CK=results/tiny_L8_s1.pt; TAG=tiny_L8_s1
run() { out=$1; log=$2; shift 2; if [ ! -s "$out" ]; then python -u "$@" --out $out > $log 2>&1; fi; }
run results/${TAG}_node_edges.json runs/$TAG/node_edges.log src/exp_tiny.py node_edges --ckpt $CK --n 800
run results/${TAG}_probe.json runs/$TAG/probe.log src/probe_tiny.py --ckpt $CK --n 1500
run results/${TAG}_attention.json runs/$TAG/attention.log src/exp_tiny.py attention --ckpt $CK --n 300
run results/${TAG}_edge.json runs/$TAG/edge.log src/exp_tiny.py edge --ckpt $CK --n 400
echo finished > runs/$TAG/finished2
