"""Reproduce the finite orbit checks and interval certificates of the paper."""
from math import prod
from itertools import combinations,product
from enclose import first,second,path
from terms import cases,atoms
from heat import R,need,symmetric
import peaks,basin


def algebra():
    chars=list(combinations(range(5),3))
    points=list(product((-1,1),repeat=5))
    for rule in cases:
        n=cases[rule]
        rows=list(atoms(rule))
        need(all(sum(y*p*x[j] for x,p,y in rows)==0 for j in range(len(n))),"linear terms")
        g=[next(sign*y for x,p,y in rows for sign in (-1,1)
                if all(sign*x[j]==sum(t[sum(n[:j]):sum(n[:j+1])]) for j in range(len(n)))) for t in points]
        def query(t):
            s=sum(t[:3]); p=sum(t[3:])
            if rule=="P3":return (5*prod(t[:3])+(t[0]*t[1]+t[0]*t[2]+t[1]*t[2])*p+s*prod(t[3:]))
            if rule=="P2":return 2*(t[0]*t[1]*(3*t[2]+p)+prod(t[2:]))
            if rule=="tie":
                return 3*sum(prod(t[i] for i in x) for x in combinations(range(4),3))+sum(t[i]*t[j]*t[4] for i,j in combinations(range(4),2))
            return 2*(prod(t[2:])+sum(t[2:])*prod(t[:2]))
        for t,y in zip(points,g):
            e={"tie":3,"P2":2,"P3":3,"H":2}[rule]
            need(8*y==prod(t)*e-query(t),"projected values")
    for t in points:
        x,y,z,i,j=t
        group=x+y+z
        for m in (3,7):
            if m==3:
                f=1 if -i-j-2*x-2*y+3*z>0 else -1
                linear=-i-j-3*x-3*y+5*z
            else:
                # For P1 the flipped bit is the first, with weight four.
                b=4*x-3*y-3*z-i-j
                f=2*((b>0)-(b<0))-x+y+z
                linear=x+y+z-i-j
            d=prod(t)-m*x*y*z-(x*y+x*z+y*z)*(i+j)+group*i*j
            need(8*f-linear==d,"negative profiles")
        f=1 if 3*j>x+y+z+i else -1
        need(8*f==8*j-sum(t)-sum(prod(t[l] for l in a) for a in chars)-prod(t),"unanimity")
    print("All five-bit Fourier formulas checked.",flush=True)


def arrival(rule):
    early,late=path(rule)
    initial=first(rule,early)
    mid,rad=second(rule,late,initial)
    b=[x+symmetric(rad) for x in mid]
    r,a=b[-2:]
    need(abs(r)<R("0.00001") and a>0,"noise and readout")
    if rule=="tie":
        s,t=b[:2]
        v=[(-4*s).exp(),t.tanh()]
    elif rule=="P3":
        s,t=b[:2]
        v=[(-2*s).exp(),(s-2*t).tanh()]
    elif rule=="P2":
        s,c,t=b[:3]
        v=[(-2*c).exp(),(-2*(2*s-c-2*t)).exp(),(c-2*t).tanh()]
    else:
        t,s=b[:2]
        v=[(-2*s).exp(),(-2*(2*t-3*s)).exp()]
    need(all(z>R(l) and z<R(h) for z,(l,h) in zip(v,basin.bounds[rule])),"entry box")
    loss=0
    coefs=[0]*len(cases[rule])
    for x,p,g in atoms(rule):
        f=a*sum(t*i for t,i in zip(b,x)).tanh()-g
        loss+=p*f*f
        for j,y in enumerate(x):
            coefs[j]+=p*f*y
    loss-=sum(t*t/k for t,k in zip(coefs,cases[rule]))
    need(loss>0 and loss.sqrt()+a*abs(r)<R(basin.limits[rule]),"entry error")
    print(rule,"entry verified with error <",basin.limits[rule],flush=True)


if __name__=="__main__":
    algebra()
    peaks.check(3);peaks.check(7)
    for rule in cases: basin.verify(rule)
    for rule in cases: arrival(rule)
