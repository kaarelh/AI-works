"""Linear programs for the distance recursion and a finite deletion check."""
from itertools import product
import numpy as np
from scipy.optimize import linprog


def dist(A, B, steps, full):
    n = len(B)
    D = [np.zeros((n, n))]
    eye = np.eye(n)
    constraints = np.vstack([x-y for x in eye for y in eye])
    for k in range(steps):
        old = D[-1]
        arr = np.zeros_like(old)
        for i in range(n):
            for j in range(i):
                for T in ((B, A) if k and full else (B,)):
                    r = linprog(T[i]-T[j], A_ub=constraints, b_ub=old.ravel(),
                                bounds=(-1., 1.), method="highs")
                    assert r.success
                    arr[i, j] = max(arr[i, j], -r.fun)
                arr[j, i] = arr[i, j]
        assert np.all(arr + 1e-8 >= old)
        assert all(np.all(arr[:, i, None]+arr[i, :] >= arr-1e-8)
                   for i in range(n))
        D.append(arr)
    return D


def examples():
    # The extra unweighted test matters here.
    x = np.array([0., -0.5, 0.5])
    A = (1+np.outer(x, x)) * [0.5, 0.125, 0.375]
    B = A * [1, 0, 0]
    D = dist(A, B, 2, True)
    assert np.allclose(D[1], 0)
    assert np.allclose(D[2], abs(x[:, None]-x)/8)
    assert np.allclose(dist(A, B, 3, False)[-1], 0)
    print("zero-label example, second round")
    print(D[2])
    # A selector shows that exact symmetries can preserve
    # hidden label differences despite a nonzero initial signal.
    x = np.array(list(product([-1., 1.], repeat=3)))
    y = (x[:, 0]+x[:, 1]+x[:, 0]*x[:, 2]-x[:, 1]*x[:, 2]+2)/4
    A = (1+x@x.T/12)/len(x)
    B = A*y
    D = dist(A, B, 3, True)
    cross = y[:, None] != y
    for t, M in enumerate(D):
        print("round", t, "undistinguished ordered opposite pairs",
              int(np.sum(cross & (M < 1e-9))))
    assert np.any(D[1][cross] < 1e-9)
    assert np.any(D[3][cross] < 1e-9)
    # A different rule is learned in two rounds.
    y = np.array([0,0,0,1,1,0,0,1])
    D = dist(A, A*y, 2, True)
    cross = y[:, None] != y
    assert np.any(D[1][cross] < 1e-9)
    assert np.all(D[2][cross] > 1e-9)
    print("second truth table, all opposite pairs separated in round 2")


def matrix_check():
    # Adaptive forward/transpose observations, and the stability
    # comparison when the same matrix is visited in both directions.
    rng = np.random.default_rng(130813)
    m = 1024
    W = rng.normal(size=(m, m))/np.sqrt(m)
    x = rng.normal(size=m)
    rows = np.arange(5)
    V = W.copy()
    V[rows] = 0

    def run(M):
        h = x.copy()
        queries = [h]
        for _ in range(4):
            a = M@h
            h = np.tanh(M.T@np.tanh(a))
            queries.append(h)
        return np.array(queries).T

    Q, R = run(W), run(V)
    basis = np.linalg.qr(Q)[0]
    vals = np.linalg.svd(W@basis, compute_uv=False)
    print("minimum observed singular value", f"{min(vals):.5f}")
    assert min(vals) > 0.05
    assert np.allclose(Q[:, 0], R[:, 0])
    print("query RMS movements", " ".join(f"{v:.5f}" for v in
                                         np.sqrt(((Q-R)**2).mean(axis=0))))
    # The deleted rows can be restored by response plus query error.
    for q, r in zip(Q.T, R.T):
        assert np.linalg.norm((W@q)[rows]) <= (
            np.linalg.norm((W@r)[rows]) + 4*np.linalg.norm(q-r)+1e-8)


if __name__ == "__main__":
    examples()
    matrix_check()
