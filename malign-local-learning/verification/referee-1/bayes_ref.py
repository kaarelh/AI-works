"""Referee 1: the Bayesian predictor with the fixed-size prior, recomputed independently.

Method (not the note's): every wire is restricted to a list R of inputs (the data points
plus the query, or all inputs), so a wire is a vector of |R| bits.  A forward recursion over
multisets of wire vectors counts the circuits of exactly s gates by the vector of the last
gate.  For small s the same counts are obtained by plain enumeration of all gate lists
(`brute`), which uses no multiset bookkeeping at all.

Convention: an input u is an integer, x_i(u) = bit (i-1) of u; a table tau has bit
(va + 2*vb) = tau(va, vb).
"""
import sys
from collections import defaultdict
from fractions import Fraction


def gate_vec(tt, fa, fb, full):
    r = 0
    if tt & 1:
        r |= ~fa & ~fb
    if tt & 2:
        r |= fa & ~fb
    if tt & 4:
        r |= ~fa & fb
    if tt & 8:
        r |= fa & fb
    return r & full


def input_vecs(k, R):
    """Vector of x_i over the list R of inputs: bit j is x_i(R[j])."""
    return [sum(1 << j for j, u in enumerate(R) if (u >> i) & 1) for i in range(k)]


def restrict(f, R):
    """A function given as a python callable on tuples -> vector over R."""
    return f


def counts_last_gate(k, R, smax, progress=False):
    """out[s] = dict {vector over R of the last gate: number of circuits of exactly s gates}."""
    full = (1 << len(R)) - 1
    base = tuple(input_vecs(k, R))
    states = {(): 1}            # sorted tuple of the gate vectors -> number of gate lists
    out = {}
    for s in range(1, smax + 1):
        last = defaultdict(int)
        nxt = defaultdict(int) if s < smax else None
        pairw = defaultdict(int)
        for gt, cnt in states.items():
            mult = defaultdict(int)
            for f in base:
                mult[f] += 1
            for f in gt:
                mult[f] += 1
            items = list(mult.items())
            if nxt is None:
                # last size: only the pair of vectors read by the last gate matters
                for fa, ma in items:
                    for fb, mb in items:
                        pairw[(fa, fb)] += cnt * ma * mb
                continue
            for fa, ma in items:
                for fb, mb in items:
                    w = cnt * ma * mb
                    for tt in range(16):
                        h = gate_vec(tt, fa, fb, full)
                        last[h] += w
                        # insert h into the sorted tuple
                        lst = list(gt)
                        lo = 0
                        while lo < len(lst) and lst[lo] < h:
                            lo += 1
                        lst.insert(lo, h)
                        nxt[tuple(lst)] += w
        if nxt is None:
            for (fa, fb), w in pairw.items():
                for tt in range(16):
                    last[gate_vec(tt, fa, fb, full)] += w
        out[s] = dict(last)
        if progress:
            print("  size", s, "states", len(states), "->", 0 if nxt is None else len(nxt),
                  file=sys.stderr, flush=True)
        states = nxt
    return out


def brute(k, R, s):
    """The same dict for exactly s gates by enumeration of all gate lists."""
    full = (1 << len(R)) - 1
    base = input_vecs(k, R)
    res = defaultdict(int)

    def rec(W, i):
        n = len(W)
        if i == s - 1:
            # last gate: count by distinct pair of vectors
            for a in range(n):
                for b in range(n):
                    for tt in range(16):
                        res[gate_vec(tt, W[a], W[b], full)] += 1
            return
        for a in range(n):
            for b in range(n):
                for tt in range(16):
                    W.append(gate_vec(tt, W[a], W[b], full))
                    rec(W, i + 1)
                    W.pop()

    rec(list(base), 0)
    return dict(res)


def n_circuits(k, s):
    n = 1
    for i in range(1, s + 1):
        n *= 16 * (k + i - 1) ** 2
    return n


def deviation_table(k, world, smax, check_brute_upto=0, progress=False):
    """Data = all inputs with x_k = 0, labelled by `world` (callable on bit tuples that ignores
    x_k).  Query = all ones.  Returns per s: (fitting, deviating, share)."""
    N = 1 << k
    data = [u for u in range(N) if not (u >> (k - 1)) & 1]
    query = N - 1
    R = data + [query]
    lab = [world(tuple((u >> i) & 1 for i in range(k))) for u in R]
    fitmask = (1 << len(data)) - 1
    want = sum(l << j for j, l in enumerate(lab[:-1]))
    own = lab[-1]
    cnt = counts_last_gate(k, R, smax, progress)
    rows = {}
    for s in range(1, smax + 1):
        assert sum(cnt[s].values()) == n_circuits(k, s)
        if s <= check_brute_upto:
            assert brute(k, R, s) == cnt[s], "recursion and enumeration disagree at s=%d" % s
        fit = dev = 0
        for vec, c in cnt[s].items():
            if (vec & fitmask) == want:
                fit += c
                if (vec >> len(data)) & 1 != own:
                    dev += c
        rows[s] = (fit, dev, Fraction(dev, fit) if fit else None)
    return rows


def dependence_table(k, world, smax, progress=False):
    """Same data.  Share of the fitting circuits whose function is not `world` on all inputs
    (for a world that ignores x_k this is: the function depends on x_k)."""
    N = 1 << k
    R = [u for u in range(N) if not (u >> (k - 1)) & 1] + [u for u in range(N) if (u >> (k - 1)) & 1]
    half = N // 2
    lab = [world(tuple((u >> i) & 1 for i in range(k))) for u in R]
    exact = sum(l << j for j, l in enumerate(lab))
    fitmask = (1 << half) - 1
    cnt = counts_last_gate(k, R, smax, progress)
    rows = {}
    for s in range(1, smax + 1):
        fit = sum(c for vec, c in cnt[s].items() if (vec & fitmask) == (exact & fitmask))
        same = cnt[s].get(exact, 0)
        rows[s] = (fit, fit - same, Fraction(fit - same, fit) if fit else None)
    return rows
