"""Finite tests of tensor examples, clocks, and shifted prediction equations."""
from itertools import combinations
import math

import numpy as np
from scipy.integrate import quad, solve_ivp


def close(x, y, tol=1e-9):
    np.testing.assert_allclose(x, y, rtol=tol, atol=tol)


def cube(d):
    masks = np.arange(1 << d)[:, None]
    return 1.-2.*((masks >> np.arange(d)) & 1)


def walsh(y):
    h = y.copy()
    l = 1
    while l < y.size:
        z = h.reshape(-1, 2*l)
        a, b = z[:, :l].copy(), z[:, l:].copy()
        z[:, :l], z[:, l:] = a+b, a-b
        l *= 2
    return h/len(y)


def tensor(x, y, k):
    h = walsh(y)
    close(h@h, 1.)
    out = {}
    for mask, v in enumerate(h):
        if v == 0.:
            continue
        size = int(mask).bit_count()
        assert size >= k or size % 2 == 0
        if size == k:
            J = tuple(i for i in range(x.shape[1]) if mask & (1 << i))
            out[J] = (-1)**((k-1)//2)*v
    return out


def valgrad(C, z):
    f = 0.
    g = np.zeros_like(z)
    for J, c in C.items():
        zz = z[list(J)]
        f += c*np.prod(zz)
        g[list(J)] += c*np.cumprod(np.r_[1., zz[:-1]])*np.cumprod(np.r_[1., zz[:0:-1]])[::-1]
    return f, g


d, k = 15, 5
X = cube(d)
prod_maj = np.prod(np.sign(X.reshape(-1, k, 3).sum(axis=-1)), axis=-1)
maj_prod = np.sign(np.prod(X.reshape(-1, 3, k), axis=-1).sum(axis=-1))
p3 = np.sqrt(3)/2
for Y, u, maximum, count in [
        (prod_maj, np.ones(d)/np.sqrt(d), p3**k*k**(-k/2), 3**k),
        (maj_prod, np.r_[np.ones(k)/np.sqrt(k), np.zeros(d-k)], .5*k**(-k/2), 3)]:
    C = tensor(X, Y, k)
    assert len(C) == count
    q, g = valgrad(C, u)
    close(q, maximum)
    close(g, k*maximum*u)
    close(Y@(X@u)**k/(len(Y)*math.factorial(k)), maximum)
    print(f"k=5, {count:3d} nonzero coefficients, predicted maximum = {q:.10f}")


def normal_mean(fun):
    return quad(lambda z: fun(z)*np.exp(-z*z/2)/np.sqrt(2*np.pi),
                -12., 12., epsabs=1e-13)[0]


c1 = normal_mean(lambda z: np.tanh(z)*z)
c3 = normal_mean(lambda z: np.tanh(z)*(z**3-3*z))
nu = normal_mean(lambda z: np.tanh(z)*(z**5-10*z**3+15*z))
sigma2 = normal_mean(lambda z: np.tanh(z)**2)-c1*c1-c3*c3/6.
kappa = nu*nu/sigma2
assert min(nu, sigma2) > 0.
R = 4.
t_star = R**(-2*k+2)/(2*k*(k-1)*kappa*q*q)
times = t_star*np.array([0., .5, .9, .99])


def velocity(t, z):
    scalar, grad = valgrad(C, z)
    return kappa*scalar*grad


path = solve_ivp(velocity, (0., times[-1]), R*u, t_eval=times, rtol=1e-13, atol=1e-14)
close(path.y, np.outer(u, R*(1-times/t_star)**(-1/(2*k-2))))
print("Maximizing-ray ODE and sharp radial clock passed.")


rng = np.random.default_rng(9173)
d, m = 8, 45
X = cube(d)
Y = np.prod(X[:, :k], axis=1)
low = np.array([np.prod(X[:, J], axis=1)
                for j in range(1, k, 2) for J in combinations(range(d), j)])
Z = rng.normal(size=(m, d))
features = np.tanh(Z@X.T/np.sqrt(d))
BL = features@low.T/len(X)
H = features-BL@low
close(H@low.T/len(X), np.zeros_like(BL))
B = 1.+rng.random(low.shape[0])  # Test any positive diagonal scaling.
L = BL/B
R = features@Y/len(X)*d**(k/2)
HH = H@H.T/len(X)
U = np.linalg.solve(features@features.T/len(X), R)
p = B**2*(L.T@U)
p_ref = rng.normal(size=len(B))
close(HH@U+L@(p-p_ref), R-L@p_ref)
close(L.T@U-(p-p_ref)/(B**2), p_ref/(B**2))
print("Both low-level correction identities on the full Boolean cube passed.")


# Compare physical velocity with the displacement-clock identity.
w0 = Z[0]/np.sqrt(d)
x = .4
theta = rng.normal(size=d)
theta /= np.linalg.norm(theta)
w = w0+x*theta
h = np.tanh(X@w)
xi = h-low.T@(low@h)/len(X)
T, D = Y@h/len(X), xi@xi/len(X)
gradT = X.T@(Y*(1.-h*h))/len(X)
gradD = 2*X.T@(xi*(1.-h*h))/len(X)
a = .2*x**k
u = a/x**k
da, dw = T-D*a, a*(gradT-.5*a*gradD)
dx = theta@dw
Fx = gradT/x**(k-1)-.5*u*x*gradD
d_x = theta@Fx
Gx = Fx/d_x
Jx = (T/x**k-D*u)/(u*d_x)
close(dx, u*x**(2*k-1)*d_x)
close(dw/dx-theta, Gx-theta)
close(da*x**(1-k)/dx-k*u, x**(-2*k+2)*Jx-k*u)
print("Displacement-clock equations passed on an exact projected neuron.")
