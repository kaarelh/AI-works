"""Finite checks of the sum rule, matrix observations and reference gradient."""
from math import comb, ceil, log2
import itertools
import numpy as np

for k in range(4,202,2):
    y=np.array([2*int(2*j-k>=-2)-1 for j in range(k+1)])
    mean=sum(int(y[j])*comb(k,j) for j in range(k+1))
    first=sum((2*j-k)*int(y[j])*comb(k,j) for j in range(k+1))//k
    assert mean*(k+2)==comb(k,k//2)*(3*k+2)
    assert first*(k+2)==comb(k,k//2)*(k-2)
    b=ceil(log2(k))
    if 16*b<k-2:
        scores={(k-2)*s+(3*k+2)*c for s in range(-k,k+1,2) for c in range(-b,b+1,2)}
        assert len(scores)==(k+1)*(b+1)
print('Shifted majority coefficients and indicated sum separation through k=200 OK')

k,b=4,2
x=np.array(list(itertools.product([-1,1],repeat=2*(k+b))))
blocks=x.reshape(-1,2,k+b)
stops=blocks[:,:,k:].sum(2)==b
majorities=2*(blocks[:,:,:k].sum(2)>=-2)-1
Q=(~stops)*blocks[:,:,:k].prod(2)
f=np.ones(len(x),dtype=int)
for i in (1,0):
    f=stops[:,i]*majorities[:,i]+Q[:,i]*f
g=stops[:,0]*majorities[:,0]
for i,partial in enumerate([g,g+Q[:,0]*stops[:,1]*majorities[:,1]]):
    # Fourier coefficients below degree k in the remaining variables vanish at each prefix.
    vals=(f-partial).reshape(2**((k+b)*i),-1)
    rem=2**((k+b)*(2-i))
    assert vals.shape[1]==rem
    for mask in range(rem):
        if mask.bit_count()<k:
            signs=np.array([(-1)**((j&mask).bit_count()) for j in range(rem)])
            assert np.all(vals@signs==0)
print('Fourier tail support at every prefix of the two-group, 4096-input example OK')

rng=np.random.default_rng(8281)
m=49
A=rng.normal(size=(m,m))
z=rng.normal(size=(m,6))
g=rng.normal(size=m)
prev=A.T@g/np.sqrt(m)
proj=np.outer(g,g)/(g@g)
assert np.allclose(A@z/np.sqrt(m),np.outer(g,prev@z/(g@g))+(np.eye(m)-proj)@A@z/np.sqrt(m))
# Simultaneous update at unequal gains, within one linear suffix.
d=7
X=rng.normal(size=(13,d))
W=rng.normal(size=(m,d))
b0=rng.normal(size=m)
a=rng.normal(size=m)/np.sqrt(m)
labels=rng.random(len(X))
s=.006
def phi(z): return np.maximum(z,z/2)
def values():
    u=1+b0+X@W.T/np.sqrt(d)
    v=1+phi(u)@A.T*s/np.sqrt(m)
    return u,v,labels-phi(v)@a/m
u,v,e=values()
assert np.min(v)>0
D=np.where(u<0,.5,1.)
g0=A.T@a
DU=(e[:,None]*D*g0)
ref=phi(s*u+(1+X@X.T/d)@DU/len(X))
B=W+(DU.T@X)/(len(X)*s*np.sqrt(d))
bv=b0+DU.mean(0)/s
assert np.allclose(ref,s*phi(1+bv+X@B.T/np.sqrt(d)))
direction=rng.normal(size=W.shape)
old=W.copy()
W[:]=old+1.e-6*direction
lp=np.mean(values()[2]**2)/2
W[:]=old-1.e-6*direction
lm=np.mean(values()[2]**2)/2
W[:]=old
assert np.isclose((lm-lp)*m**1.5/(s*s*2.e-6),np.sum((B-W)*direction),rtol=3e-6)
print('Conditional matrix identity, layer gain compensation and reference update OK')
