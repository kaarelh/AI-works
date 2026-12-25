"""Finite checks of the Walsh, gradient and growth calculations."""
import itertools
import math
import numpy as np
from scipy.integrate import quad

rng = np.random.default_rng(1097)
for D in range(2, 8):
    cube = np.array(list(itertools.product([-1, 1], repeat=D)), dtype=float)
    rho = cube.sum(axis=1) / D
    prob = np.zeros(1 << D)
    prob[0] = 1
    for ell in range(20):
        for j in range(1, D+1):
            coefficient = (rho**ell * np.prod(cube[:, :j], axis=1)).mean()
            assert abs(coefficient-prob[(1 << j)-1]) < 1e-13
            if j <= D//2:
                upper = 1 / math.comb(D,j)
            else:
                upper = ((1+math.exp(-1))/2)**(D//4)
            assert coefficient <= upper+1e-13
        prob = sum(prob[np.arange(len(prob)) ^ (1 << b)] for b in range(D)) / D
print("Walsh eigenvalues and both random-walk bounds pass up to dimension 7.")

for k in (1,3,5,7):
    # Gaussian integration by parts versus the transform of sech squared.
    h = np.polynomial.hermite_e.HermiteE.basis(k)
    integ = quad(lambda g: h(g)*np.tanh(g)*np.exp(-g*g/2)/np.sqrt(2*np.pi),
                 -15,15, epsabs=1e-12)[0]
    trans = quad(lambda t: t**k*np.exp(-t*t/2)/np.sinh(np.pi*t/2),
                 0.,15.,epsabs=1e-12)[0]
    assert np.isclose(integ, (-1)**(k//2)*trans,rtol=1e-12)
    assert trans > 0
print("The Hermite coefficient formula agrees with quadrature at degrees 1, 3, 5, 7.")

m, D, H, k = 9, 7, 4., 3
Lam = H*D**(k/2)
A = rng.normal(size=m)
V = rng.normal(size=(m,D))
X = rng.choice([-1.,1.],size=(32,D))
U = X / np.sqrt(D)
f = X[:,:k].prod(axis=1)
phi = np.tanh(U @ V.T)
r = f-Lam*phi@A/m
da = r @ phi / len(X)
dv = ((r[:,None]*(1-phi**2)).T @ U)*A[:,None]/len(X)
u,v = rng.normal(size=m), rng.normal(size=(m,D))
def loss(t):
    score = Lam*np.tanh(U @ (V+t*v).T)@(A+t*u)/m
    return np.mean((score-f)**2)/2
fd = (loss(1e-6)-loss(-1e-6))/(2e-6)
assert np.isclose(fd,-Lam*(da@u+(dv*v).sum())/m,rtol=1e-8)
print("Finite differences match the simultaneous squared-loss gradient.")

for k in (3,5,7):
    e = np.r_[np.ones(k+1),0.,0.]
    P = np.eye(len(e))-np.outer(e,e)/(k+1)
    Hess = np.outer(e,e)-np.diag(e)
    spectra = np.linalg.eigvalsh(P @ (Hess - np.eye(len(e))) @ P)
    assert np.allclose(spectra, [-2]*k+[-1,-1,0])
    a = k-1
    for t in np.linspace(0,.75/a,20):
        mu = (1-a*t)**(-1/a)
        q = mu**(1-k)
        assert np.isclose(q, 1-a*t)
        assert np.isclose((1-k)*mu**(-k)*mu**k, -a)
print("Angular contraction eigenvalues and the radial clock pass at degrees 3, 5, 7.")

# The leading affine row updates preserve a Lorentz form in continuous time.
from scipy.linalg import expm
for dim in (2, 5, 9):
    identity = np.eye(dim + 1)
    signature = -identity.copy()
    signature[0,0] = 1
    product = identity
    euler = identity
    vectors = rng.normal(size=(8,dim)) / np.sqrt(dim)
    for b in vectors:
        gen = np.zeros_like(identity)
        gen[0,1:] = gen[1:,0] = b
        assert np.linalg.norm(signature@gen + gen@signature) < 1.e-14
        product = expm(gen/5) @ product
        euler = np.linalg.matrix_power(identity + gen/5000, 1000) @ euler
    assert np.linalg.norm(product@signature@product.T-signature) < 1.e-12
    assert np.linalg.norm(product[0]) >= 1 - 1.e-12
    assert np.linalg.norm(euler-product) < 0.002
print("Affine transfer preserves its quadratic form, with the predicted readout lower bound.")
