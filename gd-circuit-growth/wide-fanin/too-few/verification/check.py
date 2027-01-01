"""Finite checks for the exact nonlinear expansion and the readout fourth moment."""
from itertools import product
import numpy as np
from numpy.linalg import norm
from scipy.special import roots_hermitenorm

rng = np.random.default_rng(280514)
d,m,H = 5,11,3
X = np.array(list(product([-1.,1.],repeat=d)))
n = len(X)

def gauss(*shape):
    return rng.standard_normal(shape)/np.sqrt(shape[-1])
W = [gauss(m,d), gauss(m,m), gauss(m,m)]
M = [gauss(*w.shape)*.15 for w in W]
a = gauss(m)
da = gauss(m)*.13

def forward(matrices):
    z,hidden = [], [X]
    for L in matrices:
        z.append(hidden[-1]@L.T)
        hidden.append(np.tanh(z[-1]))
    return z,hidden
z,h = forward(W)
zi,hi = forward([w+p for w,p in zip(W,M)])
s = [None]*(H+1)
t = [None]*(H+1)
s[H] = np.broadcast_to(a,(n,m))
linear = h[-1]@da
rem = (hi[-1]-h[-1])@da
for j in range(H,0,-1):
    deriv = 1-h[j]**2
    t[j] = s[j]*deriv
    dz = zi[j-1]-z[j-1]
    nonlinear = hi[j]-h[j]-deriv*dz
    injected = (hi[j-1]-h[j-1])@M[j-1].T
    rem += (s[j]*nonlinear+t[j]*injected).sum(1)
    linear += (t[j]*(h[j-1]@M[j-1].T)).sum(1)
    s[j-1] = t[j]@W[j-1]
change = hi[-1]@(a+da)-h[-1]@a
assert norm(change-linear-rem)<1.e-10
print("Exact remainder identity agrees at all 32 inputs.")

# Orthogonal polynomial subtraction through degree two (odd tanh).
q = np.mean(h[-2]**2,axis=1)
nodes,weights = roots_hermitenorm(128)
weights /= weights.sum()
f = np.tanh(np.sqrt(q[:,None])*nodes)
slope = (1-f*f)@weights
xi = h[-1] - slope[:,None]*z[-1]
assert np.max(abs((f-slope[:,None]*np.sqrt(q[:,None])*nodes)@(weights*nodes)))<1.e-9
print("Gaussian regression coefficient agrees with integration by parts.")

# Wick expansion for a matrix-valued quadratic form in a.
project = np.einsum('si,sj,sk->ijk',xi,1-h[-1]**2,h[-2])/n
T = np.zeros((m,m,m,m))
for i in range(m):
    T[:,i,i,:] = project[:,i,:]
trace = np.trace(T,axis1=0,axis2=1)
exact = (norm(trace)**2+norm(T)**2+np.sum(T*T.swapaxes(0,1)))/m**2
bound = (norm(trace)**2+2*norm(T)**2)/m**2
# Independently evaluate the symmetric part as a sum of scalar eigenvalue formulas.
eigs = np.linalg.eigvalsh(((T+T.swapaxes(0,1))/2).transpose(2,3,0,1))
check = np.sum(eigs.sum(-1)**2+2*(eigs**2).sum(-1))/m**2
assert abs(check-exact)<1.e-12 and exact<=bound+1.e-12
print(f"Readout fourth moment {exact:.9f} agrees with the eigenvalue formula.")
print(f"Upper bound from the proof {bound:.9f}.")
