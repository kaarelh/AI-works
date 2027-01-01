"""Numerical checks for the finite test. Python 3 and NumPy."""
from itertools import product
from math import sqrt, factorial
import numpy as np
from numpy.polynomial.hermite_e import hermegauss

# Each column is a class or a subset of {0,1,2}, in bit-mask order.
x = np.array(list(product((-1., 1.), repeat=3)))
f = x.prod(axis=1)
masks = [1, 2, 4]
pairs = [7 ^ i for i in masks]
nodes, weights = hermegauss(48)
weights = weights / weights.sum()


def old(P, variance):
    """Taylor calculus with t_i**2 = 0. Return tanh and derivative."""
    sm = np.zeros((5, len(P)))
    for t, w in zip(nodes, weights):
        h = np.tanh(P[:, 0] + sqrt(variance)*t)
        m = 1-h*h
        sm[0] += w*h
        sm[1] += w*m
        sm[2] -= w*2*h*m
        sm[3] += w*m*(6*h*h - 2)
        sm[4] += w*h*m*(16 - 24*h*h)
    out = []
    for j in [0, 1]:
        a, b, c, d = sm[j:j+4]
        r = np.empty_like(P)
        r[:, 0] = a
        for k in masks:
            r[:, k] = b*P[:, k]
        for k in pairs:
            i, l = [i for i in masks if k & i]
            r[:, k] = b*P[:, k] + c*P[:, i]*P[:, l]
        r[:, 7] = b*P[:, 7] + d*P[:, masks].prod(axis=1)
        for i in masks:
            r[:, 7] += c*P[:, i]*P[:, 7 ^ i]
        out.append(r)
    return out


def multiply(A, B):
    C = np.zeros_like(A)
    for k in range(8):
        for j in range(8):
            if k & j == j:
                C[:, k] += A[:, j]*B[:, k ^ j]
    return C


class Gram:
    """Generate Gaussian blocks with the given empirical second moments.

    QR also supplies the projection isometry. Changing the basis
    within the old columns is harmless because their span is used.
    """
    def __init__(self, n, rng):
        self.rng = rng
        self.X = np.zeros((n, 0))
        self.Z = np.zeros((n, 0))

    def draw(self, B):
        coord = self.X.T @ B
        Q, R = np.linalg.qr(B - self.X @ coord)
        G = self.rng.normal(size=B.shape)
        U = np.linalg.qr(G - self.Z @ (self.Z.T @ G))[0]
        out = self.Z @ coord + U @ R
        self.X = np.column_stack((self.X, Q))
        self.Z = np.column_stack((self.Z, U))
        assert np.allclose(out.T @ out, B.T @ B, atol=1e-8)
        return out

    def response(self, B):
        return self.X @ (self.Z.T @ B)


def calculate(lambdas, seed=131, n=65536):
    """Approximate the finite construction with all relevant bits retained."""
    rng = np.random.default_rng(seed)
    H = len(lambdas)+1
    sd = [0., 0.] + list(lambdas)
    b = rng.normal(size=(H+1, n))
    a = rng.normal(size=n)
    P = np.zeros((n, 8))
    P[:, 0] = b[1]
    P[:, masks] = rng.normal(size=(n, 3))
    Z = [Gram(n, rng) for _ in range(H+1)]
    Y = [Gram(n, rng) for _ in range(H+1)]
    masks_old = [None]
    residual = 1.
    for l in range(1, H+1):
        if l > 1:
            P = sd[l]*Z[l].draw(features)
            P[:, 0] += b[l]
        features, D = old(P, residual)
        masks_old.append(D)
        if l < H:
            residual = sd[l+1]**2*np.mean(1-D[:, 0]-features[:, 0]**2)
            assert residual >= 0
    Q = masks_old[H]*a[:, None]
    for l in range(H, 1, -1):
        G = sd[l]*Y[l-1].draw(Q)
        Q = multiply(masks_old[l-1], G)

    phi = [None, np.sign(Q[:, pairs] @ x.T)]
    for l in range(2, H+1):
        if l == 2:
            fresh = Z[l].draw(phi[1][:, 4:])
            fresh = np.column_stack((-fresh[:, ::-1], fresh))
        else:
            fresh = Z[l].draw(phi[l-1])
        arg = b[l, :, None] + sd[l]*(fresh + Y[l-1].response(phi[l-1]))
        phi.append(np.tanh(arg))
    q = [None]*(H+1)
    q[H] = (1-phi[H]**2)*a[:, None]
    for l in range(H, 2, -1):
        g = sd[l]*(Y[l-1].draw(q[l]) + Z[l].response(q[l]))
        q[l-1] = (1-phi[l-1]**2)*g

    S = phi[1]
    for l in range(2, H+1):
        C = 1 + (phi[l-1].T @ S)/n
        A = (f/8) @ C
        S = np.sign(q[l] @ ((f/8)[:, None]*C))
    print(f"depth {H}, factors {lambdas}, min/max f(u) A_(H-1)(u): "
          f"{(f*A).min():.6g}, {(f*A).max():.6g}")
    return f*A


def base():
    rng = np.random.default_rng(2512)
    w = rng.normal(size=(250000, 3))
    signs = np.sign((w*w.sum(axis=1, keepdims=True) - w*w).sum(axis=1))
    theory = 1-2/sqrt(3)
    print(f"mean quadratic sign: {signs.mean():.6f}, exact {theory:.6f}")
    assert abs(signs.mean() - theory) < 0.008
    # Check coefficient arithmetic and the anisotropic sign identity.
    P = np.zeros((len(w), 8))
    P[:, masks] = w
    result = multiply(multiply(P, P), P)[:, 7]
    assert np.allclose(result, factorial(3)*w.prod(axis=1))
    for u, y in zip(x, f):
        v = w*u
        cross = (v[:, [1,2,0]]*v[:, [2,0,1]]) @ u
        assert np.array_equal(np.sign(cross), y*signs)


if __name__ == "__main__":
    base()
    for args in [[0.01, 1.], [0.03, 0.003, 1.]]:
        assert np.min(calculate(args)) > 0
    print("Numerical checks only. The theorem is asymptotic.")
