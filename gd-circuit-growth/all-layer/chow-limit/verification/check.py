"""Finite checks of Chow correlations, readout growth and the excess loss."""
from itertools import product
from math import comb
import numpy as np

rng = np.random.default_rng(713)
for k in range(1, 16, 2):
    X = np.array(list(product([-1,1],repeat=k)),dtype=float)
    f = np.sign(X.sum(1))
    c = X.T@f/len(f)
    assert np.all(c==comb(k-1,k//2)/2**(k-1))
    assert np.isclose(c@c,np.mean(np.abs(X.sum(1)))**2/k)
print("Exact majority correlations agree on all odd cubes through dimension 15.")

X = np.column_stack([X[:1000],np.ones(1000)])
f = f[:len(X)]
m, R, beta = 11, 3., .03
step = beta/R**2
for j in range(80):
    b = rng.normal(size=m)
    b *= rng.uniform(.02,.98)/np.sqrt(np.mean(b*b))
    p = np.sqrt(np.mean(b*b))
    w = rng.normal(size=(X.shape[1],m))
    phi = np.tanh(X@w)
    F = phi@b/m
    u = f*F/p
    r = f-F
    A = np.mean(1-u)
    Q = np.mean((1-u)**2)
    V = np.mean(r*r)/2-(1-p)**2/2
    assert np.isclose(V,p*(1-p)*A+p*p*Q/2)
    assert (1-p)**2*A-1e-12 <= V*(1-p)/p <= A+1e-12
    H = r@phi/len(X)
    P = np.mean(b*H)/p
    assert np.isclose(P,1-p-(1-2*p)*A-p*Q)
    assert P>=1-p-A-1e-12
    dp = np.sqrt(np.mean((b+step*H)**2))-p
    assert step*P-1e-12<=dp<=step*P+2*step**2/p+1e-12
    # A central directional difference in the actual optimized coordinates (a,w).
    a = b*R
    da, dw = rng.normal(size=a.shape), rng.normal(size=w.shape)
    def loss(t):
        predicted = np.tanh(X@(w+t*dw))@(a+t*da)/(R*m)
        return .5*np.mean((predicted-f)**2)
    J = X.T@((1-phi**2)*r[:,None])/len(X)
    derivative = -(H@da/R+np.sum(J*b*dw))/m
    assert abs((loss(1.e-6)-loss(-1.e-6))/2.e-6-derivative)<2e-8
print("80 checks of the loss identities, readout growth inequalities and joint gradient pass.")
