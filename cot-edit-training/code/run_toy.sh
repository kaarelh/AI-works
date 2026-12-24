#!/bin/sh
# Experiment 2. Usage: run_toy.sh OUTDIR SEED...   One process per seed; arms already saved are skipped.
out=$1; shift
arms=none,answer,claims_nocue,claims,check,answer+check,claims_nocue+check,claims+check,claims+check@0.1,claims+check@0.03,claims@0.1,claims+check@0.3
for s in "$@"; do python toy.py $s $out $arms >> $out/log-$s.txt 2>&1 & done
wait
