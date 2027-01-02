"""Small exact identity checks. The theorem uses sufficiently large fixed blocks."""
from fractions import Fraction as F
from math import comb, prod
from itertools import product

def tanh_multiple(t, n):
    r = F(0)
    for _ in range(abs(n)):
        r = (r+t)/(1+r*t)
    return r if n >= 0 else -r

def elementary(j, n, positive):
    return sum((-1)**(j-i)*comb(positive, i)*comb(n-positive, j-i)
               for i in range(j+1))

for n in (8, 15, 27):
    a = [tanh_multiple(F(1, 5), 2*i-n) for i in range(n+1)]
    for j in (3, 5, 7):
        t = sum(comb(n,i)*elementary(j,n,i)*a[i] for i in range(n+1))
        assert t * (-1)**((j-1)//2) > 0
    for i,j in product(range(8), repeat=2):
        gram = sum(comb(n,b)*elementary(i,n,b)*elementary(j,n,b)
                   for b in range(n+1))
        assert gram == (2**n*comb(n,i) if i == j else 0)
    print(f"n={n}: signed tanh tests and orthogonality through degree 7 passed.")
# Two independent 4-bit parities supply a uniform draw in 0,...,3.
# No nonconstant terms of degree <=3 are introduced by thresholding.
x = list(product((-1, 1), repeat=8))
for threshold in range(5):
    def out(a):
        u,v = prod(a[:4]), prod(a[4:])
        return 1 if (1+u)+(1+v)//2 < threshold else -1
    assert sum(map(out, x)) == len(x)*(F(threshold,2)-1)
    for mask in x:
        if 1 <= mask.count(1) <= 3:
            assert not sum(out(a)*prod(t for t,j in zip(a, mask) if j==1) for a in x)
print("Exact dyadic lift checked at all quarter thresholds.")
for k in range(3, 14, 2):
    for l in range(k+2, 24, 2):
        assert F(2*k-2, 2*l-2) == F(k-1,l-1) < 1
        assert k-1 + F(1,100) < k < l
print("Clock and radius powers checked.")
