"""Finite arithmetic checks for the Taylor thresholds paper. Python 3.9+."""

from fractions import Fraction as R
from itertools import combinations, product
from math import acos, comb, pi, prod, sqrt

# Exact Fourier coefficients for tanh(log(2) * sum x) and local decisions.
cube = list(product((-1, 1), repeat=5))
theta = {}
for size in range(6):
    for indices in combinations(range(5), size):
        def char(x):
            return prod(x[i] for i in indices)

        def tanh_scaled(x):
            u = R(4) ** sum(x)
            return (u - 1) / (u + 1)

        c = sum(tanh_scaled(x) * char(x) for x in cube) / len(cube)
        assert theta.setdefault(size, c) == c
for x in cube:
    def k(size):
        return sum(prod(bits) for bits in combinations(x, size))
    decision = (1 if sum(x) > 0 else -1) * (-1 if abs(sum(x)) == 5 else 1)
    assert k(1) - k(3) + k(5) == 4 * decision

assert theta[3] < 0 and theta[3] / theta[5] == R(-289, 531)
assert 10 * 289**2 + 531**2 == 1117171
print("Five-bit coefficients:", ", ".join(str(v) for v in theta.values()))
print("Sign errors for cubic projections")
for a, b in [(-289, 531), (-1, 1)]:
    sigma = sqrt(10*a*a / (10*a*a + b*b))
    print(f"  weights ({a},{b}) -> {acos(sigma) / pi:.9f}")


# Evaluate tanh derivatives by P_{j+1}(z) = (1-z^2) P_j'(z)
# at z=tanh(log(2))=3/5, then test the high-derivative matrices.
def derivatives(max_order):
    p = [0, 1]
    for _ in range(max_order + 1):
        yield sum(v * R(3, 5)**j for j, v in enumerate(p))
        q = [0] * (len(p) + 1)
        for j, v in enumerate(p[1:], 1):
            q[j-1] += j * v
            q[j+1] -= j * v
        p = q


def full_rank(mat):
    for j in range(len(mat)):
        pivot = next((i for i in range(j, len(mat)) if mat[i][j]), None)
        if pivot is None:
            return False
        mat[pivot], mat[j] = mat[j], mat[pivot]
        mat[j] = [z / mat[j][j] for z in mat[j]]
        for i in range(j+1, len(mat)):
            mat[i] = [x - y*mat[i][j] for x, y in zip(mat[i], mat[j])]
    return True


vals = list(derivatives(144))
for t in range(4):
    columns = [(r, v) for r in range(t+1) for v in range(r+1)]
    for start in [8, 31, 120]:
        matrix = [[comb(n, v) * vals[n+r-v] for r, v in columns]
                  for n in range(start, start + len(columns))]
        assert full_rank(matrix)
print("All 12 sample derivative matrices have full rank over the rationals.")

# Exact interpolation identity for isolating the linear displacement.
for order in range(1, 12):
    nodes = [R(2*j, order) - 1 for j in range(order+1)]
    coeff = [sum(prod(-v / (x-v) for v in nodes if v != x and v != u) / (x-u)
                 for u in nodes if x != u) for x in nodes]
    for r in range(order+1):
        assert sum(c*x**r for c, x in zip(coeff, nodes)) == int(r == 1)
print("Linear isolation by signed interpolation holds for orders 1 through 11.")


def balance(alpha, beta, gamma, degree, order, free):
    linear = alpha + 1 - 2*beta - degree
    if free:
        linear = max(linear, alpha - degree)
    sparse = alpha - degree + (1 - 2*beta)*min(order, degree) - gamma
    return max(linear, sparse)


for beta, gamma, order, free in product([R(1, 6), R(1, 2), R(3, 4)],
                                         [0, R(1, 4), 1],
                                         [1, 3, 9], [False, True]):
    exps = [balance(2, beta, gamma, l, order, free) for l in range(1, 10, 2)]
    assert all(x > y for x, y in zip(exps, exps[1:]))
assert balance(2, R(1, 6), R(1, 3), 5, 5, False) == 0
print("Balanced exponents decrease on the test grid. The five-parity crossover is 1/3.")
