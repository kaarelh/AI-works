"""Finite checks for the Gaussian SGD description. Python 3.9+, standard library.

A finite quadrature of initial neurons replaces the Gaussian integral in the
algebra tests. The moment, Jacobian and change-of-width identities tested here
hold for any such quadrature with positive definite score covariance.
"""

from itertools import product
from math import erf, exp, isclose, lgamma, log, pi, prod, sqrt
from random import Random


D = 8
N = 5
BATCHES = ((0, 1), (2,), (3,))
LABELS = (1, -1, 1, -1)
RATES = (0.7, 0.7, 0.6, 0.8)
DESIGN = [[(-1) ** bin(i & j).count("1") for j in range(D)] for i in range(N)]


def dot(x, y):
    return sum(a * b for a, b in zip(x, y))


def mv(a, x):
    return [dot(row, x) for row in a]


def transpose(a):
    return list(zip(*a))


def solve(l, v):
    z = []
    for i, row in enumerate(l):
        z.append((v[i] - dot(row[:i], z)) / row[i])
    return z


def cholesky(c):
    l = [[0.0] * len(c) for _ in c]
    for i in range(len(c)):
        for j in range(i + 1):
            v = c[i][j] - dot(l[i], l[j])
            l[i][j] = sqrt(v) if i == j else v / l[j][j]
    return l


def determinant(a):
    if len(a) == 1:
        return a[0][0]
    return sum((-1) ** j * v *
               determinant([row[:j] + row[j+1:] for row in a[1:]])
               for j, v in enumerate(a[0]))


def jacobian(g, v):
    h = 1e-5
    cols = []
    for i in range(len(v)):
        high = g(v[:i] + [v[i] + h] + v[i+1:])
        low = g(v[:i] + [v[i] - h] + v[i+1:])
        cols.append([(a - b) / (2 * h) for a, b in zip(high, low)])
    return [list(row) for row in transpose(cols)]


def embedding(second):
    if second:
        return [[j / (2 * sqrt(D)) for j in x + [1]] for x in DESIGN]
    return [[j / sqrt(D) for j in x] + [1] for x in DESIGN]


def forced(row, inputs, s):
    a, v = row
    q = []
    for batch in BATCHES:
        g = {j: dot(v, inputs[j]) for j in batch}
        q.extend(a * erf(g[j]) for j in batch)
        new_a = a + sum(s[j] * erf(g[j]) for j in batch)
        new_v = [
            w + a * sum(s[j] * (2 / sqrt(pi)) * exp(-g[j] ** 2) * inputs[j][k]
                        for j in batch)
            for k, w in enumerate(v)
        ]
        a, v = new_a, new_v
    return q + [a * erf(dot(v, inputs[-1]))]


def mean(data):
    return [sum(col) / len(data) for col in transpose(data)]


def moments(rows, inputs, s):
    data = [forced(z, inputs, s) for z in rows]
    b = mean(data)
    centered = [[x - y for x, y in zip(row, b)] for row in data]
    columns = transpose(centered)
    c = [[dot(u, v) / len(rows) for u in columns] for v in columns]
    return b, cholesky(c), data


def signals(scores):
    return [eta * y / (1 + exp(y * t))
            for t, eta, y in zip(scores, RATES, LABELS)]


def logits(st):
    return [y * log(eta / abs(s) - 1)
            for s, y, eta in zip(st, LABELS, RATES)] + [st[-1]]


def channel(rows, inputs, z, m):
    scores = []
    for i in range(N):
        s = signals(scores) + [0.0] * max(0, N - 1 - len(scores))
        b, l, _ = moments(rows, inputs, s)
        scores.append(b[i] + dot(l[i], z) / sqrt(m))
    return scores


def test_innovations(rows, inputs):
    def whiten(st):
        b, l, _ = moments(rows, inputs, st[:-1])
        return solve(l, [x - y for x, y in zip(logits(st), b)])

    m = 11
    z = [0.8, -0.7, -0.3, 0.5, 1.2]
    scores = channel(rows, inputs, z, m)
    st = signals(scores) + [scores[-1]]
    assert max(abs(x * sqrt(m) - y) for x, y in zip(whiten(st), z)) < 1e-9
    b, l, _ = moments(rows, inputs, st[:-1])
    bound = prod(c / (abs(s) * (c - abs(s))) for s, c in zip(st, RATES))
    analytic = bound / prod(l[i][i] for i in range(N))
    numerical = abs(determinant(jacobian(whiten, st)))
    assert isclose(analytic, numerical, rel_tol=1e-6)

    def log_density(scores, width):
        residual = [x - y for x, y in zip(scores, b_current)]
        u = solve(l_current, residual)
        return (0.5 * N * log(width) - width * dot(u, u) / 2
                - sum(log(l_current[i][i]) for i in range(N)))

    # The log ratio is quadratic in the innovations. Equal mass on the
    # signed coordinate axes of radius sqrt(N) integrates it exactly.
    m2 = 19
    kl = 0.0
    for i in range(N):
        for sign in (-1, 1):
            z = [sign * sqrt(N) * (j == i) for j in range(N)]
            y = channel(rows, inputs, z, m)
            b_current, l_current, _ = moments(rows, inputs, signals(y))
            kl += (log_density(y, m) - log_density(y, m2)) / (2 * N)
    assert isclose(kl, N / 2 * (m2 / m - 1 - log(m2 / m)), abs_tol=1e-10)


def test_lindeberg(rows, inputs):
    # Independent Rademacher innovations suffice for the normalization
    # of the second-order likelihood term. Compare row and Gaussian
    # expectations at every history, not only after averaging histories.
    m = 5
    p2 = 0.0
    for z in product((-1, 1), repeat=N):
        s = signals(channel(rows, inputs, z, m))
        b, l, data = moments(rows, inputs, s)

        def expansion(q):
            w = [v / sqrt(m) for v in solve(l, q)]
            return 1 + dot(z, w) + (dot(z, w) ** 2 - dot(w, w)) / 2

        row_expansion = sum(map(expansion, data)) / len(data)
        gaussian_expansion = 0.0
        for i in range(N):
            for sign in (-1, 1):
                q = [b[j] + l[j][i] * sign * sqrt(N) for j in range(N)]
                gaussian_expansion += expansion(q) / (2 * N)
        assert isclose(row_expansion, gaussian_expansion, abs_tol=1e-10)
        p2 += row_expansion / 2 ** N
    assert isclose(p2, 1, abs_tol=1e-10)


def test_reserve(inputs, second):
    # One neuron per sign pattern. Test det(dy/du) for fully adaptive
    # scores against the fixed-signal determinant at the same point.
    patterns = [[1 if i == j else -1 for j in range(N)] for i in range(-1, N)]
    a = transpose(patterns)
    b = cholesky([[dot(row, col) for col in a] for row in a])
    wt = [solve(b, pattern) for pattern in patterns]
    hidden = []
    for i in range(-1, N):
        w = [0.0] * D if i == -1 else [5 * x / sqrt(D) for x in DESIGN[i]]
        hidden.append(w + [-3 * (sqrt(D) if second else 1)])
    for row, pattern in zip(hidden, patterns):
        assert all(sign * dot(row, x) >= 0.99 for sign, x in zip(pattern, inputs))

    def fixed(g, s):
        return mean([forced(row, inputs, s) for row in zip(mv(wt, g), hidden)])

    def adaptive(g):
        scores = []
        for i in range(N):
            s = signals(scores) + [0.0] * (N - 1 - len(scores))
            scores.append(fixed(g, s)[i])
        return scores

    point = [0.6, -0.25, 0.1, 0.5, -0.3]
    s = signals(adaptive(point))
    j_fixed = jacobian(lambda g: fixed(g, s), point)
    j_adaptive = jacobian(adaptive, point)
    assert isclose(determinant(j_fixed), determinant(j_adaptive), rel_tol=1e-6)
    # The matrices differ despite equality of their determinants.
    assert max(abs(j_fixed[i][j] - j_adaptive[i][j])
               for i in range(N) for j in range(N)) > 1e-5


def radial_density():
    for n in (2, 5, 10, 100, 1000):
        def density(w):
            t = log(n) / 2 + w / sqrt(n)
            return exp((1 - n / 2) * log(2) - lgamma(n / 2)
                       + n * t - exp(2 * t) / 2 - log(n) / 2)
        approx = sum(density(i / 100) for i in range(-5000, 2001)) / 100
        assert isclose(approx, 1, abs_tol=1e-9)


if __name__ == "__main__":
    for second in (False, True):
        inputs = embedding(second)
        rng = Random(83)
        rows = [(rng.gauss(0, 1), [rng.gauss(0, 1) for _ in range(D)] +
                 [rng.gauss(0, sqrt(D) if second else 1)]) for _ in range(37)]
        test_innovations(rows, inputs)
        test_lindeberg(rows, inputs)
        test_reserve(inputs, second)
        print(f"Convention {1 + second} passed innovation inversion, volume Jacobian, "
              "width KL, Lindeberg cancellation and adaptive reserve determinant.")
    radial_density()
    print("Log-radius density normalizes at N = 2, 5, 10, 100, 1000.")
