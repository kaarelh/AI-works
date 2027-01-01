"""Finite checks of the rank tests and low-degree score identities. Requires NumPy."""
from fractions import Fraction
from itertools import combinations, product
from math import inf
import numpy as np


def cube(k):
    return np.array(list(product((-1, 1), repeat=k)))


def characters(x, max_level):
    masks = [J for j in range(max_level + 1) for J in combinations(range(x.shape[1]), j)]
    return masks, np.column_stack([x[:, J].prod(axis=1) for J in masks])


def rational_rank(matrix):
    rows = [[Fraction(int(x)) for x in row] for row in matrix]
    rank = 0
    for i in range(len(rows[0])):
        pivot = next((j for j in range(rank, len(rows)) if rows[j][i]), None)
        if pivot is None:
            continue
        rows[pivot], rows[rank] = rows[rank], rows[pivot]
        for j in range(rank+1, len(rows)):
            ratio = rows[j][i]/rows[rank][i]
            rows[j] = [x-ratio*y for x, y in zip(rows[j], rows[rank])]
        rank += 1
    return rank


def criterion(gate):
    r = len(gate).bit_length()-1
    masks, table = characters(cube(r), r)
    coeff = dict(zip(masks, (gate @ table).tolist()))
    level = min(len(A) for A in masks if coeff[A] != 0)
    def derivative(A):
        return [coeff[tuple(sorted(A+(i,)))] if i not in A else 0 for i in range(r)]
    low = [A for A in masks if len(A) == level]
    first = [[0]*r] + [derivative(A) for A in masks if len(A) == level-1]
    second = np.array([derivative(A) for A in low], dtype=np.int64)
    f = np.array([coeff[A] for A in low], dtype=np.int64)
    # Remove the component along f and clear the common denominator.
    centered = second * (f @ f) - np.outer(f, f @ second)
    assert not np.any(f @ centered)
    s = rational_rank(first)
    sp = rational_rank(first + centered.tolist())
    uncorrected = rational_rank(first + second.tolist())
    threshold = 0.5 if s == r else 1. + s/2 if sp == r else inf
    return level, s, sp, uncorrected, threshold


def examples():
    u, v, w = cube(3).T
    a, b, c, d, e = cube(5).T
    q = (a*(b+c)+d*(c-b))//2
    obstruction = ((1+e)*q + (1-e)*a*b*c*d)//2
    for name, gate, expected in [
        ('signed parity', u*v*w, (3, 3, 3, 3, 0.5)),
        ('recoded parity', (1+u*v*w)//2, (0, 0, 0, 0, inf)),
        ('majority', np.sign(u+v+w), (1, 1, 1, 1, inf)),
        ('selector', ((1+w)*u+(1-w)*v)//2, (1, 1, 3, 3, 1.5)),
        ('coupled intercept', obstruction, (2, 4, 4, 5, inf)),
    ]:
        result = criterion(gate)
        assert result == expected
        print(name, 'level, first rank, corrected rank, uncorrected rank, threshold', *result)


def projections():
    # Exhaustive tests on signed gates of three majorities. The extra bit is unused.
    n, r, d = 3, 3, 10
    x = cube(d)
    gates = cube(1 << r)
    gate_sets, gate_chars = characters(cube(r), r)
    coeff = {B: gates @ gate_chars[:, i] for i, B in enumerate(gate_sets)}
    levels = np.array([criterion(row)[0] for row in gates])
    majorities = np.sign(x[:, :9].reshape(-1, r, n).sum(axis=2))
    labels = gates[:, ((majorities + 1) // 2) @ (1 << np.arange(r-1, -1, -1))]
    sets, chars = characters(x, r+1)
    lookup = {B: labels @ chars[:, i] for i, B in enumerate(sets)}
    scale = len(x) // (2**r)
    for A in sets:
        j = len(A)
        B = tuple(sorted(set(i//n for i in A)))
        prediction = (coeff[B] * scale // 2**j
                      if j == len(B) and B in coeff else np.zeros(len(gates), int))
        relevant = levels >= j-1
        assert np.all(lookup[A][relevant] == prediction[relevant])

    rng = np.random.default_rng(42)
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
    print('all 256 signed gates on three majorities passed both projection identities')

    # For any two distinct bits, check the leading quadratic contraction.
    # Only the degree-three parity can yield a nonempty residual block index here.
    y = labels[np.flatnonzero(levels == 3)[0]]
    y3 = np.zeros(len(x), dtype=int)
    for A in combinations(range(d), 3):
        odd = x[:, A].prod(axis=1)
        y3 += odd * (odd @ y)
    for i, j in combinations(range(d), 2):
        actual = x.T @ (y3 * x[:, i] * x[:, j]) // len(x)
        predicted = np.zeros(d, dtype=int)
        if i//n != j//n and j < r*n:
            other = 3-i//n-j//n
            predicted[other*n:(other+1)*n] = (x[:, 0]*x[:, 3]*x[:, 6]) @ y
        assert np.array_equal(actual, predicted)
    print('quadratic contraction at all pairs of positions passed')


def differences():
    # A finite-difference witness for majority of three hidden majorities.
    from math import comb
    n, k = 21, 3
    h = 3
    direction = np.array([1, -1, 0])
    counts = np.array([9, 20, 5])
    def majority(j):
        return np.sign(np.sign(2*j-n).sum())
    def delta(f):
        return sum((-1)**(k-i)*comb(k, i)*f(counts+i*h*direction)
                   for i in range(k+1))
    assert delta(majority) == 2
    for j in range(k):
        assert delta(lambda x: (2*x[0]-n)**j) == 0
    assert delta(lambda x: int(x.sum())**9) == 0
    print('witness along the missing direction preserves label signal and kills lower powers')


if __name__ == '__main__':
    examples()
    projections()
    differences()
