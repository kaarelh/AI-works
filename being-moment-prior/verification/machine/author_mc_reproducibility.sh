#!/bin/bash
# author_mc_reproducibility.sh -- is the author's Monte Carlo reproducible from its seed?
# Runs ./bfworld_author (code/bfworld.c compiled unchanged) three times with the same
# seed on two threads, and twice on one thread, and compares the output files.
# usage: author_mc_reproducibility.sh SCRATCH_DIR
S=$1
for i in 1 2 3; do OMP_NUM_THREADS=2 ./bfworld_author mc 1000000 20261206 9 $S/rep_$i.txt; done
for i in 2 3; do
  if cmp -s $S/rep_1.txt $S/rep_$i.txt; then echo "two threads: run 1 == run $i"
  else echo "two threads, same seed: run 1 != run $i ($(diff $S/rep_1.txt $S/rep_$i.txt | grep -c '^<') lines differ)"; fi
done
for i in 1 2; do OMP_NUM_THREADS=1 ./bfworld_author mc 1000000 20261206 9 $S/rep1t_$i.txt; done
cmp -s $S/rep1t_1.txt $S/rep1t_2.txt && echo "one thread, same seed: the two runs are identical"
rm -f $S/rep_?.txt $S/rep1t_?.txt
