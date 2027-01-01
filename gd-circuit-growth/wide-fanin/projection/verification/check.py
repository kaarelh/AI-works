"""Finite checks on the cube for the shared derivative and frozen residuals."""
from itertools import product, combinations
import numpy as np
from numpy.linalg import norm
from scipy.special import roots_hermitenorm

def check(actual,expected):
    assert np.allclose(actual,expected,atol=2e-10,rtol=2e-10)
def gram_norm(X):
    return norm(X,2)/np.sqrt(X.shape[1])

d,m,H = 6,9,3
rng = np.random.default_rng(49139)
x = np.array(list(product([-1.,1.],repeat=d))).T
n = x.shape[1]
nodes,weights = roots_hermitenorm(150)
weights /= weights.sum()
q = 1.
W,mask,c,features,residuals = [],[],[],[x],[x]
for j in range(H):
    p = d if j == 0 else m
    W.append(rng.normal(size=(m,p))/np.sqrt(p))
    z = W[j]@features[j]
    features.append(np.tanh(z))
    q = weights @ (np.tanh(nodes*np.sqrt(q))**2)
    c.append(1-q)
    mask.append(1-features[-1]**2-c[j])
    residuals.append(features[-1]-c[j]*z)
a = rng.normal(size=m)/np.sqrt(m)
b = [None]*H+[a]
for j in reversed(range(H)):
    b[j] = c[j]*W[j].T@b[j+1]
check(a@features[-1], sum(v@f for v,f in zip(b,residuals)))
print("Frozen decomposition agrees on all 64 inputs.")

def tensor(Z):
    r = np.ones((1,n))
    for M in Z:
        r = (r[:,None,:]*M[None,:,:]).reshape(-1,n)
    return r

# One shared matrix is propagated to all top neurons.
for i in range(H):
    B = np.vstack([np.ones(n),*residuals[:i+1]])
    A = rng.normal(size=(m,B.shape[0]))
    A /= norm(A)
    J = A@B
    for j in range(i+1,H):
        J = W[j]@((c[j-1]+mask[j-1])*J)
    lhs = a@(mask[-1]*J)
    total = np.zeros(n)
    bound = 0.
    for size in range(H-i):
        for selected in combinations(range(i,H-1),size):
            rows = [A]
            T = [B]
            for j in range(i,H):
                if j in selected or j==H-1:
                    T.insert(0,mask[j])
                    if j<H-1:
                        rows.insert(0,W[j+1])
                else:
                    rows[0] = c[j]*W[j+1]@rows[0]
            coeff = rows[-1]
            for matrix in reversed(rows[:-1]):
                coeff = matrix.reshape(m,m,*([1]*(coeff.ndim-1)))*coeff[None,...]
            coeff = (coeff*a.reshape(m,*([1]*(coeff.ndim-1)))).ravel()
            col_bound = max(abs(a))*norm(rows[-1])
            for M in rows[:-1]:
                col_bound *= norm(M,axis=0).max()
            assert norm(coeff)<=col_bound+1e-10
            G = tensor(T)
            total += coeff@G
            bound += col_bound*gram_norm(G)
    check(lhs,total)
    assert norm(lhs)/np.sqrt(n)<=bound+1e-10
    print("Derivative expansion and column norm bounds agree from layer",i+1)

# Check the conditional pair covariance cancellations at independence.
q = 1.
for j in range(H):
    f = np.tanh(np.sqrt(q)*nodes)
    q = weights@(f*f)
    D = 1-f*f-c[j]
    check(weights@D,0.)
    check(weights@(D*f),0.)
    DD = np.outer(weights*D,weights*D)
    for block in [1.,f[:,None]**2,f[None,:]**2,np.outer(f,f)]:
        check((DD*block).sum(),0.)
print("First-row cancellations agree at independent Gaussian pairs.")
