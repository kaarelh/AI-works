"""Exact checks for the tangent corrections and the finite target."""
from itertools import combinations, product
from math import prod
from fractions import Fraction as F


def symmetric(x, k):
    return sum(prod(s) for s in combinations(x, k))


def tests(x, b, prime=None):
    a, c = sum(x[:5]), sum(x[5:])
    if prime:
        t = pow(2, 2*a, prime)*pow(b, 2*c, prime) % prime
        z = (t-1)*pow(t+1, -1, prime) % prime
    else:
        t = F(2)**(2*a) * b**(2*c)
        z = (t-1)/(t+1)
    return [z, a*(1-z*z), c*(1-z*z)]


def columns(x):
    a, c = x[:5], x[5:]
    return [prod(a), symmetric(a, 4)*sum(c), symmetric(a, 3)*symmetric(c, 2),
            -symmetric(c, 3), prod(c)]


def matrix(b, prime=None):
    data = [(tests(x, b, prime), columns(x)) for x in rows]
    return [[sum(t[i]*u[j] for t, u in data) for j in range(5)] for i in range(3)]


def det(t):
    return sum(t[0][i]*(t[1][(i+1) % 3]*t[2][(i+2) % 3] -
                        t[2][(i+1) % 3]*t[1][(i+2) % 3]) for i in range(3))


rows = list(product((-1, 1), repeat=10))
p = 1009
t = [[x % p for x in r[:3]] for r in matrix(3, p)]
print('Tangent matrix of sums mod 1009:', t)
assert t == [[988, 718, 919], [249, 855, 330], [89, 218, 988]]
assert det(t) % p == 114
print('Determinant mod 1009:', det(t) % p)

# One additional rational point close to r=0. This checks the construction
# of H3,H5, not the size of the attraction basin in the theorem.
t = matrix(F(101, 100))
q = det(t)
assert q != 0
for col in [3, 4]:
    coeff = []
    for i in range(3):
        coeff.append(det([[-row[col] if j == i else row[j]
                           for j in range(3)] for row in t])/q)
    for row in t:
        assert row[col] + sum(v*w for v, w in zip(row, coeff)) == 0
    values = [v[col]+sum(a*b for a, b in zip(v, coeff)) for v in map(columns, rows)]
    for triple in combinations(range(10), 3):
        got = sum(y*prod(x[i] for i in triple) for x, y in zip(rows, values))
        assert got == (-len(rows) if col == 3 and min(triple) >= 5 else 0)
    print('H' + str(2*col-3) + ': all tangent equations and 120 cubic tests passed.')
assert F(43, 100)*(61-3) > 23
print('High-degree label bound has slack through three derivatives.')
