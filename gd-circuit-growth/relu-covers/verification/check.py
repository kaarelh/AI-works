#!/usr/bin/env python3
"""Deterministic numerical regression checks, not proofs. Python 3, stdlib only."""
from itertools import product
from math import exp, floor, log, prod, sqrt
from random import Random


def dot(x, y):
    return sum(a * b for a, b in zip(x, y))


def fixture(d, k, m, seed, force=False):
    rng = Random(seed)
    bits = list(product((-1, 1), repeat=d))
    z = [[1.] + [float(b == s) / sqrt(d) for b in x for s in (-1, 1)] for x in bits]
    y = [prod(x[:k]) for x in bits]
    rows = []
    for j in range(m):
        mask = [rng.random() < 1 / (2 * d) for _ in range(2 * d)]
        sign = 1 if rng.random() < .5 else -1
        if force and j < 2**k:  # deterministic cover only in the parity test
            word = [1 if j >> i & 1 else -1 for i in range(k)]
            mask = [s != b for b in word for s in (-1, 1)] + [False] * (2 * (d - k))
            sign = prod(word)
        u = [0.] + [-100 * m * sqrt(d) * flag for flag in mask]
        noise = 1 / (8 * sqrt(2 * d + 1))
        w = [b + ((i == 0) + rng.uniform(-noise, noise)) / sqrt(m)
             for i, b in enumerate(u)]
        a = (sign + rng.uniform(-.125, .125)) / sqrt(m)
        term = {i for i, x in enumerate(z) if not any(f and b for f, b in zip(mask, x[1:]))}
        assert term == {i for i, x in enumerate(z) if dot(w, x) > 0}
        assert sign * a >= 7 / (8 * sqrt(m))
        rows.append((mask, term, sign, u, w, a))
    return bits, z, y, rows


def energy(rows):
    return sum(a*a + sum((r-b)**2 for r, b in zip(w, u)) for _, _, _, u, w, a in rows)/2


def training():
    # Unmodified independent draws. The fixed seed was selected for coverage.
    m = 18
    _, z, y, rows = fixture(2, 1, m, 5)
    cert = [j for j, (_, term, sign, *_) in enumerate(rows)
            if term and all(y[i] == sign for i in term)]
    covers = sum(len(rows[j][1] | rows[h][1]) == len(z) for j in cert for h in cert)
    assert covers > 0 and energy(rows) <= 4
    J = -log(covers / m**2) + 2 * log(128)
    A, eta = 0., 1/32
    for t in range(2000):
        margin = [s * sum(a * max(0., dot(w, x)) for *_, w, a in rows) for x, s in zip(z, y)]
        bad = [i for i, h in enumerate(margin) if h < 1]
        if not bad:
            break
        q = len(bad) / len(z)
        A += eta * q
        old, second, updated = energy(rows), 0., []
        for j, (mask, term, sign, u, w, a) in enumerate(rows):
            active = [i for i in bad if dot(w, z[i]) > 0]
            assert set(active) <= term
            # Compute the simultaneous gradient in raw coordinates.
            da = sum(y[i] * dot(w, z[i]) for i in active) / len(z)
            g = [sum(y[i] * z[i][l] for i in active) / len(z) for l in range(len(w))]
            wp = [b + eta * a * h for b, h in zip(w, g)]
            ap = a + eta * da
            v = [r-b for r, b in zip(w, u)]
            assert abs(da - dot(v, g)) < 1e-10
            second += (dot(v, g)**2 + a*a * dot(g, g)) / 2
            if j in cert:
                low = min(sign*a, min(dot(w, z[i]) for i in term))
                new = min(sign*ap, min(dot(wp, z[i]) for i in term))
                assert new + 1e-10 >= low * (1 + eta * len(term.intersection(bad)) / len(z))
            updated.append((mask, term, sign, u, wp, ap))
        rows = updated
        cross = 2 * eta * sum(margin[i] for i in bad) / len(z)
        assert abs(energy(rows) - (old + cross + eta**2 * second)) < 1e-9
        assert energy(rows) <= (1 + 2 * eta**2 * q) * old + 2 * eta * q + 1e-9
        assert energy(rows) <= (4 + 2*A) * exp(2*eta*A) and A <= 2*J
    else:
        raise AssertionError("No fit")
    assert 0 < t <= 32 * len(z) * 2 * J
    print(f"Independent initialization: {m} rows, {covers} ordered covers of length 2.")
    print(f"Gradient, certificate growth, energy and unit margin: {t} full-batch updates passed.")


def bounded():
    # Enumerate Bernoulli masks instead of allocating this very large width.
    d, m = 3, 7**25
    K = min(d, floor(log(m) / (12 * log(2*d+1))))
    a = 1 / ((K+.5) * sqrt(m))
    bias = (sqrt(d)/2 + 2*d*a) / (4*sqrt(d)) + 1 / (2*sqrt(m))
    onehot = [[int(v == b) for v in x for b in (-1, 1)]
              for x in product((-1, 1), repeat=d)]
    z = [[1.] + [a + v/(2*sqrt(d)) for v in h] for h in onehot]
    assert all(1 <= dot(x, y) <= 2 for x in z for y in z)
    live = 0
    for mask in product((0, 1), repeat=2*d):
        w = [bias] + [-1/(4*sqrt(d)) - b/2 for b in mask]
        base = (1 - sum(mask)/(K+.5)) / (2*sqrt(m))
        for x, h in zip(z, onehot):
            misses = dot(mask, h)
            score = dot(w, x)
            assert abs(score - (base - misses/(4*sqrt(d)))) < 1e-14
            assert (score > 0) == (sum(mask) <= K and misses == 0)
        live += any(dot(w, x) > 0 for x in z)
    assert live == 19  # empty list, 6 one-literal and 12 two-literal subcubes
    print(f"Bounded variant: all 64 masks on 8 inputs passed; {live} live unsigned types.")


def parity():
    d, k, m = 5, 3, 32
    bits, z, y, rows = fixture(d, k, m, 1, force=True)
    assert set.union(*(r[1] for r in rows[:2**k])) == set(range(len(z)))
    for fixed in (False, True):
        test = [i for i, x in enumerate(bits) if not fixed or all(v == 1 for v in x[k:])]
        low = high = 0
        for mask, _, _, _, w, a in rows:
            # Per-neuron score, readout derivative, and all first-layer derivatives.
            cols = []
            for i in test:
                h = max(0., dot(w, z[i]))
                deriv = [h] + [a * b * (h > 0) for b in z[i]]
                assert abs(a*h) <= 4/m and dot(deriv, deriv) <= 16/m
                cols.append([y[i] * v for v in [a*h] + deriv])
            peak = max(abs(sum(c)) for c in zip(*cols)) / len(test)
            if sum(any(mask[2*i:2*i+2]) for i in range(k)) < k-1:
                low += 1
                assert peak < 1e-10
            else:
                high += peak > 1e-6
        assert low and high >= 2**k
        print(f"Forced parity fixture, {len(test)} inputs: all {low} low-support rows cancel;"
              f" {high} rows have a nonzero signed mean.")


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Use Python without -O")
    training()
    bounded()
    parity()
