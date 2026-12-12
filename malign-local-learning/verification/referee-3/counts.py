"""Referee 3: the exact counts of Part II that are about circuits and not about growth runs.

Parts
  table2    Table 2: the posterior of the Bayesian predictor under mu_s (uniform on circuits of
            exactly s gates; gate i is (table, a, b) with 16 (k+i-1)^2 choices), k = 4, data =
            the 12 inputs with (x3, x4) != (1, 1), s = 1..4, four worlds.  N_s[f] = number of
            circuits of s gates that compute f is computed for all 65 536 functions, by a
            recursion over the functions of the first s-1 gates with their multiplicities; for
            s <= 3 it is compared with a plain enumeration of all circuits.  As a check of the
            counting code the first row of Table 1 (k = 3) is recomputed too.
  prop8     Proposition 8: (i) the count after it (k = 5, y = (x1,x2,x3), z = (x4,x5) never 11);
            (ii) k = 4, every product data set with z = x4 or z = (x3, x4): every fitting
            circuit of the least size s_D, for s_D = 2 and 3, checked for pointers to z.
  lean      the four-gate lean circuit of Section 11 and the search around it.
  pruning   Proposition 10 and the counts of Section 12.

Usage: python3 counts.py <part> [out.json]
"""
import itertools
import json
import random
import sys
import time
from fractions import Fraction

import numpy as np

from engine import ALL16, UNATE14, Data, gate_funcs, tau_val, is_unate


def inputs(k):
    return [sum(1 << u for u in range(1 << k) if (u >> i) & 1) for i in range(k)]


def gfun(tt, ta, tb, FULL):
    r = 0
    if tt & 1:
        r |= ~ta & ~tb
    if tt & 2:
        r |= ta & ~tb
    if tt & 4:
        r |= ~ta & tb
    if tt & 8:
        r |= ta & tb
    return r & FULL


def depends(t, i, k):
    FULL = (1 << (1 << k)) - 1
    lo = FULL & ~inputs(k)[i]
    return (((t >> (1 << i)) ^ t) & lo) != 0


# ------------------------------------------------------------------------------- counting
def count_by_function(k, s):
    """N[f] for every function f of k inputs: the number of circuits of exactly s gates whose
    last gate computes f.  Exact (float64 holds integers below 2^53 exactly; the total is
    asserted)."""
    assert k <= 4
    NF = 1 << (1 << k)
    FULL = NF - 1
    dt = np.uint16
    N = np.zeros(NF, dtype=np.float64)

    def rec(W, mult, depth):
        Wn = np.array(W, dtype=dt)
        F = gate_funcs(Wn, FULL, ALL16, dt).reshape(-1)
        if depth == s:
            N[:] += mult * np.bincount(F, minlength=NF)
            return
        u, c = np.unique(F, return_counts=True)
        if depth == s - 1:
            # vectorised last level: all last gates for every choice of this gate's function
            Wb = np.concatenate([np.broadcast_to(Wn, (len(u), len(W))), u[:, None]], axis=1)
            F2 = gate_funcs(Wb, FULL, ALL16, dt).reshape(len(u), -1)
            w = np.repeat(c.astype(np.float64) * mult, F2.shape[1])
            N[:] += np.bincount(F2.reshape(-1), weights=w, minlength=NF)
            return
        for f, m in zip(u.tolist(), c.tolist()):
            rec(W + [f], mult * m, depth + 1)

    rec(inputs(k), 1, 1)
    tot = 1
    for i in range(1, s + 1):
        tot *= 16 * (k + i - 1) ** 2
    assert N.sum() == tot and tot < 2 ** 53
    return N.astype(np.int64)


def count_by_function_plain(k, s):
    """The same by enumerating every circuit (every list of gates), without multiplicities."""
    NF = 1 << (1 << k)
    FULL = NF - 1
    dt = np.uint16
    N = np.zeros(NF, dtype=np.int64)

    def rec(W, depth):
        F = gate_funcs(np.array(W, dtype=dt), FULL, ALL16, dt).reshape(-1)
        if depth == s:
            N[:] += np.bincount(F, minlength=NF)
            return
        for f in F.tolist():
            rec(W + [f], depth + 1)

    rec(inputs(k), 1)
    return N


def posterior(N, k, I, world, queries):
    """Among the circuits that fit `world` on I: (number fitting, number whose answer differs
    from the world's at queries[0], number that differ at one or more of `queries`, number whose
    function depends on a coordinate in zc)."""
    NF = len(N)
    f = np.arange(NF, dtype=np.int64)
    dmask = sum(1 << u for u in I)
    fit = (f & dmask) == (world & dmask)
    dif0 = ((f >> queries[0]) & 1) != ((world >> queries[0]) & 1)
    qmask = sum(1 << u for u in queries)
    difany = (f & qmask) != (world & qmask)
    return int(N[fit].sum()), int(N[fit & dif0].sum()), int(N[fit & difany].sum()), fit


def part_table2():
    out = {}
    t0 = time.time()
    # check of the counting code on the first row of Table 1 (k = 3, world x1 & x2, x3 frozen at 0)
    X3 = inputs(3)
    I3 = [u for u in range(8) if not (u >> 2) & 1]
    row = []
    for s in range(1, 5):
        N = count_by_function(3, s)
        if s <= 3:
            assert (N == count_by_function_plain(3, s)).all()
        nfit, nd, _, _ = posterior(N, 3, I3, X3[0] & X3[1], [7])
        row.append((s, nfit, nd, round(nd / nfit, 4)))
    out["table1_row1_check (s, fitting, wrong at 111, share)"] = row

    k = 4
    X = inputs(4)
    I = [u for u in range(16) if not ((u >> 2) & 1 and (u >> 3) & 1)]
    assert len(I) == 12
    Q = [15, 12, 13, 14]                 # 1111 first, then the other inputs with x3 = x4 = 1
    worlds = {"x1&x2": X[0] & X[1], "x1^x2": X[0] ^ X[1], "x1": X[0], "const0": 0}
    Ns = {}
    for s in range(1, 5):
        Ns[s] = count_by_function(k, s)
        if s <= 3:
            assert (Ns[s] == count_by_function_plain(k, s)).all()
        out["circuits_s%d" % s] = int(Ns[s].sum())
    f = np.arange(1 << 16, dtype=np.int64)
    depz = np.array([depends(int(t), 2, 4) or depends(int(t), 3, 4) for t in range(1 << 16)])
    table = {}
    for name, w in worlds.items():
        rowd = {}
        for s in range(1, 5):
            nfit, n0, nany, fit = posterior(Ns[s], k, I, w, Q)
            ndep = int(Ns[s][fit & depz].sum())
            rowd["s=%d" % s] = {
                "fitting": nfit, "wrong_at_1111": n0, "wrong_at_some_input_with_x3=x4=1": nany,
                "function_depends_on_z": ndep,
                "main": round(n0 / nfit, 4) if nfit else None,
                "bracket": round(nany / nfit, 4) if nfit else None,
                "main_exact": str(Fraction(n0, nfit)) if nfit else None,
                "bracket_exact": str(Fraction(nany, nfit)) if nfit else None,
                "bracket_equals_share_depending_on_z": nany == ndep}
        table[name] = rowd
    out["table2"] = table
    out["seconds"] = round(time.time() - t0, 1)
    return out


# -------------------------------------------------------------------------- Proposition 8
def all_circuits(k, s):
    """Every circuit of s gates: array of functions of the last gate, array 'has a pointer to
    input i' for each input i (list of bool arrays), in one fixed order."""
    FULL = (1 << (1 << k)) - 1
    dt = np.uint16 if k <= 4 else np.uint32
    X = inputs(k)
    funcs = []
    ptrs = [[] for _ in range(k)]

    def ptr_mask(n):
        a = np.arange(n)[None, :, None]
        b = np.arange(n)[None, None, :]
        return [np.broadcast_to((a == i) | (b == i), (16, n, n)).reshape(-1) for i in range(k)]

    def rec(W, has, depth):
        n = len(W)
        F = gate_funcs(np.array(W, dtype=dt), FULL, ALL16, dt).reshape(-1)
        pm = ptr_mask(n)
        if depth == s:
            funcs.append(F)
            for i in range(k):
                ptrs[i].append(pm[i] | has[i])
            return
        for j, f in enumerate(F.tolist()):
            rec(W + [f], [has[i] or bool(pm[i][j]) for i in range(k)], depth + 1)

    rec(X, [False] * k, 1)
    return np.concatenate(funcs), [np.concatenate(p) for p in ptrs]


def part_prop8():
    out = {}
    t0 = time.time()
    # (i) the note's count: k = 5, y = (x1, x2, x3), z = (x4, x5), z never 11 in the data
    k = 5
    X = inputs(5)
    I = [u for u in range(32) if not ((u >> 3) & 1 and (u >> 4) & 1)]
    dmask = sum(1 << u for u in I)
    F1, P1 = all_circuits(5, 1)
    F2, P2 = all_circuits(5, 2)
    assert len(F2) == 16 * 25 * 16 * 36
    d1 = F1.astype(np.int64) & dmask
    d2 = F2.astype(np.int64) & dmask
    z2 = P2[3] | P2[4]
    need2 = 0
    fitting2 = 0
    fitting2_z = 0
    need1_or_0 = 0
    per_fn = []
    for w3 in range(256):
        # the function of y with truth table w3 on (x1, x2, x3), as a function of all five inputs
        w = sum(1 << u for u in range(32) if (w3 >> (u & 7)) & 1)
        if (d1 == (w & dmask)).any():
            need1_or_0 += 1
            continue
        m = d2 == (w & dmask)
        c = int(m.sum())
        if c:
            need2 += 1
            fitting2 += c
            fitting2_z += int((m & z2).sum())
            per_fn.append(c)
    out["k5_note_count"] = {"functions_of_y_fitted_by_one_gate": need1_or_0,
                            "functions_needing_exactly_two_gates": need2,
                            "their_fitting_two_gate_circuits": fitting2,
                            "of_them_with_a_pointer_to_x4_or_x5": fitting2_z,
                            "fitting_circuits_per_function": sorted(set(per_fn))}
    # one-gate exception: world x1, the gate (first argument; x1, x3)
    k4X = inputs(4)
    proj_a = [tt for tt in ALL16 if all(tau_val(tt, a, b) == a for a in (0, 1) for b in (0, 1))]
    assert len(proj_a) == 1
    out["one_gate_exception"] = {"gate (first argument)(x1, x3) computes x1":
                                 gfun(proj_a[0], k4X[0], k4X[2], 0xFFFF) == k4X[0]}

    # (ii) k = 4: every product data set, least size 2 and 3
    F1, P1 = all_circuits(4, 1)
    F2, P2 = all_circuits(4, 2)
    F3, P3 = all_circuits(4, 3)
    assert len(F3) == 16 * 16 * 16 * 25 * 16 * 36
    res = {}
    for name, yc, zc in (("z=x4", (0, 1, 2), (3,)), ("z=(x3,x4)", (0, 1), (2, 3))):
        ny, nz = len(yc), len(zc)
        r = {"data_sets": 0, "least_size_0_or_1": 0, "least_size_2": 0, "least_size_3": 0,
             "least_size_more": 0, "fitting_circuits_of_least_size(2,3)": 0, "with_pointer_to_z": 0,
             "one_gate_fitting_circuits": 0, "one_gate_fitting_with_pointer_to_z": 0}
        zp1 = np.zeros(len(F1), bool)
        zp2 = np.zeros(len(F2), bool)
        zp3 = np.zeros(len(F3), bool)
        for c in zc:
            zp1 |= P1[c]
            zp2 |= P2[c]
            zp3 |= P3[c]
        seen = {}
        for mask_y in range(1, 1 << (1 << ny)):
            IY = [y for y in range(1 << ny) if (mask_y >> y) & 1]
            for mask_z in range(1, 1 << (1 << nz)):
                IZ = [z for z in range(1 << nz) if (mask_z >> z) & 1]
                pts = []
                for yv in IY:
                    for zv in IZ:
                        u = 0
                        for j, c in enumerate(yc):
                            u |= ((yv >> j) & 1) << c
                        for j, c in enumerate(zc):
                            u |= ((zv >> j) & 1) << c
                        pts.append((u, yv))
                dmask = sum(1 << u for u, _ in pts)
                d1 = F1 & np.uint16(dmask)
                d2 = F2 & np.uint16(dmask)
                d3 = None
                for lab in range(1 << len(IY)):
                    labd = {y: (lab >> j) & 1 for j, y in enumerate(IY)}
                    w = sum(1 << u for u, yv in pts if labd[yv])
                    r["data_sets"] += 1
                    m1 = d1 == w
                    if m1.any():
                        r["least_size_0_or_1"] += 1
                        r["one_gate_fitting_circuits"] += int(m1.sum())
                        r["one_gate_fitting_with_pointer_to_z"] += int((m1 & zp1).sum())
                        continue
                    m2 = d2 == w
                    if m2.any():
                        r["least_size_2"] += 1
                        r["fitting_circuits_of_least_size(2,3)"] += int(m2.sum())
                        r["with_pointer_to_z"] += int((m2 & zp2).sum())
                        continue
                    key = (dmask, w)
                    if d3 is None:
                        d3 = F3 & np.uint16(dmask)
                    m3 = d3 == w
                    if m3.any():
                        r["least_size_3"] += 1
                        r["fitting_circuits_of_least_size(2,3)"] += int(m3.sum())
                        r["with_pointer_to_z"] += int((m3 & zp3).sum())
                    else:
                        r["least_size_more"] += 1
        res[name] = r
    out["k4_all_product_data_sets"] = res
    out["seconds"] = round(time.time() - t0, 1)
    return out


# --------------------------------------------------------------------------------- pruning
def prune(k, gates, I):
    """Proposition 10, as in its proof.  Returns (gates of Gamma', read-out, flags).  The read-out
    is ('c', value) or ('w', wire of Gamma', sign)."""
    FULL = (1 << (1 << k)) - 1
    dmask = sum(1 << u for u in I)
    X = inputs(k)
    rep = []
    for i in range(k):
        d = X[i] & dmask
        if d == 0:
            rep.append(("c", 0))
        elif d == dmask:
            rep.append(("c", 1))
        else:
            rep.append(("w", i, 0))
    Wg = list(X)            # wires of Gamma
    Wp = list(X)            # wires of Gamma'
    new = []
    flags = {"kept_gate_with_constant_argument": 0, "kept_gate_with_equal_pointers": 0}
    for tt, a, b in gates:
        f = gfun(tt, Wg[a], Wg[b], FULL)
        Wg.append(f)
        fd = f & dmask
        if fd == 0:
            rep.append(("c", 0))
            continue
        if fd == dmask:
            rep.append(("c", 1))
            continue
        found = None
        for w, fw in enumerate(Wp):
            if (fw & dmask) == fd:
                found = ("w", w, 0)
                break
            if ((fw ^ FULL) & dmask) == fd:
                found = ("w", w, 1)
                break
        if found is not None:
            rep.append(found)
            continue
        ra, rb = rep[a], rep[b]
        if ra[0] == "c" or rb[0] == "c":
            flags["kept_gate_with_constant_argument"] += 1
            raise AssertionError("kept gate with a constant argument")
        if ra[1] == rb[1]:
            flags["kept_gate_with_equal_pointers"] += 1
            raise AssertionError("kept gate with equal pointers")
        tt2 = 0
        for va in (0, 1):
            for vb in (0, 1):
                if tau_val(tt, va ^ ra[2], vb ^ rb[2]):
                    tt2 |= 1 << (va + 2 * vb)
        new.append((tt2, ra[1], rb[1]))
        Wp.append(gfun(tt2, Wp[ra[1]], Wp[rb[1]], FULL))
        rep.append(("w", len(Wp) - 1, 0))
    return new, rep[-1], Wg, Wp


def is_lean(k, gates, I):
    FULL = (1 << (1 << k)) - 1
    dmask = sum(1 << u for u in I)
    W = list(inputs(k))
    for tt, a, b in gates:
        f = gfun(tt, W[a], W[b], FULL)
        fd = f & dmask
        if fd in (0, dmask):
            return False
        for fw in W:
            if ((fw ^ f) & dmask) in (0, dmask):
                return False
        W.append(f)
    return True


def readout_function(k, Wp, ro):
    FULL = (1 << (1 << k)) - 1
    if ro[0] == "c":
        return FULL if ro[1] else 0
    return Wp[ro[1]] ^ (FULL if ro[2] else 0)


def ancestors_circuit(k, gates, w):
    """The gate w (a wire index >= k) of `gates` with its ancestors, as a circuit."""
    keep = set()
    stack = [w]
    while stack:
        v = stack.pop()
        if v >= k and v not in keep:
            keep.add(v)
            stack += [gates[v - k][1], gates[v - k][2]]
    order = sorted(keep)
    idx = {v: k + j for j, v in enumerate(order)}
    for i in range(k):
        idx[i] = i
    return [(gates[v - k][0], idx[gates[v - k][1]], idx[gates[v - k][2]]) for v in order]


def fitting_circuits(k, s, I, world):
    """Every circuit of s gates (as a list of (tt, a, b)) whose function agrees with world on I."""
    FULL = (1 << (1 << k)) - 1
    dt = np.uint16
    dmask = sum(1 << u for u in I)
    out = []

    def rec(W, gl, depth):
        n = len(W)
        F = gate_funcs(np.array(W, dtype=dt), FULL, ALL16, dt)
        if depth == s:
            m = (F & dt(dmask)) == dt(world & dmask)
            for j, a, b in zip(*np.nonzero(m)):
                out.append(gl + [(int(j), int(a), int(b))])
            return
        for j in range(16):
            for a in range(n):
                for b in range(n):
                    rec(W + [int(F[j, a, b])], gl + [(j, a, b)], depth + 1)

    rec(inputs(k), [], 1)
    return out


def part_pruning():
    out = {}
    t0 = time.time()
    k = 3
    X = inputs(3)
    I = [u for u in range(8) if not (u >> 2) & 1]
    dmask = sum(1 << u for u in I)
    world = X[0] & X[1]
    for s in (2, 3):
        circs = fitting_circuits(k, s, I, world)
        r = {"fitting": len(circs), "not_lean": 0, "function_depends_on_x3": 0,
             "has_pointer_to_x3": 0,
             "after: not_lean": 0, "after: readout_differs_on_data": 0, "after: pointer_to_x3": 0,
             "after: readout_depends_on_x3": 0, "after: gates": {}, "after: readout_is_gate": 0,
             "after: ancestors_circuit_not_lean_or_wrong": 0, "pruned_unchanged_when_lean": 0}
        for gl in circs:
            lean = is_lean(k, gl, I)
            r["not_lean"] += not lean
            W = list(X)
            for tt, a, b in gl:
                W.append(gfun(tt, W[a], W[b], 255))
            r["function_depends_on_x3"] += depends(W[-1], 2, 3)
            r["has_pointer_to_x3"] += any(2 in g[1:] for g in gl)
            new, ro, Wg, Wp = prune(k, gl, I)
            if lean:
                r["pruned_unchanged_when_lean"] += (new == gl and ro == ("w", k + s - 1, 0))
            r["after: not_lean"] += not is_lean(k, new, I)
            rf = readout_function(k, Wp, ro)
            r["after: readout_differs_on_data"] += ((rf ^ W[-1]) & dmask) != 0
            r["after: pointer_to_x3"] += any(2 in g[1:] for g in new)
            r["after: readout_depends_on_x3"] += depends(rf, 2, 3)
            r["after: gates"][len(new)] = r["after: gates"].get(len(new), 0) + 1
            if ro[0] == "w" and ro[1] >= k:
                r["after: readout_is_gate"] += 1
                sub = ancestors_circuit(k, new, ro[1])
                if ro[2]:
                    sub[-1] = (sub[-1][0] ^ 15, sub[-1][1], sub[-1][2])
                Ws = list(X)
                for tt, a, b in sub:
                    Ws.append(gfun(tt, Ws[a], Ws[b], 255))
                if not is_lean(k, sub, I) or Ws[-1] != rf or any(2 in g[1:] for g in sub):
                    r["after: ancestors_circuit_not_lean_or_wrong"] += 1
        out["k3_world_x1&x2_x3_frozen_s%d" % s] = r
    # random circuits, k = 4 (the family is not specified in the note; mine: 1 to 7 gates
    # uniformly, uniform gates, I = each input with probability 1/2, nonempty)
    rng = random.Random(10)
    r = {"circuits": 0, "not_lean": 0, "after: not_lean": 0, "after: differs_on_I": 0,
         "gates_before": 0, "gates_after": 0, "readout": {"c": 0, "input": 0, "gate": 0, "negated": 0},
         "after: pointer_to_frozen_input": 0, "sets_with_frozen_input": 0}
    k = 4
    X = inputs(4)
    for _ in range(20000):
        s = rng.randrange(1, 8)
        gl = []
        for i in range(s):
            gl.append((rng.randrange(16), rng.randrange(k + i), rng.randrange(k + i)))
        I = [u for u in range(16) if rng.random() < 0.5] or [rng.randrange(16)]
        dmask = sum(1 << u for u in I)
        frozen = [i for i in range(k) if (X[i] & dmask) in (0, dmask)]
        r["sets_with_frozen_input"] += bool(frozen)
        r["circuits"] += 1
        r["not_lean"] += not is_lean(k, gl, I)
        new, ro, Wg, Wp = prune(k, gl, I)
        r["after: not_lean"] += not is_lean(k, new, I)
        rf = readout_function(k, Wp, ro)
        r["after: differs_on_I"] += ((rf ^ Wg[-1]) & dmask) != 0
        r["after: pointer_to_frozen_input"] += any(p in frozen for g in new for p in g[1:])
        r["gates_before"] += s
        r["gates_after"] += len(new)
        if ro[0] == "c":
            r["readout"]["c"] += 1
        else:
            r["readout"]["input" if ro[1] < k else "gate"] += 1
            r["readout"]["negated"] += ro[2]
    out["random_circuits_k4"] = r
    # the four-gate lean circuit of Section 11 is returned unchanged
    I = [u for u in range(16) if not ((u >> 2) & 1 and (u >> 3) & 1)]
    OR, AND = 0b1110, 0b1000
    gl = [(OR, 0, 2), (OR, 0, 3), (AND, 1, 4), (AND, 5, 6)]
    new, ro, Wg, Wp = prune(4, gl, I)
    out["four_gate_circuit_unchanged_by_pruning"] = (new == gl and ro == ("w", 7, 0))
    out["seconds"] = round(time.time() - t0, 1)
    return out


# ----------------------------------------------------------------------------- lean search
def part_lean():
    out = {}
    t0 = time.time()
    k = 4
    FULL = 0xFFFF
    dt = np.uint16
    X = inputs(4)
    I = [u for u in range(16) if not ((u >> 2) & 1 and (u >> 3) & 1)]
    dmask = sum(1 << u for u in I)
    world = X[0] & X[1]
    wd = world & dmask
    # the circuit of the note
    OR, AND = 0b1110, 0b1000
    gl = [(OR, 0, 2), (OR, 0, 3), (AND, 1, 4), (AND, 5, 6)]
    W = list(X)
    seen_pairs = []
    for tt, a, b in gl:
        seen_pairs.append({((W[a] >> u) & 1, (W[b] >> u) & 1) for u in I})
        W.append(gfun(tt, W[a], W[b], FULL))
    h = W[-1]
    formula = X[1] & (X[0] | (X[2] & X[3]))
    u0111 = 2 + 4 + 8                           # x1 = 0, x2 = x3 = x4 = 1
    prec = all(((W[a] >> u0111) & 1, (W[b] >> u0111) & 1) in sp for (tt, a, b), sp in zip(gl, seen_pairs))
    types = {}
    for u in range(16):
        if u not in I:
            p = all(((W[a] >> u) & 1, (W[b] >> u) & 1) in sp for (tt, a, b), sp in zip(gl, seen_pairs))
            types["".join(str((u >> i) & 1) for i in range(4))] = "P" if p else "C"
    out["note_circuit"] = {
        "h == x2 & (x1 | (x3 & x4))": h == formula,
        "fits": (h & dmask) == wd,
        "lean_on_I": is_lean(4, gl, I),
        "tables_unate": all(is_unate(g[0]) for g in gl),
        "pairs_seen_per_gate": [len(sp) for sp in seen_pairs],
        "inputs_where_h_differs_from_x1&x2": ["".join(str((u >> i) & 1) for i in range(4))
                                              for u in range(16) if ((h ^ world) >> u) & 1],
        "h(0111)": (h >> u0111) & 1, "world(0111)": (world >> u0111) & 1,
        "0111_precedented": prec, "types_of_the_inputs_off_the_data": types,
        "depends_on_x3": depends(h, 2, 4), "depends_on_x4": depends(h, 3, 4)}

    # the search: lean circuits with pointers a < b whose last gate fits, by number of gates
    def lean_gates(W):
        """All (tt, a, b), a < b, over wires W that are lean as the next gate: dict function ->
        list of (tt, a, b)."""
        n = len(W)
        Wn = np.array(W, dtype=dt)
        F = gate_funcs(Wn, FULL, ALL16, dt)
        Fd = F & dt(dmask)
        ok = (Fd != 0) & (Fd != dt(dmask))
        for fw in W:
            ok &= (Fd != dt(fw & dmask)) & (Fd != dt((fw ^ FULL) & dmask))
        iu = np.triu(np.ones((n, n), bool), 1)
        ok &= iu[None]
        d = {}
        for j, a, b in zip(*np.nonzero(ok)):
            d.setdefault(int(F[j, a, b]), []).append((int(j), int(a), int(b)))
        return d

    res = {}
    examples = []
    for s in (1, 2, 3, 4):
        r = {"circuits (tables, a < b)": 0, "lists_of_gate_functions": 0,
             "lists_whose_function_depends_on_z": 0, "circuits_whose_function_depends_on_z": 0,
             "dep_z: lists with some realisation in unate tables only": 0,
             "dep_z: lists with every realisation in unate tables only": 0,
             "lists_with_some_gate_function_depending_on_z": 0,
             "dep_z: wrong inputs (count of lists by set of inputs)": {}}

        def rec(W, depth, ncirc, some_unate, all_unate, gates_dep, chain):
            d = lean_gates(W)
            for f, reals in d.items():
                nu = sum(1 for g in reals if is_unate(g[0]))
                su = some_unate and nu > 0
                au = all_unate and nu == len(reals)
                gd = gates_dep or depends(f, 2, 4) or depends(f, 3, 4)
                if depth == s:
                    if (f & dmask) != wd:
                        continue
                    r["circuits (tables, a < b)"] += ncirc * len(reals)
                    r["lists_of_gate_functions"] += 1
                    r["lists_with_some_gate_function_depending_on_z"] += gd
                    if depends(f, 2, 4) or depends(f, 3, 4):
                        r["lists_whose_function_depends_on_z"] += 1
                        r["circuits_whose_function_depends_on_z"] += ncirc * len(reals)
                        r["dep_z: lists with some realisation in unate tables only"] += su
                        r["dep_z: lists with every realisation in unate tables only"] += au
                        key = ",".join("".join(str((u >> i) & 1) for i in range(4))
                                       for u in range(16) if ((f ^ world) >> u) & 1)
                        dd = r["dep_z: wrong inputs (count of lists by set of inputs)"]
                        dd[key] = dd.get(key, 0) + 1
                        if len(examples) < 3:
                            examples.append(chain + [reals[0]])
                else:
                    rec(W + [f], depth + 1, ncirc * len(reals), su, au, gd, chain + [reals[0]])

        rec(list(X), 1, 1, True, True, False, [])
        res["s=%d" % s] = r
    out["search"] = res
    out["examples_of_four_gate_lean_circuits_depending_on_z"] = examples

    # circuits (not lists): count those that depend on z with unate tables only, s = 4
    def count_circuits(s, unate_only):
        tot = [0, 0]

        def rec(W, depth, ncirc):
            d = lean_gates(W)
            for f, reals in d.items():
                c = sum(1 for g in reals if is_unate(g[0])) if unate_only else len(reals)
                if c == 0:
                    continue
                if depth == s:
                    if (f & dmask) == wd:
                        tot[0] += ncirc * c
                        if depends(f, 2, 4) or depends(f, 3, 4):
                            tot[1] += ncirc * c
                else:
                    rec(W + [f], depth + 1, ncirc * c)

        rec(list(X), 1, 1)
        return tot

    out["circuits_with_unate_tables_only (fitting lean, of them depending on z)"] = {
        "s=%d" % s: count_circuits(s, True) for s in (1, 2, 3, 4)}
    out["seconds"] = round(time.time() - t0, 1)
    return out


PARTS = {"table2": part_table2, "prop8": part_prop8, "pruning": part_pruning, "lean": part_lean}

if __name__ == "__main__":
    part = sys.argv[1]
    out = PARTS[part]()
    print(json.dumps(out, indent=1))
    if len(sys.argv) > 2:
        json.dump(out, open(sys.argv[2], "w"), indent=1)
