"""Exact Boolean identities and direct numerical gradient check."""
from itertools import product
from math import cosh, isclose, prod, sqrt
from random import Random


def walsh_scaled(values):
    """Return unnormalized integer Walsh coefficients."""
    a = list(values)
    step = 1
    while step < len(a):
        for start in range(0, len(a), 2 * step):
            for i in range(start, start + step):
                x, y = a[i], a[i + step]
                a[i], a[i + step] = x + y, x - y
        step *= 2
    return a


def score(x, k):
    return sum(x[:k]) + k * (x[k] + x[k + 1])


def functions(x, k):
    chi = prod(x[:k+2])
    total = score(x, k)
    assert chi == (-1) ** ((3*k-total)//2)
    marked = abs(total) == 2*k+1
    assert marked == (x[k] == x[k+1] == sum(x[:k]))
    f = -chi if marked else chi
    p = (len(x) - k - 2) // 2
    y = x[k+2:k+2+p]
    z = x[k+2+p:k+2+2*p]
    inner = (-1) ** sum(a == b == -1 for a, b in zip(y, z))
    if x[k] == x[k+1]:
        return f, f, f
    return f, chi * prod(y), chi * inner


def check(k, p):
    d = k+2+2*p
    xs = list(product((1, -1), repeat=d))
    labels = [functions(x, k) for x in xs]
    transforms = [walsh_scaled(row) for row in zip(*labels)]
    low = [i for i in range(len(xs)) if bin(i).count("1") < k]
    assert all(transforms[0][i] == transforms[1][i] == transforms[2][i] for i in low)
    profiles = {score(x, k): fs[0] for x, fs in zip(xs, labels)}
    assert len(profiles) == 3*k+1
    for x, fs in zip(xs, labels):
        assert profiles[score(x, k)] == fs[0]
    for s in profiles:
        assert profiles[s] == -profiles[-s]
        assert sum((profiles[t] - profiles[t-2]) * (1 if s > t-1 else -1)
                   for t in sorted(profiles)[1:]) == 2 * profiles[s]
    assert 4 * sum(f != g for f, g, _ in labels) == len(xs)
    for i in (1, 2):
        def comparison(x):
            value = score(x, k)
            return profiles[value] if abs(value) > k else 0
        loss_sum = sum((fs[i] - comparison(x))**2 for x, fs in zip(xs, labels))
        assert 2 * loss_sum * 2**k == len(xs) * (2**k+1)
    print(f"k={k}, p={p}, d={d}: all {len(low)} coefficients below k match. Profiles and errors passed.")


def gradient(k, d):
    xs = list(product((1, -1), repeat=d))
    pos = [x for x in xs if score(x, k) == 2*k+1]
    pm = 2 * len(pos) / len(xs)
    kappa = (-1) ** ((k-1)//2)
    rng = Random(5*d+k)
    w = [rng.gauss(0, 1) for _ in range(d)]
    b = rng.gauss(0, 1)

    def dot(y, z):
        return sum(i*j for i, j in zip(y, z))

    def gate(z):
        return 1 / cosh(b + dot(w,z)/sqrt(d))**2

    e = [1/k] * k + [1, 1] + [0] * (d-k-2)
    even, odd = 0.0, 0.0
    moment = [0.0] * d
    for z in pos:
        diff = gate(z) - gate([-x for x in z])
        avg = (2*gate(z)-diff)/(2*len(pos))
        even += avg
        odd += diff/(2*len(pos))
        for j in range(d):
            moment[j] += (z[j]-e[j])*avg
    delta = [0.0] * (d+1)
    for z in xs:
        val = (functions(z,k)[0] - prod(z[:k+2]))*gate(z)/len(xs)
        delta[-1] += val
        for j in range(d):
            delta[j] += z[j] * val / sqrt(d)
    for x in xs:
        predicted = -2*kappa*pm*(odd + even*score(x,k)/(k*d) + dot(moment,x)/d)
        measured = delta[-1] + dot(delta,x)/sqrt(d)
        assert isclose(predicted, measured, abs_tol=1e-11)


if __name__ == "__main__":
    for k in [3, 5, 7]:
        check(k, 2)
        gradient(k, k+4)
    print("Numerical shell gradient identity passed on every input for d=k+4.")
