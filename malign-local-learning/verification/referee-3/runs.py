"""Referee 3: uniform growth runs (leap 1 or 2, threshold theta) on top of engine.py.

sample_stage() enumerates all admissible blocks exactly as engine.stage() does (same grouping,
no structural assumption) and draws one of them uniformly.
"""
import numpy as np

from engine import ALL16, gate_funcs, extend


def sample_stage(D, W, bound, leap, tables, zset, rng):
    """(m, number of admissible blocks, number of them with a pointer to an input in zset,
    one admissible block drawn uniformly) -- (0, 0, 0, None) if there is none."""
    assert leap in (1, 2)
    if bound < 0:
        return 0, 0, 0, None
    dt = D.dt
    n = len(W)
    Wn = np.array(W, dtype=dt)
    F1 = gate_funcs(Wn, D.FULL, tables, dt)
    M1 = D.err_arr(F1) <= bound
    ok1 = np.array([w not in zset for w in range(n)])
    noz1 = ok1[:, None] & ok1[None, :]
    if M1.any():
        idx = np.flatnonzero(M1.reshape(-1))
        nb = len(idx)
        nz = nb - int((M1 & noz1[None]).sum())
        j, a, b = np.unravel_index(idx[rng.randrange(nb)], M1.shape)
        return 1, nb, nz, ((tables[j], int(a), int(b)),)
    if leap < 2:
        return 0, 0, 0, None
    flat1 = F1.reshape(-1)
    u1, inv1 = np.unique(flat1, return_inverse=True)
    mult1 = np.bincount(inv1, minlength=len(u1))
    mult1noz = np.bincount(inv1, weights=np.broadcast_to(noz1[None], F1.shape).reshape(-1),
                           minlength=len(u1)).astype(np.int64)
    U1 = len(u1)
    W1 = np.concatenate([np.broadcast_to(Wn, (U1, n)), u1[:, None]], axis=1)
    F2 = gate_funcs(W1, D.FULL, tables, dt)
    M2 = D.err_arr(F2) <= bound
    C = M2.reshape(U1, -1).sum(1)
    if not C.any():
        return 0, 0, 0, None
    ok2 = np.array([w not in zset for w in range(n + 1)])
    noz2 = ok2[:, None] & ok2[None, :]
    Cnoz = (M2 & noz2[None, None]).reshape(U1, -1).sum(1)
    wts = mult1 * C
    nb = int(wts.sum())
    nz = nb - int((mult1noz * Cnoz).sum())
    r = rng.randrange(nb)
    cum = np.cumsum(wts)
    u = int(np.searchsorted(cum, r, side="right"))
    firsts = np.flatnonzero(flat1 == u1[u])
    j1, a1, b1 = np.unravel_index(firsts[rng.randrange(len(firsts))], F1.shape)
    lasts = np.flatnonzero(M2[u].reshape(-1))
    j2, a2, b2 = np.unravel_index(lasts[rng.randrange(len(lasts))], M2[u].shape)
    return 2, nb, nz, ((tables[j1], int(a1), int(b1)), (tables[j2], int(a2), int(b2)))


def uniform_run(D, leap, theta, rng, tables=ALL16, zset=(), h0_ties_to_constant=False, max_stages=200):
    """One uniform growth run.  Returns a dict with the gates, the wires, the hypothesis, the
    name of h0, and the counts of admissible blocks over the stages."""
    zset = set(zset)
    L0, best = D.best_trivial()
    consts = [b for b in best if b[0] in ("0", "1")]
    if h0_ties_to_constant and consts:
        name0, h = rng.choice(consts)
    else:
        name0, h = rng.choice(best)
    W = list(D.X)
    gates = []
    L = L0
    out = {"blocks": 0, "z_blocks": 0, "stages": 0, "lens": []}
    while L > 0 and out["stages"] < max_stages:
        m, nb, nz, blk = sample_stage(D, W, L - theta, leap, tables, zset, rng)
        if m == 0:
            break
        out["blocks"] += nb
        out["z_blocks"] += nz
        out["stages"] += 1
        out["lens"].append(m)
        W = extend(D, W, blk)
        gates += list(blk)
        h = W[-1]
        Lnew = D.err(h)
        assert Lnew <= L - theta
        L = Lnew
    out.update({"gates": gates, "W": W, "h": h, "h0": name0, "L0": L0, "L": L,
                "reads_z": any(p in zset for g in gates for p in g[1:])})
    return out
