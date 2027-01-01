"""Finite check of the degree-three statistic and its restriction to the sphere."""
from itertools import product, combinations
import numpy as np

x=np.array(list(product((-1.,1.),repeat=6)))
y=-x[:,0]*x[:,1]*np.sign(x[:,2:5].sum(axis=1))
triples=list(combinations(range(6),3))
cs=-np.array([y@x[:,I].prod(axis=1)/len(y) for I in triples])
assert np.count_nonzero(cs)==3
T=np.zeros((6,6,6))
from itertools import permutations
for a,I in zip(cs,triples):
    for ids in permutations(I):
        T[ids]=a/6

def Q(z):
    return np.einsum('ijk,i,j,k',T,z,z,z)

v=x[:,2:].T@(-y*x[:,0]*x[:,1])/len(y)
e=np.r_[1,1,v/np.linalg.norm(v)]/np.sqrt(3)
lam=Q(e)
assert abs(lam-np.linalg.norm(v)/np.sqrt(27))<1e-14
H=6*np.einsum('ijk,k->ij',T,e)
np.testing.assert_allclose(H@e,6*lam*e,atol=1e-14)
sphere=np.eye(6)-np.outer(e,e)
eig=np.linalg.eigvalsh(sphere@H@sphere-3*lam*np.eye(6))
assert max(eig)<-0.4
print("Nonzero signed coefficients",cs[cs!=0])
print(f"Maximum {lam:.9f}, squared value {lam**2:.9f}")
print(f"Largest spherical Hessian eigenvalue {eig[-1]:.9f}")
