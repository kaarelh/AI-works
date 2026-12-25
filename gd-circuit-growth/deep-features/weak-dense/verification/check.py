#!/usr/bin/env python3
"""Small exact partition and numerical chain-rule checks. Requires NumPy."""
from itertools import product
from collections import Counter
import numpy as np

def partition(u,y):
    cells=[np.arange(len(y))]
    history=[len(cells)]
    while True:
        new=[]
        means=np.stack([v for c in cells for v in (u[c].sum(0),y[c]@u[c])])
        for c in cells:
            sc=u[c]@means.T
            _,idx=np.unique(sc,axis=0,return_inverse=True)
            idx=idx.reshape(-1)
            new.extend(c[idx==i] for i in range(idx.max()+1))
        if len(new)==len(cells): break
        cells=new
        history.append(len(cells))
    for c in cells:
        assert np.all((len(c)*y[c]-y[c].sum())@u[c] == 0)
    return history, cells

def truth_tables():
    u=np.array(list(product([-1,1],repeat=3)),dtype=int)
    counts=Counter()
    for seq in product([0,1],repeat=8):
        y=np.asarray(seq)
        h,c=partition(u,y)
        counts[len(h)-1,all(np.all(y[a]==y[a[0]]) for a in c)]+=1
    for (rounds,good),n in sorted(counts.items()):
        print("3-bit truth tables:",rounds,"rounds, pure" if good else "rounds, mixed",n)
    u=np.array(list(product([-1,1],repeat=6)),dtype=int)
    y=np.ones(len(u),dtype=int)
    for i in range(4,-1,-2):
        diff=(u[:,i]-u[:,i+1])//2
        y=(diff==0)+diff*y
    h,_=partition(u,(y+1)//2)
    assert h==[1,3,9,27]
    print("three successive pair distinctions:",h)

def gradient():
    rng=np.random.default_rng(17)
    d,m,H=8,7,5
    x=rng.choice([-1.,1.],size=(29,d))
    y=rng.uniform(size=len(x)).round()
    params=[rng.normal(size=(m,d))/np.sqrt(d)]
    params.extend(rng.normal(size=(m,m)) for _ in range(H-1))
    params.extend(rng.normal(size=m) for _ in range(H+1))
    params.append(np.array(0.2))
    def loss(p):
        h=[x]
        for l in range(H):
            z=h[-1]@p[l].T/(np.sqrt(m) if l else 1)+p[H+l]
            h.append(1/(1+np.exp(-z)))
        r=y-(p[-1]+h[-1]@p[-2]/m)
        inc=[None]*len(p)
        inc[-1]=r.mean()
        inc[-2]=r@h[-1]/len(x)
        k=r[:,None]*p[-2]
        for l in reversed(range(H)):
            k=k*h[l+1]*(1-h[l+1])
            inc[H+l]=k.mean(0)
            inc[l]=k.T@h[l]/len(x)/(np.sqrt(m) if l else 1)
            if l:
                k=k@p[l]/np.sqrt(m)
        return r@r/len(x)/2,inc
    _,inc=loss(params)
    for _ in range(60):
        v=[rng.normal(size=u.shape) for u in params]
        def obj(e):
            return loss([p+e*z for p,z in zip(params,v)])[0]
        fd=(obj(1e-6)-obj(-1e-6))/2e-6
        assert abs(fd+sum(np.sum(a*b) for a,b in zip(v[:-1],inc[:-1]))/m+v[-1]*inc[-1])<1e-8
    print("60 finite-difference checks at five hidden layers passed")

def path():
    # Gauss-Hermite evaluation at the first step.
    a,w=np.polynomial.hermite.hermgauss(48)
    a*=np.sqrt(2); w/=np.sqrt(np.pi)
    for mu in (0.25,0.5,1):
        eta=1e-5
        v=eta*mu*a/8
        b=eta*mu*a/4
        readout=a+eta*mu/2
        h=np.linspace(0,1,11)[:,None]
        s=1/(1+np.exp(-(b+v*h)))
        back=(v*readout*s*(1-s))@w
        assert np.max(np.abs(back/eta-mu/32))<1e-9
    print("initial backwards coefficient at three means passed")

if __name__=='__main__':
    truth_tables()
    gradient()
    path()
