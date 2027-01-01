"""Reproduce small exact tests and the gradient normalization. Requires NumPy."""
from itertools import combinations, product
from math import gcd

import numpy as np


def indices(k, level):
    return [sum(1 << i for i in t) for t in combinations(range(k), level)]


def cube(k):
    return np.array(list(product((-1, 1), repeat=k)))


def walsh(x):
    d = x.shape[1]
    return np.column_stack([
        x[:, [i for i in range(d) if j & (1 << i)]].prod(axis=1)
        for j in range(1 << d)])


def partition(x, y):
    k = x.shape[1]
    f = walsh(x).T @ y
    level = min(mask.bit_count() for mask in np.flatnonzero(f))
    keys = []

    def scores(row, j):
        return [] if j < 0 else [
            int(f[a] + sum(row[i] * f[a ^ (1 << i)] for i in range(k)))
            for a in indices(k, j)]

    for row in x:
        v = scores(row, level - 1)
        if any(v):
            size = gcd(*v)
            keys.append(('ray', *(a // size for a in v)))
        else:
            keys.append(('tie', *scores(row, level)))
    sums = {key: [0, 0] for key in keys}
    for key, value in zip(keys, y):
        sums[key][0] += value
        sums[key][1] += 1
    predicted = np.array([sums[key][0] / sums[key][1] for key in keys])
    return level, len(sums), float(np.mean((predicted - y) ** 2))


def cases():
    x = cube(4)
    u, v, w, r = x.T
    examples = [
        ('parity', u * v * w, (3, 8, 0)),
        ('recoded parity', (1 + u * v * w) // 2, (0, 1, 0.25)),
        ('one extra bit', (u + v + (u - v) * w) // 2, (1, 6, 0)),
        ('two extra bits', (u + v + (u - v) * w * r) // 2, (1, 3, 0.5)),
    ]
    for name, y, expected in examples:
        result = partition(x, y)
        assert result == expected
        print(name, 'level, groups, MSE', *result)
    x = cube(6)
    pred = np.sign((x[:, ::2] * x[:, 1::2]).sum(axis=1))
    result = partition(x, pred)
    assert result == (2, 64, 0)
    print('majority of pairs, level, groups, MSE', *result)


def check_force():
    # The row response is an arbitrary integer function of all bits.
    x = cube(5)
    k = 3
    response = np.random.default_rng(120).integers(-7, 8, len(x))
    chars = walsh(x)
    c = chars.T @ response
    for truth in product((-1, 1), repeat=1 << k):
        labels = np.repeat(truth, 1 << (x.shape[1] - k))
        f = chars.T @ labels
        direct = len(x) * (1 + x @ x.T) @ (labels * response)
        terms = np.zeros(len(x), dtype=int)
        for a in range(1 << k):
            v = f[a] + sum(x[:, i] * f[a ^ (1 << i)] for i in range(k))
            terms += c[a] * v
            for i in range(k, x.shape[1]):
                terms += x[:, i] * f[a] * c[a | (1 << i)]
        assert np.array_equal(terms, direct)
    print('gradient score identity on 256 signed truth tables passed')


def deep_check():
    """Differentiate preactivations and loss in a four-hidden-layer network."""
    rng = np.random.default_rng(883)
    d, n = 6, 8
    widths = [5, 9, 9, 7]
    m, M = widths[0], widths[-1]
    beta, gamma = 0.02, 3.1
    X = rng.choice([-1., 1.], size=(n, d))
    y = rng.choice([-1., 1.], size=n)
    W = [rng.normal(size=(m, d)) / np.sqrt(d)]
    W += [rng.normal(size=(b, a)) for a, b in zip(widths, widths[1:])]
    b = [rng.normal(size=w) for w in widths]
    a = rng.normal(size=M)
    eta = beta * M / gamma**2

    def forward():
        hs = [np.tanh(X @ W[0].T + b[0])]
        for i in range(1, len(widths)):
            z = hs[-1] @ W[i].T / np.sqrt(widths[i - 1]) + b[i]
            hs.append(np.tanh(z))
        return hs, z, y - gamma * (hs[-1] @ a) / M

    H, Z, r = forward()
    increments = [(a, beta * (r @ H[-1]) / (n * gamma))]
    grad = (beta / gamma) * r[:, None] * a
    for i in range(len(widths) - 1, -1, -1):
        grad = grad * (1 - H[i]**2)
        prev = H[i - 1] / np.sqrt(widths[i - 1]) if i else X
        increments.extend([(W[i], grad.T @ prev / n), (b[i], grad.mean(axis=0))])
        if i:
            grad = grad @ W[i] / np.sqrt(widths[i - 1])
    eps = 1.e-5
    J = []
    for arr, predicted in increments:
        for ij in np.ndindex(arr.shape):
            val = arr[ij]
            arr[ij] = val + eps
            _, high_z, high_r = forward()
            arr[ij] = val - eps
            _, low_z, low_r = forward()
            arr[ij] = val
            measured = -eta * (high_r**2 - low_r**2).mean() / (4 * eps)
            assert abs(measured - predicted[ij]) < 1.e-9
            if all(arr is not excluded for excluded in (a, W[0], b[0])):
                J.append((high_z - low_z) / (2 * eps))
    J = np.stack(J, axis=-1)
    for p in range(n):
        for q in range(n):
            A = np.zeros((m, m))
            for i in range(1, len(widths)):
                u = H[i-1][p]
                v = H[i-1][q]
                scaled = W[i] / np.sqrt(len(u))
                A = ((1 + np.mean(u*v)) * np.eye(widths[i])
                     + (scaled * (1-u*u)) @ A @ (scaled * (1-v*v)).T)
            assert np.max(np.abs(A - J[p] @ J[q].T)) < 1.e-8
    print('four hidden layers, all parameter updates and logit Jacobian products passed')


if __name__ == '__main__':
    cases()
    check_force()
    deep_check()
