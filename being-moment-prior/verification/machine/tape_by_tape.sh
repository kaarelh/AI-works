#!/bin/bash
# tape_by_tape.sh -- compare, tape by tape, the author's run() (through
# author_dump.c, which includes code/bfworld.c unchanged) with the referee's
# interpreter (refbf flatdump: every run from scratch, the completed-history
# pointer simulated directly for every N = 1..300).
# For every tape of L commands the line holds: the program, the class of the
# world run, its event count and the number of commands it read (for runs that
# halt or loop silently), and for N = 1..300 one letter for the completed-
# history pointer: G halted after an advance past the end, L looped after one,
# M undecided after one (needs more commands), . no advance past the end.
# usage: tape_by_tape.sh SCRATCH_DIR L [L ...]     (needs ./refbf and ./author_dump)
set -e
S=$1; shift
for L in "$@"; do
  OMP_NUM_THREADS=1 ./author_dump $L 300 > $S/author_dump_L$L.txt
  ./refbf flatdump $L 300 | python3 -c "
import sys
for line in sys.stdin:
    head, tail = line.rstrip('\n').split('|')
    p = head.split()
    if p[1] in ('Infinite', 'NeedMore'):
        head = '%s %s - need - ' % (p[0], p[1])
    print(head + '|' + tail.translate(str.maketrans('hml', '...')))
" > $S/ref_dump_L$L.txt
  if cmp -s $S/author_dump_L$L.txt $S/ref_dump_L$L.txt; then
    echo "L=$L: tape-by-tape identical ($(wc -l < $S/ref_dump_L$L.txt) tapes; world outcome, event count, commands read, pointer outcome for N=1..300)"
  else
    echo "L=$L: DIFFERENCES"; diff $S/author_dump_L$L.txt $S/ref_dump_L$L.txt | head -6
  fi
  rm -f $S/author_dump_L$L.txt $S/ref_dump_L$L.txt
done
