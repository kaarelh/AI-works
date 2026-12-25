#!/usr/bin/env python3
"""Finite identities used in the proof. Requires NumPy."""
from itertools import product
from collections import Counter
from fractions import Fraction as F
from math import comb
import numpy as np

def chain(b,k):
    # Counts of block sums replace an exponential enumeration of input strings.
    values = tuple(range(-b,b+1,2))
    mult = {s: comb(b,(s+b)//2) for s in values}
    q = {s: (s>0)-(s<0) if 4*s*s>b else 0 for s in values}
    p = F(sum(mult[s] for s in values if q[s]),2**b)
    m = F(sum(mult[s]*s*q[s] for s in values),2**b)
    conditional = [Counter() for _ in range(k+1)]
    cells = [Counter() for _ in range(k+1)]
    coeff = [0]*k
    for x in product(values,repeat=k):
        y = 1
        w = z = 1
        for s in reversed(x):
            y = 1 if q[s]==0 else q[s]*y
            w *= mult[s]
        for t in range(k+1):
            cells[t][x[:t]] += w
            conditional[t][x[:t]] += w*y
            if t<k:
                z*=x[t]
                coeff[t]+=w*y*z
    for t in range(k):
        assert F(coeff[t],2**(b*k)) == m**(t+1)*(1-p if t<k-1 else 1)
    for t in range(k+1):
        err = 1-sum(F(v*v,cells[t][u]) for u,v in conditional[t].items())/2**(b*k)
        assert err == (p**t*(1-(1-p)**2) if t<k else 0)
    print(f"exact block identities at b={b}, k={k}, active probability {p}")

def gradient():
    rng=np.random.default_rng(51)
    d,m,H=6,9,4
    x=rng.choice([-1.,1.],size=(23,d))
    y=np.stack([np.ones(len(x)),x[:,1]*x[:,4]],axis=1)
    pars=[rng.normal(size=shape) for shape in [(m,d)]+[(m,m)]*(H-1)+[(m,)]*H+[(m,2)]]
    def loss(p):
        h=[x]
        for l in range(H):
            h.append(np.tanh(h[-1]@p[l].T/(np.sqrt(m) if l else 1)+p[H+l]))
        r=y-h[-1]@p[-1]/m
        k=(1-h[-1]**2)*(r@p[-1].T)
        inc=[None]*len(p)
        inc[-1]=h[-1].T@r/len(x)
        for l in reversed(range(H)):
            inc[H+l]=k.mean(0)
            inc[l]=k.T@h[l]/len(x)/(np.sqrt(m) if l else 1)
            if l:
                k=(1-h[l]**2)*(k@p[l])/np.sqrt(m)
        return np.sum(r*r)/len(x)/2,inc
    _,inc=loss(pars)
    for _ in range(40):
        v=[rng.normal(size=u.shape) for u in pars]
        def obj(e):
            return loss([p+e*z for p,z in zip(pars,v)])[0]
        fd=(obj(1e-6)-obj(-1e-6))/2e-6
        assert abs(fd+sum(np.sum(a*b) for a,b in zip(v,inc))/m)<1e-8
    print("40 common-rate gradient checks at four hidden layers passed")

def response():
    rng=np.random.default_rng(34)
    m=63
    # Fill rectangular blocks bit by bit using the conditional Gaussian formula.
    g=rng.normal(size=(m,m))/np.sqrt(m)
    left=np.empty((m,0)); right=left.copy()
    for step in range(8):
        if step%2:
            right,left=left,right
            g=g.T
        z=rng.normal(size=m)
        z-=right@(right.T@z)/m
        z*=np.sqrt(m)/np.linalg.norm(z)
        reply=g@z
        saved=left@((g.T@left).T@z)/m
        fresh=reply-left@(left.T@reply)/m
        assert np.linalg.norm(reply-saved-fresh)<1e-12
        right=np.column_stack([right,z])
        if step%2:
            right,left=left,right
            g=g.T
    print("transposed query memory identity passed")

if __name__=='__main__':
    chain(4,5)
    chain(9,4)
    gradient()
    response()

def copies():
    """Check weighted Hermite averaging by exact Gauss-Hermite quadrature."""
    u, w = np.polynomial.hermite_e.hermegauss(12)
    w /= np.sum(w)
    t, v = np.meshgrid(u,u,indexing='ij')
    prob = np.outer(w,w)
    # Weight-one noise x, independent weight-two noise y.
    # Orthogonal components have total weights 0, 1, 2, 2, 3 and 4.
    def q(x,y,r):
        return (3 + 2*r*x - r**2*(x*x-1)
                + 7*r**2*y - 2*r**3*x*y + r**4*(x*x-1)*y)
    for x,y,r in product([-.9,.3,1.2],[-.75,.1,.85],[0.,.12,.5,.8]):
        xp=r*x+np.sqrt(1-r*r)*t
        yp=r*r*y+np.sqrt(1-r**4)*v
        assert abs(np.sum(prob*q(xp,yp,1.))-q(x,y,r)) < 2e-13
    print("36 weighted Hermite copy identities passed")

def moving():
    # Moving-noise tanh ridges for 6 patterns sharing the same noise.
    nodes, weights=np.polynomial.hermite_e.hermegauss(160)
    weights/=np.sum(weights)
    x=np.array([[1.,a,b] for a,b in product([-1,1],[-1,0,1])])
    rng=np.random.default_rng(4)
    coef=rng.normal(size=(36,3))
    shift=(.21+coef@np.array([.35,-.12,.17]))[:,None,None]*nodes
    h=np.tanh((coef@x.T)[:,:,None]+shift) @ weights
    assert np.linalg.svd(h,compute_uv=False)[-1]>.01
    print("moving-noise ridges span all six test patterns")

if __name__=='__main__':
    copies()
    moving()
