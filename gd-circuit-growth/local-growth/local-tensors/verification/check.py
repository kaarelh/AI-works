"""Small deterministic checks for the local tensor characterization."""

from fractions import Fraction as F
from itertools import combinations, product
from math import comb, pi, prod, sin, cos, tanh, sinh

# A level-three test and two bounded factors, stored by ordered set.
d = 6
A = {s: F(j - 8, 47) for j, s in enumerate(combinations(range(d), 3))}
u = {i: F(2 - i, 6) for i in range(d)}
v = {s: F(j - 7, 20) for j, s in enumerate(combinations(range(d), 2))}


def dot_test(x):
    return sum(c * prod(x[i] for i in s) for s, c in A.items())


def dot_linear(x):
    return sum(c * x[i] for i, c in u.items())


def dot_quadratic(x):
    return sum(c * x[i] * x[j] for (i, j), c in v.items())


cube = list(product((-1, 1), repeat=d))
lhs = sum(dot_test(x) * dot_linear(x) * dot_quadratic(x) for x in cube) / len(cube)
rhs = sum(c * u[i] * v[tuple(j for j in s if j != i)]
          for s, c in A.items() for i in s)
assert lhs == rhs
print("Projected product contraction:", lhs)

# Spin masking isolates one selected Walsh level by interpolation in theta.
nodes = [F(2*j, d) - 1 for j in range(d+1)]


def lagrange(x, level):
    rest = [y for y in nodes if y != x]
    return (sum(prod(-z for z in subset) for subset in combinations(rest, d - level))
            / prod(x-y for y in rest))


for level in range(d+1):
    coeff = [lagrange(x, level) for x in nodes]
    for j in range(d+1):
        assert sum(c*x**j for c, x in zip(coeff, nodes)) == int(j == level)
print("All level-isolation identities verified through degree 6.")

# Inversion for a single row using a direct product of sines / cosines.
w = [0.21, -0.12, 0.5, -0.47, 0.8, 0.18]
val = sum(float(dot_test(x))*tanh(sum(a*b for a, b in zip(w, x))) for x in cube) / len(cube)


def integrand(t):
    if t == 0:
        return 0.0
    # Cubic characters have sign -1 in the sine expansion.
    return -sum(float(c) * prod(sin(t*z) if j in s else cos(t*z)
                               for j, z in enumerate(w)) for s, c in A.items()) / sinh(pi*t/2)


step, n = 0.002, 12000
integral = step * sum((1 if i in (0, n) else 4 if i % 2 else 2)
                      * integrand(i*step) for i in range(n+1)) / 3
assert abs(val - integral) < 1e-11
print("Tanh pairing, cube and integral: %.12f, %.12f" % (val, integral))

# Low-order moment formula for Gaussian diagonal sums of cubics.
# If Y_j is a product of three independent standard normals then
# E Y_j^2=1 and E Y_j^4=27. If two factors are Gaussian, E Y_j^4=9.
def fourth_moment(terms, bits):
    return F(terms * 3**bits + 6*comb(terms, 2), terms**2)


for q in (1, 3, 7, 10):
    disjoint = fourth_moment(q, 3)
    shared = 3 * fourth_moment(q, 2)
    assert disjoint == 3 + F(24, q)
    assert shared == 9 + F(18, q)
    assert (disjoint < shared) == (q > 1)

for b in [F(1, 12), F(1, 4), F(2, 5), F(1, 2)]:
    powers = (6*b, 1+4*b, min(2+2*b, 1+6*b))
    if b == F(1, 2):
        assert powers == (3, 3, 3)
    else:
        assert powers[0] < powers[1] < powers[2]
    print("Width powers at beta=%s:" % b, ", ".join(map(str, powers)))
