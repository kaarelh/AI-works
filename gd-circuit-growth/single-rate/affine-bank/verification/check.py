"""Finite checks of the affine features, angular example and SQ calculation.

Needs NumPy. These checks exercise algebra and finite examples only.
"""
from itertools import product, permutations
from math import comb, pi
import numpy as np

rng = np.random.default_rng(61077)


def cube(d):
    return np.array(list(product((-1, 1), repeat=d)), dtype=float)


def walsh(x):
    d = x.shape[1]
    return np.column_stack([
        np.prod(x[:, [i for i in range(d) if key >> i & 1]], axis=1)
        for key in range(2**d)
    ])


def match(actual, expected):
    np.testing.assert_allclose(actual, expected, atol=2e-10, rtol=2e-10)


def scores():
    d, order = 7, 3
    x = cube(d)
    m = len(x)
    chars = walsh(x)
    levels = np.array([i.bit_count() for i in range(m)])
    f = rng.choice([-1., 1.], size=m)
    hat = f @ chars / m
    keep = levels <= order + 1
    f_low = chars[:, keep] @ hat[keep]
    y1 = np.column_stack((np.ones(m), x))
    weights = 1 + x @ x.T
    power = x @ x.T / d

    a = np.column_stack([hat[np.arange(m) ^ (1 << i)] for i in range(d)])
    match((weights * f) @ chars / m, hat + x @ a.T)
    orth, _ = np.linalg.qr(rng.standard_normal((d, 2)))
    proj = orth @ orth.T
    u = chars[:, levels <= 2] @ rng.standard_normal(sum(levels <= 2))
    c = ((x.T * (u * f)) @ x) / m
    match(np.trace(c @ (np.eye(d) - proj)) / d,
          np.mean(u * f * (1 - np.sum((x @ orth)**2, axis=1) / d)))
    print("Walsh measurement matrix and trace identity checked")

    # Finite Hermite expansion with an illustrative positive tensor law.
    nodes, ws = np.polynomial.hermite.hermgauss(80)
    nodes, ws = nodes * np.sqrt(2.), ws / np.sqrt(pi)
    kap = np.array([0.6, 0.2, 0.12, 0.05])

    def hermites(v):
        p = [np.ones_like(v), v]
        for j in range(1, order):
            p.append((v*p[-1] - np.sqrt(j)*p[-2])/np.sqrt(j+1))
        return np.array(p)

    def draw():
        co = hermites(nodes) @ (ws / np.cosh(rng.normal() + nodes)**2)
        pol = hermites(x @ rng.normal(size=d) / np.sqrt(d))
        tensors = [np.ones((m, 1))]
        for _ in range(order):
            tensors.append((tensors[-1][:, :, None]*x[:, None, :]).reshape(m, -1))
        field = np.zeros(m)
        for l, tensor in enumerate(tensors):
            tensor = tensor * np.sqrt(kap[l] / d**l)
            match(tensor @ tensor.T, kap[l] * power**l)
            term = tensor @ rng.normal(size=tensor.shape[1])
            field += term * (co[:order+1-l] @ pol[:order+1-l])
        match((field @ chars / m)[levels > order], 0.)
        score = y1 @ (y1.T @ (f_low * field) / m)
        match(score, weights @ (f * field) / m)
        return np.where(score >= 0, 1., -1.)

    bank = np.column_stack([draw() * draw(), draw(), draw(), np.ones(m)]) / 2
    print("Gaussian tensor covariances and affine-score truncation checked")
    time = 25.
    k = bank @ bank.T / m
    v = np.linalg.solve(bank.T @ bank / m + np.eye(4) / time, bank.T @ f / m)
    loss = np.mean((f - bank @ v)**2) + v @ v / time
    match(loss, f @ np.linalg.solve(np.eye(m) + time*k, f) / m)
    print("Primal ridge loss and population resolvent checked")


def angular():
    for order in (1, 3, 7, 11):
        angles = (np.arange(80*order)+.5) * 2*pi / (80*order)
        steps = np.arange(order)
        value = np.sign(np.sin(angles[:, None] - steps*pi/order)) @ (-1.)**steps
        match(value, np.sign(np.sin(order*angles)))
        delta = .15
        z = 1.25 * np.exp(1j*angles)
        h = np.imag(z**order) / (abs(z)**2+delta**2)**(order/2)
        smooth = h / np.sqrt(h*h + delta**2)
        for j in range(order):
            match(smooth @ np.exp(1j*j*angles) / len(angles), 0.)
    print("Angular staircase and vanishing low harmonics checked")

    # Two auxiliary parities of size two encode a uniform four-point grid.
    x = cube(4)
    w = x[:, 0] * x[:, 1]/2 + x[:, 2] * x[:, 3]/4
    for value in np.linspace(-1., 1., 129):
        bits = np.where(w + value == 0., np.sign(w), np.sign(w + value))
        assert abs(bits.mean() - value) <= .25 + 1e-12
        match(bits @ x / len(x), 0.)
    print("Auxiliary parity rounding and exact one-bit cancellation checked")


def orbit():
    d = 5
    x = cube(d)
    m = len(x)
    chars = walsh(x)
    levels = np.array([i.bit_count() for i in range(m)])
    h = np.sin(x @ rng.standard_normal(d))
    hard = (x[:, 0] != x[:, 1]) * x[:, 2]*x[:, 3]*x[:, 4]
    c, b = h @ chars / m, hard @ chars / m
    expected = sum(np.sum(c[levels == j]**2)*np.sum(b[levels == j]**2)
                   / comb(d, j) for j in range(d+1))
    weights = 2**np.arange(d-1, -1, -1)
    values = []
    for perm in permutations(range(d)):
        signed = x[:, perm][None, :, :] * x[:, None, :]
        indices = ((signed + 1)/2 @ weights).astype(int)
        values.extend((hard[indices] @ h / m)**2)
    match(np.mean(values), expected)
    print("One-round query orbit identity checked on all 3840 signed permutations")


if __name__ == "__main__":
    scores()
    angular()
    orbit()
