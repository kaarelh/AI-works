"""Construct and check approximate reserves for the many-answer update in H.5.

Pure Python 3.10+, no dependencies. This is a numerical illustration using
floating point, not a source of certified interval bounds. All example classes
are convex hulls of explicit extreme laws. Each example uses the affine lines
over a prime field from H.1. The reported first-order gap is computed afresh.
"""
from math import fsum, log, sqrt
from random import Random


def dot(a,b):
    return fsum(x*y for x,y in zip(a,b))


def norm2(v):
    return dot(v,v)


def gamma(n):
    return sqrt(1-1/n)


def information(w,Q,r):
    n = len(r)
    v = [fsum(row) for row in w]
    S = [fsum(z) for z in zip(*w)]
    # Compute h without subtracting two nearly equal numbers.
    H = [sqrt(2*fsum(z[i]*z[j] for i in range(n) for j in range(i)))
         for z in zip(*w)]
    if any(q and h <= 0 for q,h in zip(Q,H)):
        return float('-inf'), None, None, None
    value = fsum(q*log(h) for q,h in zip(Q,H) if q)-norm2(v)/2-2*dot(r,v)
    witness=[s/h if q else 1/gamma(n) for s,h,q in zip(S,H,Q)]
    updates=[[(s-x)/h if q else gamma(n) for s,x,h,q in zip(S,row,H,Q)]
             for row in w]
    grad = [[(q*x/h if q else 0)-v[i]-2*r[i]
             for q,h,x in zip(Q,H,row)] for i,row in enumerate(updates)]
    return value, witness, updates, grad


def combine(w,u,t):
    return [[a*(1-t)+b*t for a,b in zip(l,r)] for l,r in zip(w,u)]


def audit(w,Q,r,tau,P):
    value, witness, updates, grad = information(w,Q,r)
    best,i,j=max((dot(p,grad[i]),i,j)
                 for i,group in enumerate(P) for j,p in enumerate(group))
    gap=tau*best-fsum(dot(a,b) for a,b in zip(w,grad))
    u=[[0.0 for _ in Q] for _ in r]
    u[i]=[tau*x for x in P[i][j]]
    return max(0.0,gap), u, updates, witness


def solve(M,Q,r,tau,P,budget=220,tolerance=1e-5):
    w=[[tau*x/len(P) for x in M] for _ in P]
    for _ in range(budget):
        gap,u,_,_=audit(w,Q,r,tau,P)
        if gap<tolerance:
            break
        # The objective along the segment is concave. Locate a derivative root.
        lo,hi=0.0,1.0
        for _ in range(18):
            t=(lo+hi)/2
            _,_,_,grad=information(combine(w,u,t),Q,r)
            delta=fsum(dot(x,g)-dot(y,g) for x,y,g in zip(u,w,grad))
            if delta>0:
                lo=t
            else:
                hi=t
        w=combine(w,u,(lo+hi)/2)
    gap,_,updates,witness=audit(w,Q,r,tau,P)
    return updates,witness,gap


def affine_models(n):
    # Tested with prime n. Outcomes are all (x,y) in lexicographic order.
    return [[[(1/n if (i*x+c-y)%n==0 else 0.0)
              for x in range(n) for y in range(n)]
             for c in range(n)] for i in range(n)]


def check(n,steps):
    rng=Random(445+n)
    P=affine_models(n)
    M=[1/(n*n)]*(n*n)
    for i in range(n):
        for j in range(i):
            for p in P[i]:
                for q in P[j]:
                    assert abs(fsum(a*b/m for a,b,m in zip(p,q,M))-1)<1e-10
    r=[gamma(n)]*n
    tau=1/gamma(n)
    for t in range(steps):
        Q=[rng.randint(0,10) for _ in M]
        Q=[a/sum(Q) for a in Q]
        R,T,gap=solve(M,Q,r,tau,P)
        costs=[]
        for i in range(n):
            new=[x*sqrt(q/m) for x,q,m in zip(R[i],Q,M)]
            worst=max(dot(new,p) for p in P[i])
            costs.append(worst/r[i])
            assert worst<=r[i]+gap/(2*tau)+1e-8
            assert worst<=(1+gap)*r[i]+1e-8
        for k,Tk in enumerate(T):
            soc=1+fsum(max(0,Tk-row[k])**2 for row in R)
            assert soc<=Tk*Tk+1e-8
            assert fsum(max(0,1-gamma(n)*row[k]) for row in R)<=1+1e-8
        # Follow one history while auditing feasibility at all outgoing symbols.
        k=rng.choices(range(len(M)), weights=Q)[0]
        r=[row[k] for row in R]
        tau=T[k]
        print(f"answers={n} step={t+1} FW gap={gap:.6g} worst ratio={max(costs):.6g}")


if __name__=="__main__":
    check(2,5)
    check(3,5)
    check(5,5)
