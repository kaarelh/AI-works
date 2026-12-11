"""The Bayesian predictor with the fixed-size prior, and the drift chain that samples it.

counts_by_function is the dynamic programme of malign-prior-toy/code/circuit_count.py
(same model, same encoding), repeated here so that this folder runs on its own.

The drift chain (note, Proposition 4) lives on the circuits of a fixed size s: pick a
gate position uniformly, replace the gate by a uniformly drawn one, accept if the
number of errors on the data does not rise.  Started on a fitting circuit it never
leaves the fitting set F, and on F its transition matrix is symmetric.  `DriftChain`
iterates the exact distribution of the chain on F (no sampling).
"""
from collections import defaultdict
from fractions import Fraction

import numpy as np

from growth import full_mask, gate, input_tables


def counts_by_function(k, smax):
    """List over s = 1..smax of dict {truth table: number of size-s circuits computing it}."""
    mask = full_mask(k)
    states = {tuple(sorted(input_tables(k))): 1}
    out = []
    for s in range(1, smax + 1):
        last = s == smax
        pair = defaultdict(int)
        nxt = None if last else defaultdict(int)
        for S, cnt in states.items():
            mult = defaultdict(int)
            for f in S:
                mult[f] += 1
            items = list(mult.items())
            for fa, ma in items:
                for fb, mb in items:
                    w = cnt * ma * mb
                    pair[(fa, fb)] += w
                    if not last:
                        for tt in range(16):
                            h = gate(tt, fa, fb, mask)
                            nxt[tuple(sorted(S + (h,)))] += w
        fc = defaultdict(int)
        for (fa, fb), w in pair.items():
            for tt in range(16):
                fc[gate(tt, fa, fb, mask)] += w
        out.append(dict(fc))
        states = nxt
    return out


def posterior_share(counts, target, dmask, pred):
    """Under mu_s: Fraction of the fitting circuits whose function satisfies pred."""
    tot = num = 0
    for f, c in counts.items():
        if (f ^ target) & dmask == 0:
            tot += c
            if pred(f):
                num += c
    return (Fraction(num, tot) if tot else None), num, tot


def enumerate_fitting(k, s, target, dmask):
    """All circuits of size s that fit the data, as (codes, tables).

    codes is an int array of shape (|F|, s): the gate at position i is coded as
    tt + 16 * (a * n_i + b) with n_i = k + i the number of earlier wires; tables is
    the list of truth tables of the fitting circuits."""
    mask = full_mask(k)
    ins = input_tables(k)
    codes, tables = [], []

    def rec(i, wires, code):
        n = len(wires)
        for a in range(n):
            fa = wires[a]
            for b in range(n):
                fb = wires[b]
                for tt in range(16):
                    h = gate(tt, fa, fb, mask)
                    c = tt + 16 * (a * n + b)
                    if i == s - 1:
                        if (h ^ target) & dmask == 0:
                            codes.append(code + (c,))
                            tables.append(h)
                    else:
                        wires.append(h)
                        rec(i + 1, wires, code + (c,))
                        wires.pop()

    rec(0, list(ins), ())
    return np.array(codes, dtype=np.int64), tables


class DriftChain:
    """Exact distribution of the zero-temperature drift chain on the fitting set."""

    def __init__(self, k, s, target, dmask):
        self.k, self.s = k, s
        self.codes, self.tables = enumerate_fitting(k, s, target, dmask)
        F = len(self.tables)
        self.F = F
        self.group = []       # for each position i: group index of each state (all gates but i)
        self.gsize = []
        self.p = []
        for i in range(s):
            rest = np.delete(self.codes, i, axis=1)
            _, inv, cnt = np.unique(rest, axis=0, return_inverse=True, return_counts=True)
            inv = inv.reshape(-1)
            self.group.append(inv)
            self.gsize.append(cnt[inv].astype(np.float64))
            self.p.append(1.0 / (16 * (k + i) ** 2))

    def index_of(self, circuit_codes):
        m = np.all(self.codes == np.array(circuit_codes, dtype=np.int64), axis=1)
        (idx,) = np.nonzero(m)
        assert len(idx) == 1, "start circuit does not fit the data"
        return int(idx[0])

    def step(self, pi):
        out = np.zeros_like(pi)
        for i in range(self.s):
            inv, p = self.group[i], self.p[i]
            mass = np.bincount(inv, weights=pi)
            out += (p * mass[inv] + pi * (1.0 - p * self.gsize[i])) / self.s
        return out

    def components(self):
        """Number of communicating classes of F under single-gate replacement, and the
        class label of each state (union-find over the groups)."""
        parent = np.arange(self.F)

        def find(x):
            while parent[x] != x:
                parent[x] = parent[parent[x]]
                x = parent[x]
            return x

        for i in range(self.s):
            inv = self.group[i]
            first = {}
            for x in range(self.F):
                g = int(inv[x])
                if g in first:
                    ra, rb = find(first[g]), find(x)
                    if ra != rb:
                        parent[ra] = rb
                else:
                    first[g] = x
        labels = np.array([find(x) for x in range(self.F)])
        return len(set(labels.tolist())), labels


def code_of(k, gates):
    """Codes of a list of gates (tt, a, b) in the encoding of enumerate_fitting."""
    return tuple(tt + 16 * (a * (k + i) + b) for i, (tt, a, b) in enumerate(gates))
