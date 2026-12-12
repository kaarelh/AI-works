#!/bin/bash
# lm_queue20.sh after lm_queue21.sh (only one 3B model fits in memory at a time)
cd /workspace/AI-works/single-pass-circuits
until [ -f runs/lm_queue21.finished ]; do sleep 30; done
bash scratch/lm_queue20.sh > runs/lm_queue20.log 2>&1
