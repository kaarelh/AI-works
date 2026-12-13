#!/bin/bash
# After queue 14.  14B: the size of the change of the answer that any edit brings (rounding of activations in
# llama.cpp), then edits of the three variables of three-level chains.
cd /workspace/AI-works/single-pass-circuits
source /workspace/venv/bin/activate
export OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=4 MKL_NUM_THREADS=1
G14=/workspace/gguf/Qwen2.5-Coder-14B-Instruct-Q5_K_M.gguf
while [ ! -f runs/big_queue14.done ]; do sleep 20; done
while pgrep -f "python -u src/" > /dev/null; do sleep 10; done
echo "start $(date -u +%H:%M:%S)"
python -u src/lm_noise_floor.py --model $G14 --threads 4 --out results/lm_noise_floor_coder14b_q5.json > runs/lm_noise_floor_coder14b_q5.log 2>&1
echo "noise floor exit $? $(date -u +%H:%M:%S)"
python -u src/lm_depth3_chain.py --do edit --model $G14 --acts runs/acts/coder14b_q5_depth3 --stride 7 --threads 4 \
  --conds "v1@g1_arg2+g1_nl+v1_use:26,rand:v1@g1_arg2+g1_nl+v1_use:26,v2@g2_arg2+g2_nl+v2_use:28,rand:v2@g2_arg2+g2_nl+v2_use:28,out@ans_word+ans_colon:30-36,rand:out@ans_word+ans_colon:30-36" \
  --out results/lm_depth3_edit_coder14b_q5.json > runs/lm_depth3_edit_coder14b_q5.log 2>&1
echo "three-level edits exit $? $(date -u +%H:%M:%S)"
touch runs/big_queue15.done
