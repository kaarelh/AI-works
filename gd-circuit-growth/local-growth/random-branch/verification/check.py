"""Exact finite identities used in the three-group construction."""
from fractions import Fraction as F
from itertools import product


def det(rows):
    if len(rows) == 1:
        return rows[0][0]
    return sum((-1)**i*a*det([r[:i] + r[i+1:] for r in rows[1:]])
               for i, a in enumerate(rows[0]))


def mod(x, p=101):
    return (x.numerator * pow(x.denominator, -1, p)) % p


def symmetric(x, j):
    from math import prod
    from itertools import combinations
    return sum(prod(z) for z in combinations(x, j))


def Jmatrix(t):
    J = [[F() for _ in range(4)] for _ in range(3)]
    J4 = F()
    for x in product([-1, 1], repeat=5):
        s = sum(x[:3])
        r = sum(x[3:])
        z = F(4)**s * F(t)**r
        phi = (z-1)/(z+1)
        dp = 1 - phi**2
        J4 += dp*x[0]*x[1]*x[2]*x[3]/32
        for j, (a, b) in enumerate([(3, 0), (2, 1), (1, 2), (3, 2)]):
            K = symmetric(x[:3], a)*symmetric(x[3:], b)
            for row, S in zip(J, [phi, s*dp, r*dp]):
                row[j] += S*K/32
    return J, J4


J, _ = Jmatrix(9)
Jm = [[mod(x) for x in row] for row in J]
print("J mod 101 =", Jm)
r = [(-1)**i*det([row[:i]+row[i+1:] for row in J]) for i in range(4)]
print("r mod 101 =", list(map(mod, r)))
assert all(sum(u*v for u, v in zip(row, r)) == 0 for row in J)
a, b, c, _ = J[0]
P = [-2*c, -4*b, 6*c-6*a, 3*b]
B = [3*r[2], 6*r[1], r[0]]
print("P descending mod 101 =", list(map(mod, P)))
print("B descending mod 101 =", list(map(mod, B)))
Res = det([P+[0], [0]+P, B+[0, 0], [0]+B+[0], [0, 0]+B])
print("Res mod 101 =", mod(Res))
assert mod(Res) == 95
_, E4 = Jmatrix(4)
print("Fourth degree tangent coefficient at log 2 =", E4)
assert E4 == F(12230514, 177555625)
print("Passed.")
