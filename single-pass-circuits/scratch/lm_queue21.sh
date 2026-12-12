#!/bin/bash
# waits for lm_queue19.sh, then runs lm_queue21_body.sh (kept separate so the body can still be edited while this waits)
cd /workspace/AI-works/single-pass-circuits
until [ -f runs/lm_queue19.finished ]; do sleep 30; done
bash scratch/lm_queue21_body.sh > runs/lm_queue21.log 2>&1
