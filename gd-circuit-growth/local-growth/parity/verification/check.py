"""Finite checks of the parity correction and the homogeneous growth time."""
from itertools import product, combinations
from math import tanh, prod, isclose

for k in (3, 5, 7, 9):
    X = list(product((-1, 1), repeat=k))
    y = [(-1)**((k-1)//2)*prod(x) for x in X]
    h = [tanh(0.6 * sum(x)) for x in X]
    c = sum(a*b for a,b in zip(y,h))/len(X)
    assert c > 0
    residual = h.copy()
    for degree in range(1,k,2):
        for I in combinations(range(k), degree):
            col = [prod(x[i] for i in I) for x in X]
            beta = sum(a*b for a,b in zip(col,h))/len(X)
            residual = [a-beta*b for a,b in zip(residual,col)]
    assert max(abs(a-c*b) for a,b in zip(residual,y)) < 1e-12
    # Equal coordinates, rate kappa=1. Then u'=2u^k, u(0)=1/k.
    # Integrate after the substitution v=1/(k*u).
    n = 10000
    J = sum(((i+.5)/n)**(k-2) for i in range(n))/n
    T = k**(k-1) * J / 2
    assert isclose(T, k**(k-1)/(2*(k-1)), rel_tol=3e-8)
    print(f"k={k}, signed coefficient={c:.7f}, equal-direction clock={k**(k-1)/(2*(k-1)):.6f}")
