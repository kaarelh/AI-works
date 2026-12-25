"""Finite checks for the partition, equal-rate gradients and Gaussian moments."""

from fractions import Fraction
from itertools import product
from math import comb
import numpy as np


def check_blocks(blocks, k, b):
    assert abs(b - np.sqrt(k)) <= 2 and ((k-b)//2) % 2 == 1
    values = range(-k, k+1, 2)
    sums = np.array(list(product(values, repeat=blocks)), dtype=np.int64)
    masses = np.array([np.prod([comb(k, (k+int(s))//2) for s in row])
                       for row in sums], dtype=np.int64)
    total = 2**(blocks*k)
    assert masses.sum() == total
    y = np.ones(len(sums), dtype=np.int64)
    for s in sums.T[::-1]:
        y = np.where(abs(s) == b, np.sign(s), y * (-1)**((k-s)//2))
    y = (1+y)//2
    labels = np.zeros(len(sums), dtype=np.int64)
    p = Fraction(2 * comb(k, (k+b)//2), 2**k)
    for step in range(blocks+1):
        cells = [labels == i for i in np.unique(labels)]
        assert len(cells) == (k+1)**step
        assert all(not np.any(np.ptp(sums[c, :step], axis=0)) for c in cells)
        # Scores use the unnormalized block sums and integer masses.
        # Every omitted denominator is the same across groups.
        ordinary = np.array([masses[c] @ sums[c] for c in cells])
        ordinary_scores = sums @ ordinary.T
        assert all(not np.any(np.ptp(ordinary_scores[c], axis=0)) for c in cells)
        risk = Fraction()
        for c in cells:
            hits = int((masses[c] * y[c]).sum())
            size = int(masses[c].sum())
            risk += Fraction(hits * (size-hits), size * total)
        assert risk == ((1-p)**step / 4 if step < blocks else 0)
        print(f'{blocks} blocks of {k}, margin {b}, step {step}, '
              f'{len(cells)} parts, risk {risk}')
        if step < blocks:
            moments = np.array([(masses[c]*y[c]) @ sums[c] for c in cells])
            labels = np.unique(np.c_[labels, sums @ moments.T],
                               axis=0, return_inverse=True)[1].ravel()


def gradient_check(depth):
    rng = np.random.default_rng(4117+depth)
    n, m, p = 43, 23, 7
    x = rng.choice([-1., 1.], (n,p))
    z = np.c_[np.ones(n), x/(2*np.sqrt(p))]
    y = rng.uniform(size=n)
    B = rng.normal(size=(m,p+1))
    B[:, 1:] /= m
    weights = [B]+[rng.normal(size=(m,m)) for _ in range(depth-1)]
    biases = [np.zeros(m)]+[rng.normal(size=m) for _ in range(depth-1)]
    a = rng.normal(size=m)

    def forward():
        states = [z]
        for j, (W, b) in enumerate(zip(weights, biases)):
            A = states[-1] @ W.T / (np.sqrt(m) if j else 1.) + b
            states.append(np.maximum(A, A/2))
        err = y - states[-1] @ a / m
        return states, err, .5 * (err @ err) / n

    states, err, start = forward()
    moves = [(a, states[-1].T @ err / n)]
    g = err[:,None] * a
    for j in reversed(range(depth)):
        k = g * np.where(states[j+1] < 0., .5, 1.)
        scale = np.sqrt(m) if j else 1.
        moves.append((weights[j], k.T @ states[j] / (scale*n)))
        if j:
            moves.append((biases[j], k.mean(axis=0)))
        g = k @ weights[j] / scale
    for param, move in moves:
        direction = rng.normal(size=param.shape)
        before = param.copy()
        delta = 1.e-7
        param[:] = before + delta*direction
        plus = forward()[-1]
        param[:] = before - delta*direction
        minus = forward()[-1]
        param[:] = before
        assert abs(m*(minus-plus)/(2*delta) - (move*direction).sum()) < 1.e-6
    for param, move in moves:
        param += .01 * move
    assert forward()[-1] < start
    print(f'{depth} hidden layers, all {len(moves)} array gradients including '
          'the readout agree with finite differences. One simultaneous step descends.')


def moment_check():
    # h = phi(beta + eta * phi'(beta) * xi), independent standard Gaussian
    # beta and xi. The radial expectation in E[xi*h] is 2.
    angles = (np.arange(2**18)+.5) * (2*np.pi/2**18)
    beta, xi = np.cos(angles), np.sin(angles)
    for eta in [.1,.05,.025,.0125]:
        A = beta + eta * np.where(beta < 0,.5,1.) * xi
        value = 2 * np.mean(np.maximum(A,A/2)*xi)
        exact = eta * (5/8 - np.arctan(eta)/(4*np.pi)
                       + np.arctan(eta/2)/(8*np.pi))
        assert abs(value-exact) < 1.e-9
        assert abs(value - 5*eta/8) < eta**2 / 10
        print(f'Gaussian moment divided by eta at eta={eta} is {value/eta:.7f}')
    for t in range(1,12):
        # Histories with slope 1/2 until time r and slope 1 thereafter.
        d = np.where(np.arange(t) < np.arange(t)[:,None],.5,1.)
        assert np.isclose(np.linalg.det(d), .5**(t-1))
    print('Switching matrices through 11 rounds have the required rank.')


if __name__ == '__main__':
    check_blocks(3,5,3)
    check_blocks(2,11,5)
    gradient_check(2)
    gradient_check(4)
    moment_check()
