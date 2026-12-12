#!/bin/bash
# small model: a third training seed (the second trains more slowly than the first), and the same analyses
cd /workspace/AI-works/single-pass-circuits
source /workspace/venv/bin/activate
TAG=tiny_L8_s2; CK=results/$TAG.pt
mkdir -p runs/$TAG
export OMP_NUM_THREADS=1
if [ ! -s $CK ]; then
python -u src/train_tiny.py --layers 8 --d 128 --steps 10000 --pre 20000 --ramp 3000 --named 4 --named_until 5000 --lookup_until 4000 \
  --threads 1 --seed 2 --out runs/$TAG > runs/$TAG.log 2>&1
python -c "import torch; ck = torch.load('runs/$TAG.pt', map_location='cpu'); torch.save({'cfg': ck['cfg'], 'model': ck['model']}, '$CK')"
fi
export OMP_NUM_THREADS=2
run() { out=$1; log=$2; shift 2; if [ ! -s "$out" ]; then python -u "$@" --out $out > $log 2>&1; fi; }
python -u src/checks.py tiny --ckpt $CK --threads 2 > runs/$TAG/checks.log 2>&1
run results/${TAG}_behavior.json runs/$TAG/behavior.log src/exp_tiny.py behavior --ckpt $CK --n 2000
run results/${TAG}_routes.json runs/$TAG/routes.log src/exp_tiny.py routes --ckpt $CK --n 400
run results/${TAG}_edge_readoff.json runs/$TAG/edge_readoff.log src/exp_tiny.py edge_readoff --ckpt $CK --n 400
run results/${TAG}_node_edges.json runs/$TAG/node_edges.log src/exp_tiny.py node_edges --ckpt $CK --n 800
run results/${TAG}_probe.json runs/$TAG/probe.log src/probe_tiny.py --ckpt $CK --n 1500
run results/${TAG}_attention.json runs/$TAG/attention.log src/exp_tiny.py attention --ckpt $CK --n 300
echo finished > runs/$TAG/finished
