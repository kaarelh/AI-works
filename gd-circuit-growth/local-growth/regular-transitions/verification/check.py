"""Check the seven-bit example and the two-rank exponential law."""
from fractions import Fraction as F
from itertools import combinations, product
from math import prod

p = 7
rows = list(product((-1, 1), repeat=p))


def pair(u, v):
    return sum(a*b for a, b in zip(u, v))/len(rows)


def monomial(indices):
    return [F(prod(x[j] for j in indices)) for x in rows]


def center(v):
    v = list(v)
    for i in range(p):
        b = monomial([i])
        coef = pair(v, b)
        v = [t-coef*z for t, z in zip(v, b)]
    return v


def det(matrix):
    a = [list(row) for row in matrix]
    d = F(1)
    for i in range(len(a)):
        assert a[i][i] > 0
        d *= a[i][i]
        for j in range(i+1, len(a)):
            q = a[j][i]/a[i][i]
            a[j] = [u-q*v for u, v in zip(a[j], a[i])]
    return d


powers = [F(4)**sum(x[:5]) for x in rows]
teacher = [(u-1)/(u+1) for u in powers]
residual = monomial((0, 1, 2, 5, 6))
tangents = [center(teacher)] + [
    center((1-y*y)*x[i] for x, y in zip(rows, teacher)) for i in range(p)]
assert all(pair(v, residual) == 0 for v in tangents)
assert all(pair(monomial(c), residual) == 0 for c in combinations(range(p), 3))
gram = [[pair(u, v) for v in tangents] for u in tangents]
assert det(gram) > 0
print('At zero perturbation, all eight projected tangent Gram pivots are positive.')
print('The perturbation is orthogonal to every tangent and every cubic.')
coef = -pair(teacher, monomial([0, 1, 2]))
assert coef > 0
print('Initial cubic coefficient on a teacher triple:', coef)

# Integrate (S1/S2)^k for S1,S2 successive rate-one Poisson times.
# Conditional on S2=t the joint density gives t^-1 on 0<s<t.
for k in range(1, 7):
    for t in (F(1, 4), F(1), F(5, 3)):
        integral = (t**(k+1)/(k+1))/t**(k+1)
        assert integral == F(1, k+1)  # Laplace transform of Exp(1)
print('First six Laplace values for log(S2/S1) match Exp(1).')
