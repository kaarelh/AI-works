"""Finite checks of the gate rank, projections and finite-difference coupling."""
from collections import Counter
from math import acos, pi, sqrt
from itertools import combinations, permutations, product
import numpy as np


def cube(k):
    return np.array(list(product((-1, 1), repeat=k)))


def characters(x, max_level):
    sets = [J for j in range(max_level + 1) for J in combinations(range(x.shape[1]), j)]
    table = np.column_stack([x[:, J].prod(axis=1) for J in sets])
    return sets, table


def rank_test(labels):
    r = len(labels).bit_length() - 1
    sets, chars = characters(cube(r), r)
    fourier = dict(zip(sets, chars.T @ labels))
    level = min(len(J) for J in sets if fourier[J])
    rows = {}
    for B in sets:
        if level-1 <= len(B) <= level:
            rows[B] = [fourier[tuple(sorted(B+(i,)))] if i not in B else 0
                       for i in range(r)]
    def rank(a):
        return int(np.linalg.matrix_rank(a)) if len(a) else 0
    return (level, rank([row for B, row in rows.items() if len(B) < level]),
            rank(list(rows.values())))


def examples():
    u, v, w = cube(3).T
    for name, labels, expected in [
        ('parity', u*v*w, (3, 3, 3)),
        ('recoded parity', (1+u*v*w)//2, (0, 0, 0)),
        ('majority', np.sign(u+v+w), (1, 1, 1)),
        ('selector', ((1+w)*u+(1-w)*v)//2, (1, 1, 3)),
    ]:
        rank = rank_test(labels)
        assert rank == expected
        print(name, 'first level / first span / total span', *rank)


def all_projections():
    # Three blocks of three and one unused bit. Work with unnormalized
    # Walsh coefficients so all 256 tables can be checked as integers.
    r, n, d = 3, 3, 10
    x = cube(d)
    gates = cube(1 << r)
    gate_sets, gate_chars = characters(cube(r), r)
    coeff = {B: gates @ gate_chars[:, i] for i, B in enumerate(gate_sets)}
    levels = np.array([rank_test(row)[0] for row in gates])
    majorities = np.sign(x[:, :9].reshape(-1, r, n).sum(axis=2))
    labels = gates[:, ((majorities + 1) // 2) @ (1 << np.arange(r-1, -1, -1))]
    sets, chars = characters(x, r+1)
    # c_n = E majority * bit = 1/2 for n=3.
    lookup = {B: labels @ chars[:, i] for i, B in enumerate(sets)}
    scale = len(x) // (2**r)
    for A in sets:
        j = len(A)
        B = tuple(sorted(set(i//n for i in A)))
        prediction = (coeff[B] * scale // 2**j
                      if j == len(B) and B in coeff else np.zeros(len(gates), int))
        relevant = levels >= j-1
        assert np.all(lookup[A][relevant] == prediction[relevant])

    rng = np.random.default_rng(4251)
    a = rng.integers(-20, 21, d+1)
    affine = a[0] + x @ a[1:]
    block_sums = a[1:10].reshape(r, n).sum(axis=1)
    for i, A in enumerate(sets):
        j = len(A)
        if j > r:
            continue
        B = tuple(sorted(set(q//n for q in A)))
        result = labels @ (affine * chars[:, i])
        prediction = np.zeros(len(gates), int)
        if j == len(B) and B in coeff:
            prediction = a[0] * coeff[B] * scale // 2**j
            for l in range(r):
                if l not in B:
                    D = tuple(sorted(B+(l,)))
                    prediction += block_sums[l] * coeff[D] * scale // 2**(j+1)
        relevant = levels >= j
        assert np.all(result[relevant] == prediction[relevant])
    print('all 256 signed gates on three majority blocks passed the two projection identities')


def disjoint_flips():
    # Two blocks, v=(1,-1), k=2. Check all four coupled inputs.
    x = cube(10)
    j = np.array([1, 3])
    counts = ((x.reshape(-1, 2, 5) + 1) // 2).sum(axis=2)
    counts_after = {A: Counter() for A in ((), (0,), (1,), (0, 1))}
    for row in x[np.all(counts == j, axis=1)]:
        first = np.flatnonzero(row[:5] < 0)
        second = np.flatnonzero(row[5:] > 0) + 5
        for plus, minus in product(permutations(first, 2), permutations(second, 2)):
            for A in counts_after:
                changed = row.copy()
                for q in A:
                    changed[plus[q]] = 1
                    changed[minus[q]] = -1
                counts_after[A][tuple(changed)] += 1
    for A, counter in counts_after.items():
        goal = j + len(A)*np.array([1, -1])
        orbit = x[np.all(counts == goal, axis=1)]
        assert set(counter) == set(map(tuple, orbit))
        assert len(set(counter.values())) == 1
    print('disjoint bit flips give exactly uniform shifted count orbits')


def tilt_and_angles():
    # Matrices need not commute. Check the Gaussian tilt through a
    # second covariance formula and verify regression and angular moments.
    rng = np.random.default_rng(847350)
    dim, r = 7, 2
    a = rng.standard_normal((dim, dim))
    s = np.eye(dim) + a @ a.T
    j = np.eye(dim)[:r+1]
    t = np.linalg.inv(np.linalg.inv(s) + (dim-1)*j.T @ j)
    assert np.linalg.norm(t - (s - s @ j.T @ np.linalg.solve(
        j @ s @ j.T + np.eye(r+1)/(dim-1), j @ s))) < 1e-12
    assert np.linalg.eigvalsh(j @ t @ j.T).max() <= 1/(dim-1)
    p = rng.multivariate_normal(np.zeros(dim), t, size=150000)
    v = np.ones(dim)
    w = np.ones(dim)
    w[-2:] *= -1
    scale = sqrt(v @ t @ v)
    response = np.sign(p @ v)
    regression = sqrt(pi/2)*np.linalg.solve(t, p.T @ response/len(p))
    assert np.linalg.norm(regression - v/scale) < 0.06
    angle = acos((v @ t @ w)/scale/sqrt(w @ t @ w))
    assert abs(np.mean(response * np.sign(p @ w)) - (1-2*angle/pi)) < 0.01
    print('tilted covariance, sign regression and Gaussian angle formula passed')


if __name__ == '__main__':
    examples()
    all_projections()
    disjoint_flips()
    tilt_and_angles()
