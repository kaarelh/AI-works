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


def calculus():
    rng = np.random.default_rng(883)
    m, M, d, n = 4, 7, 6, 11
    beta, gamma = 0.02, 3.1
    x = rng.choice([-1., 1.], size=(n, d))
    y = rng.choice([-1., 1.], size=n)
    W = rng.normal(size=(m, d)) / np.sqrt(d)
    b = rng.normal(size=m)
    U = rng.normal(size=(M, m))
    c = rng.normal(size=M)
    a = rng.normal(size=M)
    eta = beta * M / gamma**2

    def forward():
        h = np.tanh(x @ W.T + b)
        g = np.tanh(h @ U.T / np.sqrt(m) + c)
        return h, g, y - gamma * (g @ a) / M

    def loss():
        return np.mean(forward()[-1] ** 2) / 2

    h, g, r = forward()
    delta_a = beta * (r @ g) / (n * gamma)
    delta_c = beta / gamma * r[:, None] * a * (1 - g ** 2)
    delta_U = delta_c.T @ h / n / np.sqrt(m)
    DG = ((1 - g ** 2) * a) @ U / np.sqrt(M)
    delta_b = beta * np.sqrt(M / m) / gamma * r[:, None] * (1 - h ** 2) * DG
    deltas = [(W, delta_b.T @ x / n), (b, delta_b.mean(axis=0)),
              (U, delta_U), (c, delta_c.mean(axis=0)), (a, delta_a)]
    eps = 1.e-5
    for arr, predicted in deltas:
        for ij in np.ndindex(arr.shape):
            val = arr[ij]
            arr[ij] = val + eps
            high = loss()
            arr[ij] = val - eps
            low = loss()
            arr[ij] = val
            measured = -eta * (high - low) / (2 * eps)
            assert abs(measured - predicted[ij]) < 1.e-9
    print('simultaneous gradient updates in all five arrays passed')


if __name__ == '__main__':
    cases()
    check_force()
    calculus()
