"""Check finite identities from the diffuse-gradient argument with NumPy."""
from itertools import combinations
from math import comb

import numpy as np


def close(a, b):
    np.testing.assert_allclose(a, b, atol=1e-10, rtol=1e-10)


def basis(d):
    x = 1 - 2 * ((np.arange(1 << d)[:, None] >> np.arange(d)) & 1)
    table = np.ones((len(x), len(x)))
    for j in range(d):
        table[:, 1 << j : 2 << j] = table[:, : 1 << j] * x[:, j, None]
    deg = np.array([i.bit_count() for i in range(1 << d)])
    return x, table, deg


def lowering(y, table, x, deg, rng):
    d = x.shape[1]
    f = y @ table / len(x)
    norm = np.linalg.norm(f * d ** (-0.5 * deg))
    v = f * d ** (-0.5 * deg) / norm
    g = np.zeros((len(x), d))
    j = np.zeros((len(x), d))
    for a in range(len(x)):
        for i in range(d):
            if (a >> i) & 1:
                j[a, i] = v[a ^ (1 << i)]
            else:
                g[a, i] = v[a | (1 << i)]
    h = rng.normal(size=d)
    coeff = (y * (x @ h)) @ table / len(x)
    close(coeff * d ** (-0.5 * deg) / norm / np.sqrt(d), g @ h + j @ h / d)
    close(np.sum(g * g), deg @ (v * v))
    return g


def check_slopes():
    rng = np.random.default_rng(921)
    d = 6
    x, table, deg = basis(d)
    pair_vote = np.sign((x[:, 0::2] * x[:, 1::2]).sum(axis=1))
    g = lowering(pair_vote, table, x, deg, rng)
    close(g.T @ g, np.eye(d) * np.sum(g * g) / d)
    y = np.where(x.sum(axis=1) > 0, 1.0, -1.0)
    lowering(y, table, x, deg, rng)
    mu = y.mean()
    v = y @ x / len(x) / mu
    h = rng.normal(size=d)
    center = y * ((x - v) @ h)
    close(center.mean(), 0)
    c2 = x.T @ (y[:, None] * x) / len(x) - mu * np.eye(d)
    close(center @ x / len(x), (mu * np.eye(d) + c2 - mu * np.outer(v, v)) @ h)
    mask = rng.normal(size=len(x))
    t = np.exp(x @ x.T / d)
    eig = t[0] @ table / len(x)
    t0, t1 = eig[[0, 1]]
    score = d * t @ (y * mask) / len(x)
    omega = (t1 / t0) * (x @ v)
    a = t0 * (y * mask).mean()
    u = d * t1 * ((y * mask) @ (x - v)) / len(x)
    coeff = score @ table / len(x)
    remainder = table[:, deg >= 2] @ coeff[deg >= 2]
    close(score / (1 + omega), d * a + x @ u + (remainder - omega * (x @ u)) / (1 + omega))
    print("Weighted lowering, pair-vote rank and mean cancellation passed.")


def check_cross():
    rng = np.random.default_rng(192)
    u = rng.normal(size=(8, 4, 7))
    v = rng.normal(size=(8, 5, 7))
    su = np.mean(u.transpose(0, 2, 1) @ u, axis=0)
    sv = np.mean(v.transpose(0, 2, 1) @ v, axis=0)
    cross = np.einsum("aik,bjk->abij", u, v)
    close(np.mean(np.sum(cross * cross, axis=(2, 3))), np.trace(su @ sv))
    g, h = u[0], v[0]
    c = g @ h.T
    cycle = sum(
        (g[:, i] @ g[:, j]) * (h[:, j] @ h[:, k]) * (g[:, k] @ g[:, l]) * (h[:, l] @ h[:, i])
        for i in range(7) for j in range(7) for k in range(7) for l in range(7)
    )
    close(cycle, np.trace(c @ c.T @ c @ c.T))
    assert abs(cycle) <= np.linalg.norm(c) ** 4 * (1 + 1e-12)
    print("Independent-copy trace identity and a length-four contraction cycle passed.")


def check_differences():
    rng = np.random.default_rng(421)
    d = 8
    x, table, deg = basis(d)
    f = rng.normal(size=len(x))
    coeff = f @ table / len(x)
    for k in range(1, 5):
        total = 0.0
        for positions in combinations(range(d), k):
            diff = f.copy()
            for i in positions:
                diff = diff[np.arange(len(x)) ^ (1 << i)] - diff
            total += (diff**2).mean()
        close(total, 4**k * sum(comb(int(l), k) * a**2 for l, a in zip(deg, coeff)))
    print("Mixed flip-difference Parseval identities through order four passed.")


def check_adjoint():
    d = 6
    x, table, deg = basis(d)
    y = np.sign(1 + x[:, 0] + x[:, 1])
    mask = 1 / np.cosh(x @ np.linspace(0.2, 0.4, d)) ** 2
    h = table[:, deg <= 2]
    test = table[:, deg <= 4]
    adjoint = test.T @ ((y * mask)[:, None] * h) / len(x)
    assert min(np.linalg.svd(adjoint, compute_uv=False)) > 1e-5
    close(adjoint.T @ np.linalg.pinv(adjoint.T), np.eye(h.shape[1]))
    print("Finite polynomial right inverse passed.")


def check_junta_identity():
    d = 7
    x, table, deg = basis(d)
    y = np.where(x.sum(axis=1) > 0, 1.0, -1.0)
    p = table[:, deg <= 3] @ (y @ table[:, deg <= 3] / len(x))
    for i in range(d):
        p_flip = p[np.arange(len(x)) ^ (1 << i)]
        a = (p + p_flip) / 2
        b = (p - p_flip) / (2 * x[:, i])
        c = (p**2 - p_flip**2) / (2 * x[:, i])
        close(c, 2 * a * b)
        close(np.mean(p**2 * b**2), np.mean(c**2) / 4 + np.mean(b**4))
    print("Low-influence derivative identity for the junta criterion passed.")


def check_scalar_recovery():
    # A dense but linearly constrained support X_1 = 1.  Use x all positive
    # and the test response T(t) = 1 + exp(t), so [t^2] T/T' = 1/2.
    d = 512
    j = np.arange(d)
    weights = np.array([comb(d - 1, int(a)) / 2 ** (d - 1) for a in j])
    s = (2 * j - d + 2) / np.sqrt(d)
    t = s / np.sqrt(d)
    affine = np.column_stack([np.ones(d), s])
    def remove(line):
        moment = affine.T @ (weights * line)
        gram = affine.T @ (weights[:, None] * affine)
        return line - affine @ np.linalg.solve(gram, moment)
    response = 1 + np.exp(t)
    scale = weights @ response / 2 - 1
    shape = response / (2 * (1 + scale))
    w = remove((np.sqrt(d) * (shape - 1)) ** 2)
    gain = 0.5 * 0.5**2 * 2
    def solve(q):
        arg = (1 + q) * shape - 1
        inv = sum(((-1)**(i + 1) / i) * (2 * arg)**i for i in range(1, 19))
        return d * (weights @ (w * inv))
    q = 0.0
    for _ in range(10):
        q -= solve(q) / gain
    assert abs(q - scale) < 1e-9
    print("Normalized profile on a support with singular affine Gram matrix recovered its missing scale.")


if __name__ == "__main__":
    check_slopes()
    check_cross()
    check_differences()
    check_adjoint()
    check_junta_identity()
    check_scalar_recovery()
