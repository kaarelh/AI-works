"""Checks of the open-loop response, triangular transform and entropy dual."""
import itertools
import numpy as np

rng = np.random.default_rng(8782)
n, m, T, D = 4, 7, 3, 3
X = np.array([[1,1,1],[1,-1,1],[-1,1,1],[1,1,1]])/np.sqrt(D)
y = np.array([1,-1,1,1])
K = X@X.T
A, W = rng.normal(size=m), rng.normal(size=(m,D))
eta = [.25,.12,.21]
gamma = [.5,.3,.6]

def Q(r):
    """All single-particle responses computed on the Gram matrix."""
    responses = []
    a, g = A.copy(), W@X.T
    for t in range(T+1):
        p = np.tanh(g)
        responses.append(a[:,None]*p)
        if t<T:
            a, g = (a+eta[t]*p@r[t]/n,
                    g+gamma[t]*a[:,None]*((1-p*p)*r[t])@K/n)
    return np.stack(responses,axis=1)

def residual(r):
    return y-r-Q(r).mean(0)

# Literal gradient descent in the original ambient space on a singular design.
a, w = A.copy(), W.copy()
r = []
for t in range(T+1):
    p = np.tanh(w@X.T)
    r.append(y-a@p/m)
    if t<T:
        a, w = (a+eta[t]*p@r[-1]/n,
                w+gamma[t]*a[:,None]*((1-p*p)*r[-1])@X/n)
assert np.max(np.abs(residual(np.array(r))))<1e-12
print("Reused-batch gradient descent and the Gram response identity agree.")
r = rng.normal(size=(T+1,n))
def difference(d):
    return ((residual(r+1.e-6*d)-residual(r-1.e-6*d))/2.e-6).ravel()
jac = np.column_stack([difference(x.reshape(r.shape)) for x in np.eye(r.size)])
assert np.max(np.abs(np.triu(jac)+np.eye(r.size)))<1e-8
assert abs(abs(np.linalg.det(jac))-1)<1e-8
print("The absolute Jacobian is one on an arbitrary trial table.")
# A discrete substitute for the Gaussian law allows exact enumeration of all triples.
scores = Q(r)[:3].reshape(3,-1) @ rng.normal(size=r.size)
base = np.array([.22,.30,.48])
for t in [-.3,.01,.37,1.1]:
    Z = base @ np.exp(t*scores)
    tilt = base*np.exp(t*scores)/Z
    kl = tilt@np.log(tilt/base)
    assert np.isclose(kl, t*(tilt@scores)-np.log(Z))
    char = base @ np.exp(1j*t*scores/3)
    direct = sum(np.prod(base[list(ix)])*np.exp(1j*t*scores[list(ix)].mean())
                 for ix in itertools.product(range(3),repeat=3))
    assert abs(direct-char**3)<1.e-12
print("The entropy dual and characteristic-function power pass on a three-atom law.")
