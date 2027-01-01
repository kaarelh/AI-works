"""Exact checks for the matched weight profiles."""
from fractions import Fraction as F
from math import comb, prod
from itertools import product
def digits(x):
    while x:
        yield x%4
        x//=4
for q in (3,5,9,17):
    if q<17:
        points=list(product([-1,1], repeat=q))
        signs=[1 if sum(x)>0 else -1 for x in points]
    total=F()
    L=F()
    for j in range(1,q+1,2):
        u=sum((-1)**i*comb(j,i)*comb(q-j,h-i)*(1 if 2*h<q else -1)
              for h in range(q+1) for i in range(max(0,h+j-q),min(j,h)+1))
        u=F(u,2**q)
        if q<17:
            assert u==F(sum(y*prod(x[:j]) for x,y in zip(points,signs)),2**q)
        total+=comb(q,j)*u*u
        c=u/(8*2**j)
        A=[c*2**h for h,v in enumerate(digits(comb(q,j))) for _ in range(v)]
        L+=sum(map(abs,A))
        assert sum(a*a for a in A)==comb(q,j)*c*c
        assert all((2**(2*q+4)*a).denominator==1 for a in A)
        if j==1:
            assert u==F(comb(q-1,(q-1)//2),2**(q-1))
            print(q,'first energy',q*c*c/4,'concentration ratio',max(A)/c)
    assert L<=F(1,2) and total==1
for b in range(2,9):
    V=range(1,2**b)
    words={tuple((j&x).bit_count()%2 for x in V) for j in V}
    assert len(words)==len(V) and all(sum(v)==2**(b-1) for v in words)
print("Address injection and constant weights checked through eight address bits.")
