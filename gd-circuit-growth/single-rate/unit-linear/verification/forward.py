"""Enclose old Gaussian moments and the forward law excluding delta."""
from flint import arb as R, ctx
from functools import lru_cache
from math import ceil
ctx.prec=220
pi=R.pi()
err=R(0,'1e-43')
c1=(2/pi).sqrt()
@lru_cache(None)
def grid(n, half=False):
    return [(R(i)/n,(-(R(i)/n)**2/2).exp()/(2*pi).sqrt()/n*(2 if half and i else 1))
            for i in range(0 if half else -16*n,16*n+1)]
def smooth(mu,v):
    assert v>0 and v<5
    E=err+R(0,mu.rad()+v.rad()*3)  # heat equation in v
    x=mu.mid()
    sig=v.mid().sqrt()
    n=max(4,ceil(26*float(sig.upper())))
    assert sig*26<=n
    a,b=R(0),R(0)
    for z,w in grid(n):
        h=(x+sig*z).tanh()
        a+=w*h
        b+=w*(1-h*h)
    return a+E,b+E
def old_val(q,t,r,b,c):
    assert q>=1 and q<1.5 and t>q and t<=2
    active=r!=0
    v=1+r-c*c/q
    if active:
        assert b>0 and b<1 and b*b<=v and c>0 and c/q.sqrt()<1.3
    data=[]
    E0=E1=E2=R(0)
    for x,w in grid(95,True):
        h,d=smooth(q.sqrt()*x,t-q)
        E0+=w*h*h
        E1+=w*d
        E2+=w*d*d
        data.append((x,w,h,d))
    norm=(E2+err).sqrt()
    if not active:
        return (1+E0+err,2-E1+err,R(1),c1,R(1)),norm
    assert norm > R('.57')
    E3=E4=E5=R(0)
    for x,w,h,d in data:
        f,m=smooth(c*x/q.sqrt(),v+(b*d/norm)**2)
        E3+=w*m
        E4+=w*d*m
        E5+=w*h*f
    return (1+E0+err,2-E1+err,1-E3+err,b/norm*(E4+err),1+E5+err),norm
state=(R(1),R(2),R(0),R(0),R(0))
with open('forward.txt','w') as out:
    for l in range(1,18):
        y,n=old_val(*state)
        if l>=2:
            def fmt(a):
                s=a.mid().str(27,radius=False)
                assert abs(R(s)-a)<R('1e-21')
                return s
            print(*[fmt(a) for a in (*state,n)],file=out,flush=True)
            print("layer",l,*["%.10g"%float(a) for a in (*state,n)],flush=True)
        state=y
