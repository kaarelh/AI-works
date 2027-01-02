"""Algebra and elementary finite tests, not an asymptotic simulation."""
from fractions import Fraction as F
from itertools import combinations
from math import factorial, sqrt

ordinary = edges = 0
for l in range(3, 20, 2):
    exps = set(F(i, 23) for i in range(1, 23*l))
    exps.update(F((k-1)*l, l-1) for k in range(3,l,2))
    for beta in exps:
        slope = beta * F(l-1,l)
        a = next(i for i in range(1, l+1, 2) if i-1 > slope)
        assert 3 <= a <= l and a > beta
        assert 1+slope < min(beta+1,a)
        if a-3 == slope:
            k = a-2
            assert k-1 < beta < k and 1+beta*F(l-2,l) < k
            edges += 1
        else:
            assert a-3 < slope
            ordinary += 1
print("Width powers:", ordinary, "strict cases and", edges, "equalities.")
for k in (3, 5):
    # E[J J^T] without d^{1-k} on distinct k-sets via equality of monomials.
    indices = list(combinations(range(8),k))
    for s in indices:
        for t in indices:
            matches = sum(set(s)-{a} == set(t)-{a} for a in set(s)&set(t))
            assert matches == k*int(s==t)
    print("Derivative covariance identity checked on",len(indices),"columns at k =",k)
for l in (5,7,9):
    h = 1/(l-1)
    F0 = (1-h*h)**(l/2)
    slope = -l*h*(1-h*h)**(l/2-1)
    assert abs(F0+slope*(1-h)) < 1.e-12
    def envelope(z):
        return (1-z*z)**(l/2) if z <= h else F0+slope*(z-h)
    grid = [i/10000 for i in range(10001)]
    y = [envelope(z) for z in grid]
    assert all(b >= (1-z*z)**(l/2)-1.e-12 for b,z in zip(y,grid))
    assert all(a+c <= 2*b+1.e-12 for a,b,c in zip(y,y[1:],y[2:]))
    k=l-2
    def value(z):
        return envelope(z)**2/(.1+max(1/sqrt(factorial(k))-sqrt(k)*z,0)**2)
    assert value(0)<max(map(value,grid))<10
    print(f"l={l}: scalar envelope on grid passed, join at 1/{l-1}.")
