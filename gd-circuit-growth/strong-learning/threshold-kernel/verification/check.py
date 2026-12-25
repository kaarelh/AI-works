"""First gradient, threshold transitions and permutation averaging."""
import numpy as np
from itertools import product, combinations
from math import comb

rng = np.random.default_rng(921)
d=7
X=np.array(list(product((-1.,1.),repeat=d)))
U=np.column_stack((X/np.sqrt(d),np.ones(len(X))))
W=rng.standard_normal((30,d+1))
a=rng.standard_normal(len(W))
labels=X[:,0]*(1-2*((X[:,1:4].prod(1)<0)&(X[:,4:].prod(1)<0)))
grad=lambda f: ((1-np.tanh(W@U.T)**2)*f)@U/len(X)
G=grad(labels)
delta=rng.standard_normal(W.shape)
J=lambda v: (np.tanh(v@U.T)*labels).mean(1)
eps=1e-5
assert np.max(abs(((J(W+eps*delta)-J(W-eps*delta))/(2*eps)-
                   (G*delta).sum(1))))<1e-8
A=(a[:,None]*G)@U.T
margin=np.min(abs(A))
rate=(np.max(abs(W@U.T))+24)/margin
assert np.max(abs(np.tanh((W+rate*a[:,None]*G)@U.T)-np.sign(A)))<1e-13
print('all projected gradients and saturated signs checked on the 7-cube')
p=grad(X[:,0]/2)
S=np.linalg.norm(p,axis=1)[:,None]*np.sign(p@U.T)
terms=[]
for block in combinations(range(1,d),3):
    z=X[:,0]*X[:,block].prod(1)
    terms.append(np.mean((S@z/len(z))**2))
assert sum(terms) <= 2
assert np.mean(terms) <= 2/comb(d-1,3)
print('Parseval bound after averaging over',len(terms),'equal-size blocks')
