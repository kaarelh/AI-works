"""Referee 1: exhaustive enumeration of the admissible blocks of one stage, grouped by the
functions of the block's non-last gates, with the checks of Lemma 1, Lemma 2 and Theorem 1.

The grouping is only a memo.  For a block (g_1, ..., g_m) the set of last gates g_m that
make it improving depends on (g_1, ..., g_{m-1}) only through the functions t_1, ..., t_{m-1}
they compute.  A *group* is (Rs, ts, C): Rs[i] is the list of ALL gates (tau, a, b) over the
wires before position i that compute t_i given t_1..t_{i-1}; C is the list of ALL last gates
that are improving.  The admissible blocks are exactly the union over groups of
Rs[0] x ... x Rs[m-2] x C.  `crosscheck` compares this with the plain brute force of rg.py.
"""
import itertools
import random
from fractions import Fraction

from rg import ALL16, UNATE14, Toy, tau_val, is_unate


def gates_by_table(T, W, tables):
    d = {}
    n = len(W)
    for a in range(n):
        ta = W[a]
        for b in range(n):
            tb = W[b]
            for tt in tables:
                d.setdefault(T.g(tt, ta, tb), []).append((tt, a, b))
    return d


class Exists:
    """Is there an improving gate over a list of wires?  Memo on the set of data-restricted
    functions, and on pairs of them."""

    def __init__(self, T, L, tables):
        self.T, self.L, self.tables = T, L, tables
        self.pair = {}
        self.sets = {}

    def pair_best(self, fa, fb):
        key = (fa, fb)
        v = self.pair.get(key)
        if v is None:
            T = self.T
            v = min(T.err(T.g(tt, fa, fb)) for tt in self.tables)
            self.pair[key] = v
        return v

    def __call__(self, Wc):
        m = self.T.dmask
        S = frozenset(t & m for t in Wc)
        v = self.sets.get(S)
        if v is None:
            v = any(self.pair_best(x, y) < self.L for x in S for y in S)
            self.sets[S] = v
        return v


def grouped_admissible(T, W, L, leap, tables=ALL16):
    """(m, groups) for the least m <= leap with an improving block; (0, []) if none."""
    W = list(W)
    C = T.improving_last(W, L, tables)
    if C:
        return 1, [((), (), C)]
    if leap < 2:
        return 0, []
    ex = Exists(T, L, tables)
    by1 = gates_by_table(T, W, tables)
    groups = []
    for t1, R1 in by1.items():
        W1 = W + [t1]
        if ex(W1):
            C = T.improving_last(W1, L, tables)
            assert C
            groups.append(((R1,), (t1,), C))
    if groups:
        return 2, groups
    if leap < 3:
        return 0, []
    for t1, R1 in by1.items():
        W1 = W + [t1]
        by2 = gates_by_table(T, W1, tables)
        for t2, R2 in by2.items():
            W2 = W1 + [t2]
            if ex(W2):
                C = T.improving_last(W2, L, tables)
                assert C
                groups.append(((R1, R2), (t1, t2), C))
    if groups:
        return 3, groups
    assert leap <= 3, "leap > 3 not implemented"
    return 0, []


def count_blocks(groups):
    tot = 0
    for Rs, ts, C in groups:
        c = len(C)
        for R in Rs:
            c *= len(R)
        tot += c
    return tot


def expand(groups):
    out = []
    for Rs, ts, C in groups:
        for combo in itertools.product(*Rs, C):
            out.append(tuple(combo))
    return out


def sample_block(groups, rng):
    ws = []
    for Rs, ts, C in groups:
        c = len(C)
        for R in Rs:
            c *= len(R)
        ws.append(c)
    r = rng.randrange(sum(ws))
    for (Rs, ts, C), w in zip(groups, ws):
        if r < w:
            return tuple(rng.choice(R) for R in Rs) + (rng.choice(C),)
        r -= w
    raise AssertionError


def crosscheck(T, W, L, leap, tables=ALL16):
    m1, bl = T.admissible(W, L, leap, tables)
    m2, groups = grouped_admissible(T, W, L, leap, tables)
    assert m1 == m2, (m1, m2)
    a, b = sorted(bl), sorted(expand(groups))
    assert a == b, (len(a), len(b))
    return m1, len(a)


# ---------------------------------------------------------------------------------------
def substitutes(T, wires):
    """Functions that on I are a constant or repeat one of `wires`, one per behaviour on I."""
    out = {}
    for psi in [0, T.FULL] + [t for w in wires for t in (w, w ^ T.FULL)]:
        out.setdefault(psi & T.dmask, psi)
    return list(out.values())


def check_stage(T, W, L, m, groups, tables, viol, cache=None):
    """Lemma 1 (a), (b), (c) and Lemma 2 (i)-(iii) for EVERY admissible block of the stage.
    Appends violations to `viol`.  Returns the number of admissible blocks."""
    W = list(W)
    n = len(W)
    gcache = {}

    def chk(prefix_tabs, gate):
        key = (prefix_tabs, gate)
        if key not in gcache:
            gcache[key] = T.check_gate(W + list(prefix_tabs), gate)
        return gcache[key]

    for Rs, ts, C in groups:
        # gate-level checks: Lemma 1(a), Lemma 2
        for lvl, R in enumerate(Rs):
            for gte in R:
                v = chk(ts[:lvl], gte)
                if v:
                    viol.append(("gate", lvl, gte, v))
        for gte in C:
            v = chk(ts, gte)
            if v:
                viol.append(("gate", m - 1, gte, v))
        # (b): every gate of the block is the last gate or an ancestor of it
        if m == 2:
            for g2 in C:
                if n not in g2[1:]:
                    viol.append(("L1b", g2))
        elif m == 3:
            for g3 in C:
                reads1 = n in g3[1:]
                reads2 = (n + 1) in g3[1:]
                if not reads2:
                    viol.append(("L1b-g2-not-ancestor", g3))
                if not reads1:
                    for g2 in Rs[1]:
                        if n not in g2[1:]:
                            viol.append(("L1b-g1-not-ancestor", g2, g3))
        # (c): replace a non-last gate by something constant or repeating on I
        if m == 2:
            for psi in substitutes(T, W):
                Wp = W + [psi]
                for (tt, a, b) in C:
                    if T.err(T.g(tt, Wp[a], Wp[b])) < L:
                        viol.append(("L1c", psi, (tt, a, b)))
        elif m == 3:
            t1, t2 = ts
            for psi in substitutes(T, W):                     # replace g1
                Wp = W + [psi]
                for (tt2, a2, b2) in Rs[1]:
                    Wq = Wp + [T.g(tt2, Wp[a2], Wp[b2])]
                    for (tt, a, b) in C:
                        if T.err(T.g(tt, Wq[a], Wq[b])) < L:
                            viol.append(("L1c-g1", psi, (tt2, a2, b2), (tt, a, b)))
            for psi in substitutes(T, W + [t1]):               # replace g2
                Wq = W + [t1, psi]
                for (tt, a, b) in C:
                    if T.err(T.g(tt, Wq[a], Wq[b])) < L:
                        viol.append(("L1c-g2", psi, (tt, a, b)))
    return count_blocks(groups)


def check_theorem1(T, gates, viol, rng=None, max_full=5):
    """Theorem 1 (a), (b), (c) for the circuit `gates`.  Returns dict with the classification
    of every input: counts of P and C over inputs off the data, for all gates and for the
    active gates only."""
    k = T.k
    W = T.rebuild(gates)
    seen = [T.seen_pairs(W[a], W[b]) for (tt, a, b) in gates]
    # (a)
    for i, (tt, a, b) in enumerate(gates):
        for p in (a, b):
            vals = {(W[p] >> u) & 1 for u in T.I}
            for u in range(T.N):
                if ((W[p] >> u) & 1) not in vals:
                    viol.append(("T1a", i, p, u))
    # (c)
    for i in range(len(gates)):
        for fz in T.frozen:
            if T.depends_on(W[k + i], fz):
                viol.append(("T1c", i, fz))
    # (b) classification
    kind, first = {}, {}
    for u in range(T.N):
        f = None
        for i, (tt, a, b) in enumerate(gates):
            pr = ((W[a] >> u) & 1, (W[b] >> u) & 1)
            if pr not in seen[i]:
                f = i
                if len(seen[i]) != 3:
                    viol.append(("T1b-C-missing-pair-not-unique", i, u))
                break
        kind[u] = "P" if f is None else "C"
        first[u] = f
        if u in T.I and f is not None:
            viol.append(("data-point-classified-C", u))
    # (b) "fixed by the pointers and the exercised entries": flip unexercised entries
    U = T.unexercised(W, gates)
    subsets = []
    if U:
        if len(U) <= max_full:
            for r in range(1, len(U) + 1):
                subsets += list(itertools.combinations(range(len(U)), r))
        else:
            subsets = [(j,) for j in range(len(U))] + [tuple(range(len(U)))]
            rr = rng or random.Random(0)
            for _ in range(10):
                subsets.append(tuple(j for j in range(len(U)) if rr.random() < 0.5))
    for sub in subsets:
        g2 = [list(g) for g in gates]
        for j in sub:
            i, va, vb = U[j]
            g2[i][0] ^= 1 << (va + 2 * vb)
        g2 = [tuple(g) for g in g2]
        W2 = T.rebuild(g2)
        for w in range(len(W)):
            if (W[w] ^ W2[w]) & T.dmask:
                viol.append(("flip-changes-values-on-data", sub))
                break
        for u in range(T.N):
            if kind[u] == "P":
                if any(((W[w] ^ W2[w]) >> u) & 1 for w in range(len(W))):
                    viol.append(("T1b-P-not-fixed-by-exercised-entries", u, sub))
            else:
                if any(((W[w] ^ W2[w]) >> u) & 1 for w in range(k + first[u])):
                    viol.append(("T1b-C-values-before-first-new-pair-not-fixed", u, sub))
    # counts off the data
    act = T.active(gates)
    out = {"off": 0, "P": 0, "C": 0, "C_active": 0, "unexercised": len(U)}
    for u in range(T.N):
        if (T.dmask >> u) & 1:
            continue
        out["off"] += 1
        out[kind[u]] += 1
        # classification restricted to the last gate and its ancestors
        ca = False
        for i in sorted(act):
            tt, a, b = gates[i]
            if ((W[a] >> u) & 1, (W[b] >> u) & 1) not in seen[i]:
                ca = True
                break
        out["C_active"] += ca
    return out


def run_checked(T, leap, rng, tables=ALL16, viol=None, t1_extra=0, check=True):
    """One uniform growth run in which every admissible block of every stage is checked
    (Lemma 1, Lemma 2) and Theorem 1 is checked on every Gamma_t of the run and on
    `t1_extra` further admissible extensions per stage."""
    viol = viol if viol is not None else []
    L0, best = T.best_trivial()
    name0, h = rng.choice(best)
    W = list(T.X)
    gates = []
    errs = [L0]
    lens = []
    nblocks = 0
    t1 = None
    while errs[-1] > 0:
        m, groups = grouped_admissible(T, W, errs[-1], leap, tables)
        if m == 0:
            break
        if check:
            nblocks += check_stage(T, W, errs[-1], m, groups, tables, viol)
            for _ in range(t1_extra):
                blk = sample_block(groups, rng)
                check_theorem1(T, gates + list(blk), viol, rng)
        blk = sample_block(groups, rng)
        W = T.extend(W, blk)
        gates = gates + list(blk)
        h = W[-1]
        e = T.err(h)
        assert e < errs[-1]
        errs.append(e)
        lens.append(m)
        if check:
            t1 = check_theorem1(T, gates, viol, rng)
    if t1 is None:
        t1 = check_theorem1(T, gates, viol, rng)
    # Theorem 1(c) for the hypothesis, including h0 when there is no gate
    for fz in T.frozen:
        if T.depends_on(h, fz):
            viol.append(("T1c-hypothesis", fz))
    return {"gates": gates, "h": h, "h0": name0, "errs": errs, "lens": lens,
            "stuck": errs[-1] > 0, "nblocks": nblocks, "t1": t1}
