#!/bin/bash
# small model, control: the same training with the named queries restricted to input lines (no supervision of
# "the value of a gate at a token that names it"), then the route and use-site analyses
cd /workspace/AI-works/single-pass-circuits
source /workspace/venv/bin/activate
TAG=tiny_L8_inq; CK=results/$TAG.pt
mkdir -p runs/$TAG
export OMP_NUM_THREADS=2
if [ ! -s $CK ]; then
python -u src/train_tiny.py --layers 8 --d 128 --steps 10000 --pre 20000 --ramp 3000 --named 4 --named_until 5000 --lookup_until 4000 \
  --threads 2 --seed 0 --named_inputs_only 1 --out runs/$TAG > runs/$TAG.log 2>&1
python -c "import torch; ck = torch.load('runs/$TAG.pt', map_location='cpu'); torch.save({'cfg': ck['cfg'], 'model': ck['model']}, '$CK')"
fi
run() { out=$1; log=$2; shift 2; if [ ! -s "$out" ]; then python -u "$@" --out $out > $log 2>&1; fi; }
python -u src/checks.py tiny --ckpt $CK --threads 1 > runs/$TAG/checks.log 2>&1
run results/${TAG}_behavior.json runs/$TAG/behavior.log src/exp_tiny.py behavior --ckpt $CK --n 2000 --threads 1
run results/${TAG}_role_routes.json runs/$TAG/role_routes.log src/exp_tiny.py role_routes --ckpt $CK --n 400 --threads 1
run results/${TAG}_routes.json runs/$TAG/routes.log src/exp_tiny.py routes --ckpt $CK --n 400 --l0s 3 --threads 1
run results/${TAG}_edge_readoff.json runs/$TAG/edge_readoff.log src/exp_tiny.py edge_readoff --ckpt $CK --n 400 --threads 1
echo finished > runs/$TAG/finished
