#!/bin/bash
# After big_queue16.sh: Phi-4 on the behaviour sample of the 7B and 14B rows (the same 50 pairs per depth).
cd /workspace/AI-works/single-pass-circuits
while [ ! -e runs/big_queue16.done ]; do sleep 10; done
while pgrep -f "^python -u src/" > /dev/null; do sleep 5; done
source /workspace/venv/bin/activate
export OPENBLAS_NUM_THREADS=1 MKL_NUM_THREADS=1 OMP_NUM_THREADS=4
GP=/workspace/gguf/phi-4-Q5_K_M.gguf
echo "start $(date +%T)"
out=results/lm_behavior_phi4_q5_mixed_n100.json
if [ ! -s "$out" ]; then python -u src/lm_behavior.py --model $GP --n 100 --depths 1,2,3,4 --naming seq --gates AND,OR,XOR --threads 4 --out $out > runs/lm_behavior_phi4_q5_mixed_n100.log 2>&1; echo "$out exit $? $(date +%T)"; fi
echo "done $(date +%T)"; echo done > runs/big_queue17.done
