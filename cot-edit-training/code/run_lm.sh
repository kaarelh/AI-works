#!/bin/sh
# Experiment 1. Usage: [ARMS="claims answer"] run_lm.sh OUTDIR SEED...   Skips anything already done, so it can be restarted.
export FP32=1
# MODEL is a folder with the Qwen3-0.6B weights; without it they come from Hugging Face.
out=$1; shift
step() { [ -s "$1" ] || { shift; "$@" >> "$out/log.txt" 2>&1; }; }
for s in "$@"; do
  step $out/stage1-$s.pt python train.py stage1 $s $out 720
  step $out/stage1-$s.gen.json python evaluate.py stage1 $s $out
  for a in ${ARMS:-claims clean answer change correct claims_hint clean_hint answer_hint mix mix_hint}; do
    step $out/$a-$s.pt python train.py $a $s $out 320
    step $out/$a-$s.gen.json python evaluate.py $a $s $out
  done
done
