"""Finite checks of the cubic criterion, field correction, and radial clock."""
from itertools import combinations, product
import numpy as np
from scipy.integrate import quad, solve_ivp
from scipy.special import roots_hermitenorm


def close(x, y, tol=2e-10):
    np.testing.assert_allclose(x, y, atol=tol, rtol=tol)


def cube(d):
    return np.array(list(product((-1., 1.), repeat=d)))


def cubic(X, Y):
    close(Y@X/len(X), 0)
    return {J: -(Y@X[:, J].prod(axis=1))/len(X)
            for J in combinations(range(X.shape[1]), 3)}


def poly(C, z):
    return sum(a*z[..., J].prod(axis=-1) for J, a in C.items() if a)


def gradient(C, z):
    out = np.zeros_like(z)
    for J, a in C.items():
        if a:
            for i in J:
                out[..., i] += a*z[..., tuple(j for j in J if j != i)].prod(axis=-1)
    return out


X = cube(9)
Z = X.reshape(-1, 3, 3)
f = np.sign(Z.sum(axis=2)).prod(axis=1)
g = np.sign(Z.prod(axis=2).sum(axis=1))
Cf = cubic(X, f)
Cg = cubic(X, g)
u = -np.ones(9)/3
v = -np.r_[np.ones(3)/np.sqrt(3), np.zeros(6)]
p3 = np.mean(abs(X[:, :3].sum(axis=1)))/np.sqrt(3)
for C, Y, theta, expected in ((Cf, f, u, p3**3/(3*np.sqrt(3))),
                             (Cg, g, v, p3/9)):
    close(poly(C, theta), expected)
    close(gradient(C, theta), 3*expected*theta)
    close(-(X@theta)**3@Y/(6*len(X)), expected)
    print(f"Cubic maximum at the predicted direction = {expected:.8f}")
assert sum(bool(a) for a in Cf.values()) == 27
assert sum(bool(a) for a in Cg.values()) == 3
print("Both compositions have the predicted Walsh coefficients and stationary directions.")


# A selector on two extra bits mixes three overlapping parities.
# At time zero the uncut field has a nonzero derivative of the common correction.
X = cube(7)
Y = -np.where(X[:, 5] > 0, X[:, 0]*X[:, 1]*X[:, 2],
              np.where(X[:, 6] > 0, X[:, 0]*X[:, 1]*X[:, 3],
                       X[:, 2]*X[:, 3]*X[:, 4]))
C = cubic(X, Y)
assert sum(bool(a) for a in C.values()) == 3
nodes, weights = roots_hermitenorm(6)
weights /= np.sqrt(2*np.pi)
g = np.array(list(product(nodes, repeat=5)))
weights = np.prod(np.array(list(product(weights, repeat=5))), axis=1)
P = poly(C, g)
DP = gradient(C, g)
velocity = P[:, None]*DP  # Time units absorb kappa.
close((weights*P)@g, 0.)
expected = (weights*P)@velocity+(weights*(DP*velocity).sum(axis=1))@g
assert expected[4] > .01
close(expected[:4], 0.)


def ell(z):
    corr = (weights*poly(C, z))@z
    return np.linalg.solve((z.T*weights)@z, corr)


h = 1e-6
close((ell(g+h*velocity)-ell(g-h*velocity))/(2*h), expected, tol=1e-7)
print(f"Projected field correction derivative for selector example, ell'_5/kappa = {expected[4]:.8f}")


def gaussian(fun):
    return quad(lambda t: fun(t)*np.exp(-t*t/2)/np.sqrt(2*np.pi), -10., 10.)[0]


c = gaussian(lambda t: 1-np.tanh(t)**2)
rho = gaussian(lambda t: np.tanh(t)**2)-c*c
nu = -gaussian(lambda t: (t**3-3*t)*np.tanh(t))
kappa = nu**2/rho
lamb = poly(Cf, u)
logm = 24.
r0 = np.sqrt(2*logm)
t_star = 1/(48*kappa*lamb**2*logm**2)
t = t_star*np.array([0., .2, .5, .9, .99])
path = solve_ivp(lambda t, z: kappa*poly(Cf, z)*gradient(Cf, z),
                 (0., t[-1]), r0*u, t_eval=t, atol=1e-13, rtol=1e-13)
r = r0/(1-t/t_star)**.25
close(path.y, np.outer(u, r))
close(1/(48*kappa*(1/(3*np.sqrt(3)))**2), 9/(16*kappa))
print("Maximizing-ray ODE and the constant in the parity specialization passed.")
