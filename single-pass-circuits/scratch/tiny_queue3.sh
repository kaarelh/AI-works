#!/bin/bash
# small model: per-snapshot summaries with the held interventions, then a second training seed and its analysis
cd /workspace/AI-works/single-pass-circuits
source /workspace/venv/bin/activate
export OMP_NUM_THREADS=2
while pgrep -f "src/exp_tiny.py das" > /dev/null; do sleep 5; done
mkdir -p runs/tiny_L8
for f in runs/snaps/tiny_L8_step*.pt; do
  st=$(basename $f .pt | sed 's/tiny_L8_step//')
  if [ ! -s results/tiny_L8_dev2_step$st.json ]; then
    python -u src/exp_tiny.py dev2 --ckpt $f --out results/tiny_L8_dev2_step$st.json --n 200 --n_dir 400 > runs/tiny_L8/dev2_$st.log 2>&1
  fi
done
echo dev2 done > runs/tiny_L8/dev2.finished
python -u src/train_tiny.py --layers 8 --d 128 --steps 10000 --pre 20000 --ramp 3000 --named 4 --named_until 5000 --lookup_until 4000 \
  --threads 2 --seed 1 --out runs/tiny_L8_s1 > runs/tiny_L8_s1.log 2>&1
python - <<'PY'
import torch
ck = torch.load("runs/tiny_L8_s1.pt", map_location="cpu")
torch.save({"cfg": ck["cfg"], "model": ck["model"]}, "results/tiny_L8_s1.pt")
PY
mkdir -p runs/tiny_L8_s1
python -u src/checks.py tiny --ckpt results/tiny_L8_s1.pt --threads 2 > runs/tiny_L8_s1/checks.log 2>&1
python -u src/exp_tiny.py behavior --ckpt results/tiny_L8_s1.pt --out results/tiny_L8_s1_behavior.json --n 2000 > runs/tiny_L8_s1/behavior.log 2>&1
python -u src/exp_tiny.py routes --ckpt results/tiny_L8_s1.pt --out results/tiny_L8_s1_routes.json --n 400 > runs/tiny_L8_s1/routes.log 2>&1
python -u src/exp_tiny.py edge_readoff --ckpt results/tiny_L8_s1.pt --out results/tiny_L8_s1_edge_readoff.json --n 400 > runs/tiny_L8_s1/edge_readoff.log 2>&1
python -u src/exp_tiny.py sweep --ckpt results/tiny_L8_s1.pt --out results/tiny_L8_s1_sweep.json --n 400 > runs/tiny_L8_s1/sweep.log 2>&1
echo finished > runs/tiny_L8_s1/finished
