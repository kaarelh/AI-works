#!/usr/bin/env python3
"""compare_exact_big.py -- the larger variant (16 cells modulo 256): compare the
referee's exact enumeration (refbf_big tree, with the author's step caps) with
the output of the author's C program in `exact` mode, tally by tally.

usage: compare_exact_big.py REFEREE_FILE AUTHOR_FILE

As compare_exact.py, with two additions: the world runs stopped at the step cap
(referee `capped`, author `cap`), and the pointer runs stopped at the step cap,
which the author's program counts together with those that need more commands
(author's third number of a `g` line = referee needmore_after + capped_after).
"""
import sys

import compare_exact as ce


def main():
    r = ce.read_ref(sys.argv[1])
    r["cap"] = 0
    r["Gcap"] = {}
    for line in open(sys.argv[1]):
        p = line.split()
        if p[0] == "capped":
            r["cap"] = int(p[1])
        elif p[0] == "G" and len(p) > 10:
            r["Gcap"][int(p[1])] = int(p[10])
    a = ce.read_author(sys.argv[2])
    bad = []
    ncmp = 0
    for k in ("total", "inf", "more", "cap"):
        ncmp += 1
        if r[k] != a[k]:
            bad.append("%s: referee %d, author %d" % (k, r[k], a[k]))
    ncmp += ce.cmpdict("halt", r["halt"], a["halt"], bad)
    ncmp += ce.cmpdict("silent", r["silent"], a["silent"], bad)
    und = {n: r["Gmore"].get(n, 0) + r["Gcap"].get(n, 0) for n in set(r["Gmore"]) | set(r["Gcap"])}
    for k, x in (("G", r["G"]), ("Gloop", r["Gloop"]), ("Gundecided", und)):
        y = a["Gmore"] if k == "Gundecided" else a[k]
        ncmp += ce.cmpdict(k, {n: v for n, v in x.items() if v}, {n: v for n, v in y.items() if v}, bad)
    tot = r["inf"] + r["more"] + r["cap"] + sum(r["halt"].values()) + sum(r["silent"].values())
    print("%s vs %s: %d tallies compared, %d differ; referee world tallies sum to %d of %d tapes; capped world runs %d; capped pointer runs at N=1: %d, at N=300: %d"
          % (sys.argv[1], sys.argv[2], ncmp, len(bad), tot, r["total"], r["cap"], r["Gcap"].get(1, 0), r["Gcap"].get(300, 0)))
    for b in bad[:30]:
        print("   DIFF", b)
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
