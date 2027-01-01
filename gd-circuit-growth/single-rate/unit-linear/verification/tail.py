"""One-dimensional checks in the large layer index induction."""
from flint import arb as R, ctx
ctx.prec=160

def values(q):
    out=[R(0)]*5
    n=22
    for i in range(0,12*n+1):
        x=R(i)/n
        weight=(-x*x/2).exp()/(2*R.pi()).sqrt()/n*(2 if i else 1)
        u=(x*q.sqrt()).tanh()
        m=1-u*u
        mp=-2*u*m
        mpp=(6*u*u-2)*m
        out=[a+weight*b for a,b in zip(out,[m,m*m,mp*mp,m*mpp,u*mp])]
    return [v+R(0,'1e-15') for v in out]
a,b=R('1.4638'),R('1.4639')
assert 2-values(a)[0]>a and 2-values(b)[0]<b
_,n,A,B,C=values(R('1.4637').union(R('1.4640')))
for x,(l,h) in zip([n,A,B,C],[('.398','.400'),('.273','.275'),('-.388','-.385'),('-.276','-.273')]):
    print(x)
    assert x>R(l) and x<R(h)
