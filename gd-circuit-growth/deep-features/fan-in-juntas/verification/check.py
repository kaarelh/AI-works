"""Finite checks for the partition, its moment identity and both GD models.

Uses Python 3 and NumPy. No simulation of asymptotic rates or constants.
"""
from itertools import product
from collections import Counter
import numpy as np


def cube(k):
    return np.array(list(product([-1., 1.], repeat=k)))


def refine(X, y):
    groups = np.zeros(len(X), dtype=int)
    history = []
    while True:
        cells = np.unique(groups)
        cuts = [groups]
        for i in cells:
            A = groups == i
            cuts.append(X @ X[A].sum(axis=0))
            cuts.append(X @ (X[A].T @ y[A]))
        nxt = np.unique(np.stack(cuts, axis=1), axis=0, return_inverse=True)[1].ravel()
        if np.unique(nxt).size == len(cells):
            break
        groups = nxt
        history.append(len(np.unique(groups)))
    fitted = np.zeros_like(y)
    for i in np.unique(groups):
        A = groups == i
        fitted[A] = y[A].mean()
        assert np.allclose(X[A].T @ (y[A]-fitted[A]), 0)
    return history, ((fitted-y)**2).mean(), groups


def partition():
    X = cube(9)
    s, y = X[:, :8].sum(axis=1), X[:, -1]
    f = np.where(abs(s) == 2, np.sign(s),
                 np.where(np.isin(abs(s), [0, 8]), y, -y))
    assert np.allclose(X.T @ f/len(X), [7/64]*8+[0])
    h, err, _ = refine(X, f)
    assert h == [9, 18] and err == 0
    assert refine(X, X[:, 0]*X[:, 1])[:2] == ([], 1.)
    print("Nine-bit example refines to 9 then 18 cells. Pair parity stays in one cell.")
    X = cube(3)
    c = Counter()
    for table in product([-1., 1.], repeat=len(X)):
        hist, err, _ = refine(X, np.array(table))
        c[(len(hist), bool(err < 1e-9))] += 1
    print("All 256 three-bit rules satisfy the last-cell moment identity.")
    print("Counts by (rounds, zero error):", dict(sorted(c.items())))


def check_gradient():
    rng = np.random.default_rng(4402)
    m, d, n = 9, 4, 13
    X = rng.choice([-1., 1.], size=(d, n))
    Z = rng.normal(size=(m, n))
    Y = rng.choice([-1., 1.], size=n)
    for aux in [False, True]:
        data = np.vstack((X, Z)) if aux else X
        raw = [rng.normal(size=(m, len(data)))/np.sqrt(d),
               rng.normal(size=m), rng.normal(size=(m, m)),
               rng.normal(size=m), rng.normal(size=m)]
        def evaluate(w):
            W, b, U, c, a = w
            V = U/np.sqrt(m)
            h = np.tanh(W @ data + b[:, None])
            H = np.tanh(V @ h + c[:, None])
            e = Y - a @ H/m
            q2 = a[:, None]*(1-H**2)*e
            q1 = (V.T @ q2)*(1-h**2)
            increments = [q1 @ data.T/n, q1.mean(axis=1),
                          q2 @ h.T/(np.sqrt(m)*n), q2.mean(axis=1), H @ e/n]
            return e @ e/(2*n), increments
        _, inc = evaluate(raw)
        for j, v in enumerate(raw):
            T = rng.normal(size=v.shape)
            def at(dz):
                temp = list(raw)
                temp[j] = v + dz*T
                return evaluate(temp)[0]
            assert abs((at(1e-6)-at(-1e-6))/2e-6 + (inc[j]*T).sum()/m) < 1e-7
    print("All raw gradient factors checked with and without extra Gaussian inputs.")


def insertion():
    # Integrate q(X,Z) = g(X) C Z exactly over independent signs on a small cube.
    # The inserted discrepancy after the linear correction is determined by
    # degree-two Fourier coefficients of g.
    X = cube(6)
    rng = np.random.default_rng(274)
    G = rng.normal(size=(13, 6))/np.sqrt(6)
    C = rng.normal(size=(5, 13))
    g = rng.normal(size=len(X))
    direct = (C @ G @ X.T)*g
    left = direct @ X/len(X) - g.mean()*C @ G
    second = (X.T*g) @ X/len(X)
    np.fill_diagonal(second, 0)
    assert np.allclose(left, C @ G @ second)
    print("The linear noise correction leaves exactly the degree-two Fourier matrix.")


if __name__ == "__main__":
    partition()
    check_gradient()
    insertion()
