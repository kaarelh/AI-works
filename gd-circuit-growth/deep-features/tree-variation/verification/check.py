"""Exact Fourier distributions on small trees, plus dyadic-cut tests."""
import itertools
import numpy as np


def cube(d):
    return 1 - 2 * ((np.arange(2**d)[:, None] >> np.arange(d)) & 1)


def fourier(x):
    y = x.astype(float).copy()
    step = 1
    while step < y.size:
        r = y.reshape(-1, 2 * step)
        a, b = r[:, :step].copy(), r[:, step:].copy()
        r[:, :step] = a + b
        r[:, step:] = a - b
        step *= 2
    return y / y.size


def gate(x, majority):
    if majority:
        return np.sign(x.sum(axis=1))
    return np.where(x[:, 0] == 1, x[:, 1], -x[:, 2])


def check(bottom, top):
    w = cube(3)
    x = cube(9)
    y = np.stack([gate(x[:, 3*i:3*i+3], bottom) for i in range(3)], axis=1)
    target = gate(y, top)
    t = fourier(target)
    marked = (x[:, ::3] < 0).sum(1)
    law = np.bincount(marked, weights=t**2)
    p = np.mean(gate(w, bottom) != gate(w * [-1, 1, 1], bottom))
    pred = np.zeros(4)
    for coef, row in zip(fourier(gate(w, top)), w):
        u = np.array([1.])
        for _ in range(sum(row < 0)):
            u = np.convolve(u, [1-p, p])
        pred[:len(u)] += coef**2 * u
    assert np.allclose(law, pred)
    assert np.isclose(np.sum(t**2), 1)
    for r in range(3):
        projected = 512 * fourier(t * (marked > r))
        max_corr = 0
        for batch in range(0, 3**9, 256):
            ids = np.arange(batch, min(batch + 256, 3**9))[:, None]
            weights = (ids // 3**np.arange(9)) % 3 - 1
            order = np.argsort(weights @ x.T, axis=1)
            max_corr = max(max_corr, abs(projected[order].cumsum(1)).max() / len(x))
        assert max_corr <= 4 * p**((r+1)/2) + 1e-12
    print(f"majority bottom={bottom}, top={top}, law={law}")


for pair in itertools.product((True, False), repeat=2):
    check(*pair)
print("All marked Fourier laws and threshold bounds passed.")
