"""Finite checks for the majority example and the initialization influence."""
from fractions import Fraction
from itertools import product
from math import comb, sqrt
import numpy as np


def majority(k):
    n = (k - 1) // 2
    coeff = [Fraction(0) for _ in range(k + 1)]
    for j in range(1, k + 1, 2):
        l = (j - 1) // 2
        b1 = Fraction(comb(k - 1, n), 2 ** (k - 1))
        coeff[j] = (-1) ** l * b1 * Fraction(comb(n, l), comb(k - 1, j - 1))
        assert comb(k, j) * coeff[j] ** 2 == (
            Fraction(k, j) * b1 ** 2
            * Fraction(comb(2*l, l) * comb(2*(n-l), n-l), comb(2*n, n)))
    for h in range(k + 1):
        # Sum of degree-j characters on inputs with h negative bits.
        def shell(j):
            return sum((-1)**i * comb(h, i) * comb(k-h, j-i) for i in range(j+1))
        assert sum(b * shell(j) for j, b in enumerate(coeff)) == (1 if h <= n else -1)
    assert sum(comb(k, j)*b*b for j, b in enumerate(coeff)) == 1


def influence(d, eta, steps, seed):
    """Differentiate the law of the neurons at a zero-output atomic law.

    Change the probability of one atom relative to all others, keeping its
    initial parameters fixed. Compare the linear formula to a direct fit at
    two nearby probabilities. The initial score variation matters here.
    """
    rng = np.random.default_rng(seed)
    x = np.array(list(product([-1., 1.], repeat=d)))
    n = len(x)
    u = np.column_stack((x / sqrt(d), np.ones(n)))
    f = rng.choice([-1., 1.], n)
    v = rng.normal(size=(7, d+1))
    v = np.vstack((v, v))
    a = rng.normal(size=7)
    a = np.r_[a, -a]
    p = np.full(len(a), 1/len(a))
    direction = -p.copy()
    direction[0] += 1
    g = np.tanh(u @ v.T)
    assert np.max(np.abs(g @ (p*a))) < 1e-12

    def step(weights):
        r = f - g @ (weights*a)
        b = a + eta * g.T @ r / n
        vnew = v + (eta/n) * a[:, None] * (((1-g*g)*r[:, None]).T @ u)
        return b, np.tanh(u @ vnew.T)

    def fit(weights):
        b, H = step(weights)
        for _ in range(steps):
            b += H.T @ (f - H @ (weights*b))/n
        return H @ (weights*b)

    b, H = step(p)
    hdot = g @ (direction*a)
    bdot = -eta * g.T @ hdot / n
    vdot = -(eta/n) * a[:, None] * (((1-g*g)*hdot[:, None]).T @ u)
    Hdot = (1-H*H) * (u @ vdot.T)
    U = H @ (p*b)
    Udot = H @ (direction*b + p*bdot) + Hdot @ (p*b)
    K = (H*p) @ H.T / n
    Kdot = ((Hdot*p + H*direction) @ H.T + (H*p) @ Hdot.T) / n
    Q = np.eye(n) - K
    power = lambda k: np.linalg.matrix_power(Q, k)
    derivative = power(steps) @ Udot
    for j in range(steps):
        derivative -= power(steps-1-j) @ Kdot @ power(j) @ (U-f)
    dt = 1.e-6
    difference = (fit(p+dt*direction) - fit(p-dt*direction)) / (2*dt)
    assert np.max(np.abs(difference - derivative)) < 1.e-7


if __name__ == '__main__':
    for k in range(1, 54, 2):
        majority(k)
    print('Exact majority profiles and block masses passed for odd k from 1 to 53.')
    for d, eta, steps in product([3, 5, 6], [0., 0.5, 7.], [0, 1, 3, 11]):
        influence(d, eta, steps, 2026 + d + steps)
    print('All 36 finite-difference checks of the influence formula passed at tolerance 1e-7.')
