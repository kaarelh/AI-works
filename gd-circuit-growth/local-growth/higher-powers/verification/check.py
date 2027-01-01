"""Finite checks for the degree cutoff and the projected upper flow."""
from itertools import combinations, product
from math import factorial
import numpy as np


def check_spectrum(d=7):
    # For each pure Hermite kernel (x^T y/d)^j, y=1, compare all
    # unnormalized Walsh transforms to exact counts for the parity walk.
    signs = tuple(product((-1, 1), repeat=d))
    masks = [s for l in range(d+1) for s in combinations(range(d), l)]
    counts = {(): 1}
    for j in range(10):
        for s in masks:
            transform = sum(sum(x)**j * int(np.prod([x[i] for i in s]))
                            for x in signs)
            assert transform == 2**d * counts.get(s, 0)
            if j == len(s):
                assert counts.get(s, 0) == factorial(j)
        updated = {}
        for s, c in counts.items():
            for i in range(d):
                u = tuple(sorted(set(s) ^ {i}))
                updated[u] = updated.get(u, 0) + c
        assert sum(updated.values()) == d**(j+1)
        counts = updated
    print("Exact Walsh and parity-walk identities through power 9 passed.")


def check_upper(H, m=8, D=3):
    rng = np.random.default_rng(100+H)
    data = [rng.standard_normal((m, m))/np.sqrt(m) for _ in range(H-1)]
    data.append(rng.standard_normal(m)/np.sqrt(m))
    S = np.linalg.qr(rng.normal(size=(m, D)))[0]

    def vstack(values):
        return np.concatenate([x.reshape(-1) for x in values])

    def coeff(values):
        v = values[-1]
        for u in values[-2::-1]:
            v = u.T @ v
        return v

    b = coeff(data)
    def jt(v):
        previous = v
        result = []
        for i in range(H-1):
            result.append(np.outer(coeff(data[i+1:]), previous))
            previous = data[i] @ previous
        result.append(previous)
        return result

    J = np.vstack([vstack(jt(v)) for v in np.eye(m)])
    direction = [rng.standard_normal(x.shape) for x in data]
    delta = 1e-5
    diff = (coeff([x+delta*y for x,y in zip(data,direction)]) -
            coeff([x-delta*y for x,y in zip(data,direction)]))/(2*delta)
    assert np.linalg.norm(diff-J@vstack(direction)) < 1e-6

    # Balance derivatives and the multiplicative gradient estimate.
    flow = [-v for v in jt(b)]
    prod = 1.
    for v,du in zip(data,flow):
        assert abs(np.sum(v*du)+b@b)<1e-10
        prod *= np.linalg.norm(du)
    assert prod+1e-12 >= np.linalg.norm(b)**(2*H-1)
    for i in range(H-1):
        V, v = data[i:i+2]
        Z, z = flow[i:i+2]
        if v.ndim == 1:
            v = v[None, :]
            z = z[None, :]
        assert np.linalg.norm(Z@V.T+V@Z.T-z.T@v-v.T@z)<1e-10

    # The correction is a right inverse and its complement is orthogonal.
    G = S.T@J
    N = G.T @ np.linalg.inv(G@G.T)
    P = np.eye(J.shape[1])-N@G
    assert np.linalg.norm(G@N-np.eye(D))<1e-10
    assert np.linalg.norm(P@P-P)+np.linalg.norm(P-P.T)<1e-10
    assert np.linalg.norm(P@G.T)<1e-10
    print("Upper depth", H, "gradient, balances and projection passed.")


if __name__ == "__main__":
    check_spectrum()
    for depth in range(1, 7):
        check_upper(depth)
