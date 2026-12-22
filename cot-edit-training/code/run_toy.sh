#!/bin/sh
# Experiment 2. Usage: run_toy.sh OUTDIR SEED...   One core; arms already saved are skipped.
out=$1; shift
for s in "$@"; do python toy.py $s $out >> $out/log.txt 2>&1; done
