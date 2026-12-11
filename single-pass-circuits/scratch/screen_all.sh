#!/bin/bash
source /workspace/venv/bin/activate
export OMP_NUM_THREADS=2 MKL_NUM_THREADS=2 HF_HOME=/workspace/hf-cache HF_HUB_ENABLE_HF_TRANSFER=1
cd /workspace/AI-works/single-pass-circuits
for m in "$@"; do
  echo "=== $m" >> scratch/screen.log
  python scratch/screen.py "$m" 60 3 seq 2>&1 | grep -v -E "Warning|warn|Loading|^$" | tail -8 >> scratch/screen.log
done
echo "=== done" >> scratch/screen.log
