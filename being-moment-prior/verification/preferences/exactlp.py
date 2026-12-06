"""Exact feasibility of {A x = b, x >= 0} over the rationals (phase-1 simplex, Bland's rule).
Returns a feasible x (list of Fractions) or None.  Small problems only."""
from fractions import Fraction as Fr


def feasible(A, b):
    m = len(A)
    n = len(A[0]) if m else 0
    # make b >= 0
    rows = []
    for i in range(m):
        r = [Fr(v) for v in A[i]]
        bi = Fr(b[i])
        if bi < 0:
            r = [-v for v in r]
            bi = -bi
        rows.append(r + [Fr(0)] * m + [bi])
    for i in range(m):
        rows[i][n + i] = Fr(1)
    basis = [n + i for i in range(m)]
    # objective: minimise sum of artificials.  reduced costs row
    ncol = n + m
    cost = [Fr(0)] * n + [Fr(1)] * m

    def reduced():
        # z_j - c_j style: compute c_j - c_B B^-1 A_j using current tableau
        red = []
        for j in range(ncol):
            v = cost[j] - sum(cost[basis[i]] * rows[i][j] for i in range(m))
            red.append(v)
        return red

    while True:
        red = reduced()
        enter = None
        for j in range(ncol):
            if red[j] < 0:
                enter = j
                break
        if enter is None:
            break
        # ratio test (Bland: smallest basis index among ties)
        best = None
        leave = None
        for i in range(m):
            if rows[i][enter] > 0:
                ratio = rows[i][ncol] / rows[i][enter]
                if best is None or ratio < best or (ratio == best and basis[i] < basis[leave]):
                    best = ratio
                    leave = i
        if leave is None:
            raise RuntimeError('unbounded phase 1 (cannot happen)')
        piv = rows[leave][enter]
        rows[leave] = [v / piv for v in rows[leave]]
        for i in range(m):
            if i != leave and rows[i][enter] != 0:
                f = rows[i][enter]
                rows[i] = [vi - f * vl for vi, vl in zip(rows[i], rows[leave])]
        basis[leave] = enter
    obj = sum(cost[basis[i]] * rows[i][ncol] for i in range(m))
    if obj != 0:
        return None
    x = [Fr(0)] * n
    for i in range(m):
        if basis[i] < n:
            x[basis[i]] = rows[i][ncol]
    # verify
    for i in range(m):
        assert sum(Fr(A[i][j]) * x[j] for j in range(n)) == Fr(b[i])
    assert all(v >= 0 for v in x)
    return x
