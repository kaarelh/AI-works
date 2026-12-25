"""Finite checks for the tanh SGD paper. Python 3.9+, standard library only.

The finite particle quadrature in the entropy check is intentional.
Those identities hold for any deterministic response to a forced path.
These tests exercise proof ingredients and do not prove asymptotic bounds.
"""

from itertools import product
from math import exp, isclose, log, prod, sqrt, tanh
from random import Random


def dot(x, y):
    return sum(a * b for a, b in zip(x, y))


def cube(d):
    return list(product((-1, 1), repeat=d))


def embed(x):
    return [(z / (2 * sqrt(len(x)))) for z in (*x, 1)]


def entropy_check(p, lam):
    # Enumerate ordered online paths. Use a two-point weight distribution
    # here so all paths can be summed, including paths with flipped labels.
    rng = Random(123)
    xs = cube(2)
    rows = [(rng.gauss(0, 1), [rng.gauss(0, 1) for _ in range(3)])
            for _ in range(7)]
    us = [embed(x) for x in xs]
    f = [1 if x[0] == x[1] == 1 else -1 for x in xs]
    n = 3
    atoms = list(product(range(4), (-1, 1), (0.9, 1.1)))
    fair = len(atoms) ** (-n)
    paths = []
    for transcript in product(atoms, repeat=n):
        particles, b = rows, 0.0
        probability = fair
        signed_count = [0] * 4
        for i, y, jitter in transcript:
            u = us[i]
            acts = [tanh(dot(w, u)) for _, w in particles]
            score = b + sum(a * g for (a, _), g in zip(particles, acts)) / len(rows)
            s = 0.01 * jitter * y / (1 + exp(y * score))
            assert s * y > 0
            b += s
            particles = [
                (a + s * g, [v + s * a * (1 - g * g) * h for v, h in zip(w, u)])
                for (a, w), g in zip(particles, acts)
            ]
            signed_count[i] += y
            probability *= 2 * (1 - p if y == f[i] else p)
        if probability == 0:
            continue
        scores = [b + sum(a * tanh(dot(w, u)) for a, w in particles) / len(rows)
                  for u in us]
        tau = 0.012
        signed_preds = [int(s > tau) - int(s < -tau) for s in scores]
        loss = 1 - dot(f, signed_preds) / 4
        margin_error = sum(y * s <= tau for y, s in zip(f, scores)) / 4
        assert margin_error <= loss <= 2 * margin_error
        paths.append((probability, signed_count, signed_preds, loss))

    assert isclose(sum(a[0] for a in paths), 1.0, abs_tol=1e-11)
    z = sum(prob * exp(-lam * loss) for prob, _, _, loss in paths)
    kl = expected_loss = 0.0
    g = [0.0] * 4
    h = [0.0] * 4
    for prob, signed_count, preds, loss in paths:
        q = prob * exp(-lam * loss) / z
        kl += q * log(q / fair)
        expected_loss += q * loss
        for i in range(4):
            g[i] += 4 * q * signed_count[i]
            h[i] += q * preds[i]
    if p == 0:
        assert isclose(dot(f, g) / 4, n)
        correction = -n * log(2)
    else:
        correction = -0.5 * n * log(4 * p * (1 - p))
        correction -= 0.5 * log((1 - p) / p) * dot(f, g) / 4
    value = kl + correction + lam * (1 - dot(f, h) / 4)
    assert isclose(value, -log(z), abs_tol=1e-10)
    assert isclose(expected_loss, 1 - dot(f, h) / 4, abs_tol=1e-10)


def interval_tv():
    # The exact total variation of two uniforms agrees with their missing
    # common mass. Test score differences well below the interval width.
    rng = Random(412)
    for _ in range(4000):
        rho = 10 ** rng.uniform(-5, -0.31)
        s = rng.uniform(-100, 100)
        t = s + rho * rng.uniform(-3, 3)
        a, b = sorted([1 / (1 + exp(s)), 1 / (1 + exp(t))])
        tv = 1 - max(0, (1 + rho) * a - (1 - rho) * b) / (2 * rho * b)
        assert -1e-9 <= tv <= abs(t - s) / rho + 1e-9


def exact_walsh_spectrum():
    # Unnormalized integer Walsh transform of each Gaussian overlap power.
    for d in range(1, 8):
        xs = cube(d)
        for j in range(10):
            moments = [(1 + sum(x)) ** j for x in xs]
            for mask in range(1 << d):
                degree = bin(mask).count("1")
                coefficient = sum(m * prod(x[i] for i in range(d) if mask >> i & 1)
                                  for x, m in zip(xs, moments))
                if degree > j:
                    assert coefficient == 0
                else:
                    assert coefficient >= len(xs)
                if degree:
                    assert coefficient <= sum(abs(1 + sum(x)) ** degree
                                              * (d + 1) ** max(0, j - degree) for x in xs)


def one_bit_growth():
    rng = Random(101)
    d = 5
    xs = cube(d)
    us = [embed(x) for x in xs]
    a, v = 1.3, [1.1] + [rng.uniform(-0.15, 0.15) for _ in range(d)]
    a0 = a
    r0 = a + v[0]
    clock = 0.0
    for _ in range(120):
        g = [tanh(dot(v, u)) for u in us]
        corr = sum(x[0] * y for x, y in zip(xs, g)) / len(xs)
        grad = [sum(x[0] * (1 - y * y) * u[j] for x, y, u in zip(xs, g, us))
                / len(xs) for j in range(d + 1)]
        assert isclose(grad[0], sum(1 - y * y for y in g) / (len(xs) * 2 * sqrt(d)))
        assert sqrt(dot(grad, grad)) <= 1 / (2 * sqrt(d))
        assert sqrt(dot(v, v)) <= 1.2 * sqrt(d)
        step = 0.005
        prev = a * corr
        a, v = a + step * corr, [w + step * a * z for w, z in zip(v, grad)]
        clock += step / (2 * sqrt(d))
        assert min(a, v[0]) >= exp(0.63 * clock)
        assert a + v[0] <= r0 * exp(clock) + 1e-12
        current = a * sum(x[0] * tanh(dot(v, u)) for x, u in zip(xs, us)) / len(xs)
        assert current >= prev
    assert a > a0


if __name__ == "__main__":
    for flip in (0, 0.125, 0.37):
        for scale in (0.125, 1, 10):
            entropy_check(flip, scale)
    print("Entropy, support and margin identities passed for 9 enumerated path laws.")
    interval_tv()
    print("Logistic interval coupling bound passed on 4,000 score pairs.")
    exact_walsh_spectrum()
    print("Integer Walsh overlap-power identities passed for dimensions 1 to 7.")
    one_bit_growth()
    print("One-bit derivative, growth and ascent checks passed over 120 steps.")
