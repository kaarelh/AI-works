"""Certify the Gaussian bias sign for 1 <= n <= 24 (k = 2n+1)."""
from flint import arb as R, ctx
from math import factorial
ctx.prec=300
N=24
M=48
length=30
# For 1 <= n <= 24, |b| <= 30.
strip = R.pi()/2 * (R(31).exp()) * (2*R.pi()).sqrt() * 2**24 * (1 + factorial(48)//(2**24 * factorial(24)))
print("strip",strip)
error=2*strip/((2*R.pi()*M).exp()-1)+2*R(length)**48*(-R(length)**2/2).exp()
assert error < R("1e-69")
A=R(0,'1e-69')
pi=R.pi()
ts=[R(j)/M for j in range(1, length*M+1)]
weights=[2*(-t*t/2).exp() * (pi*t/2)/(pi*t/2).sinh()/M for t in ts]
ws=[None]+[[w*t**(2*n) for w,t in zip(weights,ts)] for n in range(1,N+1)]
def val(n,x):
    return A+sum(w*(t*x).cos() for w,t in zip(ws[n],ts))
def bracket(n,x,y):
    # Use secant only to propose a center. Direct checks below certify every bracket.
    u=val(n,x); v=val(n,y)
    for _ in range(12):
        z=((x*v-y*u)/(v-u)).mid()
        if not z.is_finite() or z<0 or z>30:
            break
        if abs(z-y)<R('1e-19'):
            r=R('1e-18')
            left=(z-r).lower(); right=(z+r).upper()
            if val(n,left)*val(n,right)<0:
                return z+R(0,'1.1e-18')
        x,u=y,v
        y,v=z,val(n,z)
    raise ValueError(n, x, y)
brackets=[[] for i in range(N+1)]
for i in range(241):
    x=R(i)/8
    c=[(t*x).cos() for t in ts]
    for n in range(1,N+1):
        q=A+sum(a*b for a,b in zip(ws[n],c))
        s=(-1)**len(brackets[n])
        if q*s<0:
            brackets[n].append((x-R(1)/8,x))
print("root bracket counts", [len(x) for x in brackets], flush=True)
for n in range(1,N+1):
    assert n==len(brackets[n])
    roots=[bracket(n,x,y) for x,y in brackets[n]]
    for r,(x,y) in zip(roots,brackets[n]):
        assert r>x and r<y and val(n,r.lower())*val(n,r.upper())<0
    sig=1-2*sum((-1)**i*(r/R(2).sqrt()).erfc() for i,r in enumerate(roots))
    print(n,sig,flush=True)
    assert sig>0
