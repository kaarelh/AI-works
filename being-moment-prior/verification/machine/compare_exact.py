#!/usr/bin/env python3
"""compare_exact.py -- compare the referee's exact enumeration (refbf tree/flat)
with the output of the author's C program in `exact` mode, tally by tally.

usage: compare_exact.py REFEREE_FILE AUTHOR_FILE

Correspondence of the tallies:
    referee  halt N c            author  a N c        (world halts after N events)
    referee  silent N c          author  b N c        (silent loop after N events)
    referee  infinite c          author  inf c
    referee  needmore c          author  more c
    referee  G N g ma la mb      author  g N g la ma  (pointer on completed world of N:
                                                       halts after the end / loops / undecided)
The author's aL, bL, gL lines must repeat a, b, g for counts below 301.
"""
import sys


def read_ref(path):
    d = {"halt": {}, "silent": {}, "G": {}, "Gloop": {}, "Gmore": {}}
    for line in open(path):
        p = line.split()
        if p[0] == "total":
            d["total"] = int(p[1])
        elif p[0] == "infinite":
            d["inf"] = int(p[1])
        elif p[0] == "needmore":
            d["more"] = int(p[1])
        elif p[0] == "halt":
            d["halt"][int(p[1])] = int(p[2])
        elif p[0] == "silent":
            d["silent"][int(p[1])] = int(p[2])
        elif p[0] == "G":
            n = int(p[1])
            d["G"][n] = int(p[2])
            d["Gmore"][n] = int(p[4])
            d["Gloop"][n] = int(p[6])
    return d


def read_author(path):
    d = {"halt": {}, "silent": {}, "G": {}, "Gloop": {}, "Gmore": {}, "aL": {}, "bL": {}, "gL": {}}
    for line in open(path):
        p = line.split()
        k = p[0]
        if k == "samples":
            d["total"] = int(p[1])
        elif k in ("inf", "more", "cap", "over", "a_over", "b_over", "infL", "cap_count_lo"):
            d[k] = int(p[1])
        elif k == "a":
            d["halt"][int(p[1])] = int(p[2])
        elif k == "b":
            d["silent"][int(p[1])] = int(p[2])
        elif k == "g":
            n = int(p[1])
            d["G"][n] = int(p[2])
            d["Gloop"][n] = int(p[3])
            d["Gmore"][n] = int(p[4])
        elif k in ("aL", "bL", "gL"):
            d[k][int(p[1])] = int(p[2])
    return d


def cmpdict(name, x, y, bad):
    keys = sorted(set(x) | set(y))
    n = 0
    for k in keys:
        if x.get(k, 0) != y.get(k, 0):
            bad.append("%s[%d]: referee %d, author %d" % (name, k, x.get(k, 0), y.get(k, 0)))
        n += 1
    return n


def main():
    r = read_ref(sys.argv[1])
    a = read_author(sys.argv[2])
    bad = []
    ncmp = 0
    for k in ("total", "inf", "more"):
        ncmp += 1
        if r[k] != a[k]:
            bad.append("%s: referee %d, author %d" % (k, r[k], a[k]))
    for k in ("cap", "over", "a_over", "b_over"):
        ncmp += 1
        if a[k] != 0:
            bad.append("author %s = %d, expected 0" % (k, a[k]))
    ncmp += cmpdict("halt", r["halt"], a["halt"], bad)
    ncmp += cmpdict("silent", r["silent"], a["silent"], bad)
    for k in ("G", "Gloop", "Gmore"):
        ncmp += cmpdict(k, {n: v for n, v in r[k].items() if v}, {n: v for n, v in a[k].items() if v}, bad)
    # the author's restricted tallies in exact mode
    ncmp += cmpdict("aL-vs-a", {n: v for n, v in a["halt"].items() if n < 301}, a["aL"], bad)
    ncmp += cmpdict("bL-vs-b", {n: v for n, v in a["silent"].items() if n < 301}, a["bL"], bad)
    ncmp += cmpdict("gL-vs-g", {n: v for n, v in a["G"].items() if v}, a["gL"], bad)
    if a["infL"] != a["inf"]:
        bad.append("infL %d != inf %d" % (a["infL"], a["inf"]))
    tot = r["inf"] + r["more"] + sum(r["halt"].values()) + sum(r["silent"].values())
    print("%s vs %s: %d tallies compared, %d differ; referee world tallies sum to %d of %d tapes; max event count halt %d silent %d"
          % (sys.argv[1], sys.argv[2], ncmp, len(bad), tot, r["total"], max(r["halt"], default=-1), max(r["silent"], default=-1)))
    for b in bad[:40]:
        print("   DIFF", b)
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
