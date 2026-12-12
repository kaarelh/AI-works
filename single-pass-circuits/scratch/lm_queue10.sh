#!/bin/bash
# after lm_queue9.sh: geometry of the answer-token directions (same prompts as the steering run)
cd /workspace/AI-works/single-pass-circuits
source /workspace/venv/bin/activate
export OMP_NUM_THREADS=2 HF_HOME=/workspace/hf-cache HF_HUB_OFFLINE=1
while [ ! -f runs/lm_queue9.finished ]; do sleep 20; done
python -u src/lm_ans.py --model Qwen/Qwen2.5-Coder-3B-Instruct --n 160 --n_test 80 --gates AND,OR --naming seq --do geom --threads 2 \
  --out results/lm_ans_coder3b_andor_geom.json > runs/lm_ans_geom.log 2>&1
echo finished > runs/lm_queue10.finished
