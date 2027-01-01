"""Single-coordinate influences of majority and the masked clock."""
from fractions import Fraction
from math import comb, sqrt, pi

for n in (1,3,5,101,1001):
    c=Fraction(comb(n-1,(n-1)//2),2**(n-1))
    exact=sum(comb(n,i)*abs(2*i-n) for i in range(n+1))
    assert Fraction(exact,n*2**n)==c
    l2=float(n*c*c)
    lam2=l2/27
    assert abs(1/(12*4*lam2)-9/(16*l2))<1e-12
    print(f"bits={n}, linear mass={l2:.8f}, relative time={1/l2:.6f}")
assert 0 < l2-2/pi < 1e-3
