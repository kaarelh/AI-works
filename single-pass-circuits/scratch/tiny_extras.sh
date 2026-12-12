#!/bin/bash
# small model: the analyses added after the first referee report, for one checkpoint tag (results/<tag>.pt)
# usage: bash scratch/tiny_extras.sh tiny_L8_s1
cd /workspace/AI-works/single-pass-circuits
source /workspace/venv/bin/activate
export OMP_NUM_THREADS=1
TAG=$1; CK=results/$TAG.pt
mkdir -p runs/$TAG
run() { out=$1; log=$2; shift 2; if [ ! -s "$out" ]; then python -u "$@" --threads 1 --out $out > $log 2>&1; fi; }
# accuracy by depth, with the guess baselines (rerun if the stored file predates them)
if ! grep -q "guess|gate_word" results/${TAG}_behavior.json 2>/dev/null; then rm -f results/${TAG}_behavior.json; fi
run results/${TAG}_behavior.json runs/$TAG/behavior.log src/exp_tiny.py behavior --ckpt $CK --n 2000
run results/${TAG}_named.json runs/$TAG/named.log src/exp_tiny.py named --ckpt $CK --n 1000
run results/${TAG}_role_routes.json runs/$TAG/role_routes.log src/exp_tiny.py role_routes --ckpt $CK --n 400
run results/${TAG}_routes_big.json runs/$TAG/routes_big.log src/exp_tiny.py routes --ckpt $CK --n 2000 --l0s 3
run results/${TAG}_query_vars.json runs/$TAG/query_vars.log src/exp_tiny.py query_vars --ckpt $CK --n 300 --n_dir 600
run results/${TAG}_trace.json runs/$TAG/trace.log src/exp_tiny.py trace --ckpt $CK --n 200
if [ "$TAG" != "tiny_L8" ]; then
  # 400 circuits (800 variables), as for the first seed
  if [ ! -f runs/$TAG/node_edges_n400.done ]; then
    python -u src/exp_tiny.py node_edges --ckpt $CK --n 400 --threads 1 --out results/${TAG}_node_edges.json > runs/$TAG/node_edges.log 2>&1 && touch runs/$TAG/node_edges_n400.done
  fi
  run results/${TAG}_edge_readoff.json runs/$TAG/edge_readoff.log src/exp_tiny.py edge_readoff --ckpt $CK --n 400
  run results/${TAG}_routes.json runs/$TAG/routes.log src/exp_tiny.py routes --ckpt $CK --n 400
fi
echo finished > runs/$TAG/extras.finished
