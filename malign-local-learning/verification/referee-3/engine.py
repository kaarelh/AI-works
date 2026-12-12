"""Referee 3: engine for Part II (Sections 11 to 14 of note.md).

An independent implementation of "growth with rent" written from the definitions of the
note (Section 1, the three Variants after Lemma 1, and Section 11).  It does not import or
copy anything from code/.  It is also separate from the earlier referees' rg.py / stage.py
(those are used only in crosscheck.py, as a second opinion on this engine).

Conventions
  * an input u is an integer 0 .. 2^k - 1, and x_i(u) = bit (i - 1) of u, i = 1 .. k;
  * a function of the inputs is an integer whose bit u is its value at u;
  * a truth table tt is an integer 0 .. 15 whose bit (va + 2 * vb) is tt(va, vb);
  * wires are numbered 0 .. k-1 (the inputs) and then the gates in order;
  * the data are two lists n0, n1: the number of observations of label 0 and of label 1 at
    each input (weights and noisy labels of the second Variant); err(h) is the number of
    observations that h gets wrong;
  * a block is improving if its last gate has err <= bound.  Definition 1 is
    bound = L - 1, a threshold theta is bound = L - theta, and the fresh-data variant is
    bound = (least error among the constants, the wires and their negations) - 1.

stage() enumerates ALL admissible blocks of a stage.  The only shortcut is that blocks are
grouped by the functions (on all 2^k inputs) of their gates before the last: the set of
last gates that make a block improving depends on the earlier gates only through their
functions.  No structural fact about admissible blocks is assumed.
"""
import numpy as np

ALL16 = tuple(range(16))


def tau_val(tt, va, vb):
    return (tt >> (va + 2 * vb)) & 1


def is_unate(tt):
    for na in (0, 1):
        for nb in (0, 1):
            vals = {(a, b): tau_val(tt, a ^ na, b ^ nb) for a in (0, 1) for b in (0, 1)}
            if all(vals[p] <= vals[q] for p in vals for q in vals if p[0] <= q[0] and p[1] <= q[1]):
                return True
            if all(vals[p] >= vals[q] for p in vals for q in vals if p[0] <= q[0] and p[1] <= q[1]):
                return True
    return False


UNATE14 = tuple(t for t in ALL16 if is_unate(t))
assert len(UNATE14) == 14 and 0b0110 not in UNATE14 and 0b1001 not in UNATE14


def dtype_for(k):
    return np.uint16 if k <= 4 else (np.uint32 if k == 5 else np.uint64)


class Data:
    """k inputs; n0[u], n1[u] observations of label 0 / 1 at the input u."""

    def __init__(self, k, n0, n1):
        self.k = k
        self.NI = 1 << k
        assert k <= 6 and len(n0) == self.NI and len(n1) == self.NI
        self.FULL = (1 << self.NI) - 1
        self.n0 = [int(v) for v in n0]
        self.n1 = [int(v) for v in n1]
        self.I = [u for u in range(self.NI) if self.n0[u] + self.n1[u] > 0]
        assert self.I
        self.dmask = sum(1 << u for u in self.I)
        self.N = sum(self.n0) + sum(self.n1)
        self.X = [sum(1 << u for u in range(self.NI) if (u >> i) & 1) for i in range(k)]
        self.frozen = [i for i in range(k) if (self.X[i] & self.dmask) in (0, self.dmask)]
        self.dt = dtype_for(k)
        self.base = sum(self.n1)
        bits = min(16, self.NI)
        v = np.arange(1 << bits, dtype=np.int64)
        self.luts = []
        for c in range(max(1, self.NI // 16)):
            lut = np.zeros(1 << bits, dtype=np.int64)
            for b in range(bits):
                u = 16 * c + b
                lut += ((v >> b) & 1) * (self.n0[u] - self.n1[u])
            self.luts.append(lut)

    @classmethod
    def from_target(cls, k, I, target, weight=None):
        """One observation (or weight[u]) at each u in I, labelled by the function `target`."""
        n0 = [0] * (1 << k)
        n1 = [0] * (1 << k)
        for u in I:
            w = 1 if weight is None else weight[u]
            if (target >> u) & 1:
                n1[u] = w
            else:
                n0[u] = w
        return cls(k, n0, n1)

    def err(self, t):
        e = 0
        for u in self.I:
            e += self.n0[u] if (t >> u) & 1 else self.n1[u]
        return e

    def err_arr(self, F):
        if len(self.luts) == 1:
            return self.base + self.luts[0][F.astype(np.intp)]
        e = self.base + self.luts[0][(F & self.dt(0xFFFF)).astype(np.intp)]
        for c in range(1, len(self.luts)):
            e = e + self.luts[c][((F >> self.dt(16 * c)) & self.dt(0xFFFF)).astype(np.intp)]
        return e

    def trivial(self):
        """The trivial hypotheses: (name, function)."""
        out = [("0", 0), ("1", self.FULL)]
        for i in range(self.k):
            if i not in self.frozen:
                out.append(("x%d" % (i + 1), self.X[i]))
                out.append(("~x%d" % (i + 1), self.X[i] ^ self.FULL))
        return out

    def best_trivial(self):
        tr = self.trivial()
        L0 = min(self.err(t) for _, t in tr)
        return L0, [(nm, t) for nm, t in tr if self.err(t) == L0]

    def depends(self, t, i):
        lo = self.FULL & ~self.X[i]
        return (((t >> (1 << i)) ^ t) & lo) != 0

    def fresh_bound(self, W):
        """Fresh-data variant: least error among the constants, the wires W and their negations,
        minus 1 (a block must have strictly fewer errors than each of them)."""
        best = min(self.err(0), self.err(self.FULL))
        for t in W:
            e = self.err(t)
            best = min(best, e, self.N - e)
        return best - 1


def gate_funcs(Wb, FULL, tables, dt):
    """Wb: array (..., n) of wire functions.  Returns (..., T, n, n): entry [.., j, a, b] is the
    function of the gate (tables[j], a, b)."""
    full = dt(FULL)
    A = Wb[..., :, None]
    B = Wb[..., None, :]
    nA = ~A & full
    nB = ~B & full
    m = (nA & nB, A & nB, nA & B, A & B)
    out = np.zeros(Wb.shape[:-1] + (len(tables),) + m[0].shape[-2:], dtype=dt)
    for j, tt in enumerate(tables):
        f = None
        for q in range(4):
            if (tt >> q) & 1:
                f = m[q] if f is None else (f | m[q])
        if f is not None:
            out[..., j, :, :] = f
    return out


def stage(D, W, bound, leap, tables=ALL16, zset=(), want_succ=True, want_blocks=False):
    """All admissible blocks for the circuit with wire functions W (inputs first), where a block
    is improving if its last gate has err <= bound.

    Returns a dict:
      m        the length of the admissible blocks (0 if there is none with <= leap gates)
      nblocks  the number of admissible blocks (lists of gates (tt, a, b))
      nz       the number of them in which some gate has a pointer to an input in zset
      succ     {tuple of the functions of the block's gates: err of the last}  (if want_succ)
      blocks   the blocks themselves (if want_blocks; only for small stages)
    """
    dt = D.dt
    n = len(W)
    T = len(tables)
    zset = set(zset)
    Wn = np.array(W, dtype=dt)
    res = {"m": 0, "nblocks": 0, "nz": 0, "succ": {}, "blocks": []}
    if bound < 0:
        return res

    def nozmask(nn):
        ok = np.array([w not in zset for w in range(nn)])
        return ok[:, None] & ok[None, :]

    def realise(F, j, a, b):
        return (tables[j], int(a), int(b))

    # ---- one gate
    F1 = gate_funcs(Wn, D.FULL, tables, dt)                    # (T, n, n)
    E1 = D.err_arr(F1)
    M1 = E1 <= bound
    noz1 = nozmask(n)
    if M1.any():
        res["m"] = 1
        res["nblocks"] = int(M1.sum())
        res["nz"] = res["nblocks"] - int((M1 & noz1[None]).sum())
        if want_succ:
            for f, e in zip(F1[M1].tolist(), E1[M1].tolist()):
                res["succ"][(f,)] = e
        if want_blocks:
            for j, a, b in zip(*np.nonzero(M1)):
                res["blocks"].append((realise(F1, j, a, b),))
        return res
    if leap < 2:
        return res

    # ---- two gates
    flat1 = F1.reshape(-1)
    u1, inv1 = np.unique(flat1, return_inverse=True)
    mult1 = np.bincount(inv1, minlength=len(u1))
    mult1noz = np.bincount(inv1, weights=np.broadcast_to(noz1[None], F1.shape).reshape(-1),
                           minlength=len(u1)).astype(np.int64)
    U1 = len(u1)
    W1 = np.concatenate([np.broadcast_to(Wn, (U1, n)), u1[:, None]], axis=1)       # (U1, n+1)
    F2 = gate_funcs(W1, D.FULL, tables, dt)                    # (U1, T, n+1, n+1)
    E2 = D.err_arr(F2)
    M2 = E2 <= bound
    noz2 = nozmask(n + 1)
    C = M2.reshape(U1, -1).sum(1)
    if C.any():
        Cnoz = (M2 & noz2[None, None]).reshape(U1, -1).sum(1)
        res["m"] = 2
        res["nblocks"] = int((mult1 * C).sum())
        res["nz"] = res["nblocks"] - int((mult1noz * Cnoz).sum())
        if want_succ or want_blocks:
            idx1 = np.arange(len(flat1)).reshape(F1.shape)
            for u in np.nonzero(C)[0]:
                t1 = int(u1[u])
                if want_succ:
                    for f, e in zip(F2[u][M2[u]].tolist(), E2[u][M2[u]].tolist()):
                        res["succ"][(t1, f)] = e
                if want_blocks:
                    firsts = [realise(F1, j, a, b) for j, a, b in zip(*np.nonzero(F1 == u1[u]))]
                    lasts = [realise(F2, j, a, b) for j, a, b in zip(*np.nonzero(M2[u]))]
                    for g1 in firsts:
                        for g2 in lasts:
                            res["blocks"].append((g1, g2))
        return res
    if leap < 3:
        return res
    assert leap == 3, "leap > 3 is not implemented"

    # ---- three gates
    noz3 = nozmask(n + 2)
    nblocks = 0
    nnoz = 0
    for u in range(U1):
        t1 = u1[u]
        W1u = W1[u]
        F2u = F2[u]                                            # (T, n+1, n+1)
        flat2 = F2u.reshape(-1)
        u2, inv2 = np.unique(flat2, return_inverse=True)
        mult2 = np.bincount(inv2, minlength=len(u2))
        mult2noz = np.bincount(inv2, weights=np.broadcast_to(noz2[None], F2u.shape).reshape(-1),
                               minlength=len(u2)).astype(np.int64)
        U2 = len(u2)
        W2 = np.concatenate([np.broadcast_to(W1u, (U2, n + 1)), u2[:, None]], axis=1)
        F3 = gate_funcs(W2, D.FULL, tables, dt)                # (U2, T, n+2, n+2)
        E3 = D.err_arr(F3)
        M3 = E3 <= bound
        C3 = M3.reshape(U2, -1).sum(1)
        if not C3.any():
            continue
        C3noz = (M3 & noz3[None, None]).reshape(U2, -1).sum(1)
        nblocks += int(mult1[u]) * int((mult2 * C3).sum())
        nnoz += int(mult1noz[u]) * int((mult2noz * C3noz).sum())
        if want_succ or want_blocks:
            for v in np.nonzero(C3)[0]:
                t2 = int(u2[v])
                if want_succ:
                    for f, e in zip(F3[v][M3[v]].tolist(), E3[v][M3[v]].tolist()):
                        res["succ"][(int(t1), t2, f)] = e
                if want_blocks:
                    firsts = [realise(F1, j, a, b) for j, a, b in zip(*np.nonzero(F1 == t1))]
                    seconds = [realise(F2u, j, a, b) for j, a, b in zip(*np.nonzero(F2u == u2[v]))]
                    lasts = [realise(F3, j, a, b) for j, a, b in zip(*np.nonzero(M3[v]))]
                    for g1 in firsts:
                        for g2 in seconds:
                            for g3 in lasts:
                                res["blocks"].append((g1, g2, g3))
    if nblocks:
        res["m"] = 3
        res["nblocks"] = nblocks
        res["nz"] = nblocks - nnoz
    return res


def brute_blocks(D, W, bound, leap, tables=ALL16):
    """Plain brute force over all lists of gates, in pure Python, for cross-checks.
    Returns (m, sorted list of blocks)."""
    FULL = D.FULL

    def gfun(tt, ta, tb):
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

    def rec(cur, prefix, m, out):
        nn = len(cur)
        for a in range(nn):
            for b in range(nn):
                for tt in tables:
                    t = gfun(tt, cur[a], cur[b])
                    if len(prefix) == m - 1:
                        if D.err(t) <= bound:
                            out.append(prefix + ((tt, a, b),))
                    else:
                        rec(cur + [t], prefix + ((tt, a, b),), m, out)

    for m in range(1, leap + 1):
        out = []
        rec(list(W), (), m, out)
        if out:
            return m, sorted(out)
    return 0, []


def extend(D, W, block):
    """Wire functions after appending the gates of `block` (a list of (tt, a, b))."""
    W = list(W)
    FULL = D.FULL
    for tt, a, b in block:
        ta, tb = W[a], W[b]
        r = 0
        if tt & 1:
            r |= ~ta & ~tb
        if tt & 2:
            r |= ta & ~tb
        if tt & 4:
            r |= ~ta & tb
        if tt & 8:
            r |= ta & tb
        W.append(r & FULL)
    return W


def explore(D, leap, tables=ALL16, theta=1, zset=(), max_states=None, on_state=None):
    """Every stage that any growth run on D can reach (any rule for the blocks).

    A state is (the set of the gate functions restricted to the data points, L).  The set of
    admissible blocks, and which of them point to which inputs, depend on the circuit only
    through this.  For each state one circuit is kept (full functions), from which the
    functions of the successors' gates on all inputs are computed.
    """
    L0, best = D.best_trivial()
    zset = set(zset)
    res = {"states": 0, "stages": 0, "blocks": 0, "z_blocks": 0, "len": {1: 0, 2: 0, 3: 0},
           "fit_states": 0, "stuck_states": 0, "hyp_dep_z": 0, "gate_dep_z": 0,
           "max_gates": 0, "truncated": 0, "L0": L0,
           "h0_best": [nm for nm, _ in best],
           "h0_dep_z": [nm for nm, t in best if any(D.depends(t, i) for i in zset)]}
    seen = set()
    stack = [((frozenset(), L0), list(D.X))]
    while stack:
        key, W = stack.pop()
        if key in seen:
            continue
        if max_states is not None and res["states"] >= max_states:
            res["truncated"] = 1
            break
        seen.add(key)
        gt, L = key
        res["states"] += 1
        res["max_gates"] = max(res["max_gates"], len(W) - D.k)
        if on_state is not None:
            on_state(W, L)
        if L == 0:
            res["fit_states"] += 1
            continue
        st = stage(D, W, L - theta, leap, tables, zset)
        if st["m"] == 0:
            res["stuck_states"] += 1
            continue
        res["stages"] += 1
        res["len"][st["m"]] += 1
        res["blocks"] += st["nblocks"]
        res["z_blocks"] += st["nz"]
        for ts, e in st["succ"].items():
            assert e <= L - theta
            if any(D.depends(ts[-1], i) for i in zset):
                res["hyp_dep_z"] += 1
            if any(D.depends(t, i) for t in ts for i in zset):
                res["gate_dep_z"] += 1
            nk = (gt | frozenset(t & D.dmask for t in ts), e)
            if nk not in seen:
                stack.append((nk, W + list(ts)))
    return res
