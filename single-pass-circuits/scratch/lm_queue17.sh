#!/bin/bash
# after lm_queue16.sh: the code checks again on both pretrained models, now with the read-back checks of the edits
cd /workspace/AI-works/single-pass-circuits
source /workspace/venv/bin/activate
export OMP_NUM_THREADS=2 HF_HOME=/workspace/hf-cache HF_HUB_OFFLINE=1
while [ ! -f runs/lm_queue16.finished ]; do sleep 10; done
python -u src/checks.py lm --model Qwen/Qwen2.5-Coder-3B-Instruct --threads 2 > runs/checks_lm_final_coder3b.log 2>&1
python -u src/checks.py lm --model microsoft/Phi-4-mini-instruct --threads 2 > runs/checks_lm_final_phi4.log 2>&1
echo finished > runs/lm_queue17.finished
