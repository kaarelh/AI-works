"""Exact finite parts of the heat identity and mixed-difference calculation."""
from fractions import Fraction as F
from itertools import combinations

for p in range(1, 9):
    for k in (3, 5, 7):
        for degree in range(p+1):
            for S in combinations(range(p), degree):
                for l in range(10):
                    if (l + degree) % 2:
                        continue
                    for i in range(p):
                        toggled = degree + (-1 if i in S else 1)
                        lhs = int(degree+l >= k-1) - int(toggled+l >= k)
                        rhs = int(degree+l == k-1 and i in S)
                        assert lhs == rhs
print("Hermite-Walsh masks checked through p = 8, Hermite order 9, k = 3, 5, 7.")


def cosh2(z):
    # z = exp(argument)
    return (z*z + 1/(z*z))/2


def h(z):
    return 2/(1+cosh2(z))


for a in (F(3, 2), F(2), F(3)):
    for b in (F(2), F(4), F(5)):
        for t in (F(1), F(4, 3), F(2), F(6)):
            u = cosh2(t)
            A = cosh2(a*b)
            B = cosh2(a/b)
            lhs = h(t*a*b) + h(t/a/b) - h(t*a/b) - h(t*b/a)
            rhs = 4*(A-B)*(u**3-(A*B+2)*u-(A+B))/((u+A)**2*(u+B)**2)
            assert lhs == rhs
print("Mixed second difference identity checked at 36 exact rational parameter triples.")
print("Passed.")
