"""Finite computations for Successive feature learning at Gaussian fan-in initialization."""

from collections import defaultdict
from fractions import Fraction
from itertools import permutations, product
from math import acos, asin, comb, erf, pi, sqrt
import numpy as np


def check_chain(T, k):
    """Use integer multiplicities and symmetry within the signed groups."""
    assert T >= 2 and k % 4 == 3
    mass = {s: comb(k, (s+k)//2) for s in range(-k, k+1, 2)}
    p = Fraction(2*mass[1], 1 << k)
    u = Fraction(2*sum(mass[i] for i in (3, 5, 7)), 1 << k)
    assert u >= 2*p
    total = 1 << (T*k+1)
    # At step t the proposed code consists of the first t fields
    # in (orientation, S_1, ..., S_T). Accumulate the moments for
    # every proposed cell from the full table of labels.
    moments = [defaultdict(lambda: [0]*(T+3)) for _ in range(T+1)]
    for sums in product(mass, repeat=T):
        count = f = 1
        for j in reversed(range(T)):
            s = sums[j]
            count *= mass[s]
            if j == 0 and abs(s) in (3, 5, 7):
                f = 1
            elif abs(s) == 1:
                f = s
            else:
                f *= (-1)**((k-s)//2)
        for zeta in (-1, 1):
            fields = (zeta,) + sums
            y = zeta*f
            vals = [count, count*y] + [count*y*s for s in fields]
            for t in range(T+1):
                row = moments[t][fields[:t]]
                for i, v in enumerate(vals):
                    row[i] += v
    for t in range(T+1):
        table = moments[t]
        assert len(table) == (1 if t == 0 else 2*(k+1)**(t-1))
        assert sum(row[0] for row in table.values()) == total
        # Each unknown block contributes via its sum, with the
        # moment divided by k. Exactly one new sum is exposed.
        assert all(not any(row[t+3:]) for row in table.values())
        assert any(row[t+2] for row in table.values())
        if t == 0:
            assert table[()][1] == 0
            assert Fraction(table[()][2], total) == u
        if t == 1:
            assert Fraction(sum(a*r[3] for (a,), r in table.items()), total) == p
        risk = 1-sum(Fraction(row[1]**2, row[0]*total) for row in table.values())
        exact = (1 if t == 0 else 1-u*u if t == 1 else
                 (1-p-u)*(1-p)**(t-2))
        assert risk == exact
        print(f'{T} groups of {k}, step {t}, {len(table)} parts, risk {float(risk):.8f}')
    print(f'{T} groups of {k}, step {T+1}, {2*(k+1)**T} parts, risk 0')


def check_rates(L):
    """Check physical rates against the normalized update formulas."""
    rng = np.random.default_rng(4001+L)
    n, d, m = 29, 13, 17
    eta, tau, alpha = .21, .72, .17
    x = rng.choice([-1., 1.], size=(n, d))
    y = rng.choice([-1., 1.], size=n)
    weights = [rng.normal(size=(m, d))/sqrt(d)]
    weights += [rng.normal(size=(m, m)) for _ in range(1, L)]
    biases = [rng.normal(size=m) for _ in range(L)]
    a = rng.normal(size=m)
    scale = eta*sqrt(d)

    def forward():
        layers = [x]
        for j in range(L):
            z = layers[-1] @ weights[j].T/(sqrt(m) if j else 1) + biases[j]
            layers.append(np.maximum(z, .5*z))
        r = y - (layers[-1] @ a)/(m*sqrt(d))
        return layers, r, (r @ r)/(2*n)

    layers, r, _ = forward()
    normalized = [x] + [v/scale for v in layers[1:]]
    moves = []
    g = r[:, None]*a
    for j in reversed(range(L)):
        k = g*np.where(layers[j+1] < 0, .5, 1.)
        moves.append((biases[j], scale*k.mean(axis=0), eta*d*m))
        if j:
            moves.append((weights[j], tau*k.T @ normalized[j]/(sqrt(m)*n), tau*m/eta))
        else:
            moves.append((weights[j], scale*k.T @ x/n, eta*d*m))
        g = k @ weights[j]/(sqrt(m) if j else 1)
    correlation = normalized[-1].T @ r/n
    moves += [(a, eta**2*correlation, eta*m),
              (a, (alpha/eta)*correlation, alpha*m/eta**2)]
    for param, move, rate in moves:
        delta = rng.normal(size=param.shape)
        original = param.copy()
        eps = 1.e-7
        param[:] = original+eps*delta
        plus = forward()[-1]
        param[:] = original-eps*delta
        minus = forward()[-1]
        param[:] = original
        assert abs((move*delta).sum()-rate*(minus-plus)/(2*eps)) < 2.e-6
    print(f'{L} hidden layers, all {len(moves)} normalized updates match finite differences.')


def check_smoothed():
    """Match the virtual branch moments to bivariate Gaussian kernels."""
    lam = .5
    nodes, weights = np.polynomial.hermite.hermgauss(220)
    weights /= np.sqrt(pi)
    v = s2 = 1.
    gram = 1.
    for j in range(1, 6):
        t = nodes*np.sqrt(2*v)
        prob = np.array([.5*(1+erf(z/sqrt(2*s2))) for z in t])
        density = np.exp(-t**2/(2*s2))/sqrt(2*pi)
        p = lam*t + (1-lam)*(t*prob+sqrt(s2)*density)
        slope = lam+(1-lam)*prob
        ratio = v/(v+s2)
        exact = lam*v + (1-lam)**2*(v+s2)*(
            sqrt(1-ratio**2)+(pi-acos(ratio))*ratio)/(2*pi)
        exact_slope = lam + (1-lam)**2*(.25+asin(ratio)/(2*pi))
        assert abs(weights @ (p*p) - exact) < 1.e-8
        assert abs(weights @ (slope*slope) - exact_slope) < 1.e-8
        gram *= exact_slope
        v, s2 = 1+exact, (.5+.5*lam**2)*(v+s2)-exact
        assert s2 > 0
    print(f'Gaussian activation and slope moments match through depth 5, product {gram:.8f}.')


def check_fourier():
    """Average a vector-valued table over all input signs and permutations."""
    d = 5
    x = np.array(list(product((-1, 1), repeat=d)))
    n = len(x)
    y = .5*x[:, 0]*(1+x[:, 1]*x[:, 2])
    z = np.c_[np.ones(n), x]
    # Three deterministic channels, without a hidden-layer assumption.
    table = np.sin(np.arange(n*3).reshape(n, 3)**2)
    table -= table.mean(axis=0)
    walsh = np.prod(np.where(x[:, None] > 0, x[None, :], 1), axis=2)
    degrees = (x > 0).sum(axis=1)
    energy = ((walsh @ table/n)**2).mean(axis=1)
    by_degree = np.array([energy[degrees == i].mean() for i in range(d+1)])
    coefs = walsh @ (y[:, None]*z)/n
    rhs = by_degree[degrees] @ (coefs**2).sum(axis=1)
    vals = []
    for perm in permutations(range(d)):
        # Map each sign vector and permutation back to the product order.
        transformed = x[:, None, :]*x[:, perm][None, :, :]
        ids = ((transformed+1)//2) @ (1 << np.arange(d-1, -1, -1))
        cross = table[ids].transpose(0, 2, 1) @ (y[:, None]*z)/n
        vals.extend((cross**2).sum(axis=2).mean(axis=1))
    assert abs(np.mean(vals)-rhs) < 1.e-12
    print(f'Fourier identity matches the average over {len(vals)} signed permutations.')


if __name__ == '__main__':
    check_chain(2, 47)
    check_chain(3, 31)
    check_rates(2)
    check_rates(4)
    check_smoothed()
    check_fourier()
