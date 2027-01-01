"""Spot checks of the population, projection and independent-row equations."""
from itertools import product
import numpy as np
from scipy.integrate import quad, solve_ivp

rng = np.random.default_rng(196304)


def close(x, y, tol=2e-9):
    np.testing.assert_allclose(x, y, rtol=tol, atol=tol)


d, m = 7, 18
X = np.array(list(product((-1., 1.), repeat=d)))
n = X.shape[0]
Y = -np.prod(X[:, :3], axis=1)
W = rng.normal(size=(m, d))/np.sqrt(d)
a = rng.normal(size=m)/np.sqrt(m)
A = np.tanh(X@W.T)
D = 1-A**2
B = A.T@X/n
Z = A-X@B.T
R = Z.T@Z/n
t = Z.T@Y/n
U = B.T@a
F = A@a
close((F-Y)@(F-Y)/n, 1-2*a@t+U@U+a@R@a)
close((Y-F)@A/n, t-B@U-R@a)
grad = np.einsum("bi,bj,b,i->ij", D, X, Y-F, a)/n
dt = np.einsum("bi,bj,b->ij", D, X, Y)/n
dbu = np.einsum("bi,bj,b->ij", D, X, X@U)/n
K = np.einsum("bi,bj,bk->ikj", D, X, Z)/n
close(grad, a[:, None]*(dt-dbu-np.einsum("ikj,k->ij", K, a)))
astar = np.linalg.solve(R+B@B.T, t)
ustar = np.linalg.solve(np.eye(d)+B.T@np.linalg.solve(R, B),
                        B.T@np.linalg.solve(R, t))
close(B.T@astar, ustar)
close(astar, np.linalg.solve(R, t-B@ustar))
h = B[1:]@np.linalg.solve(B[1:].T@B[1:], B[0]*a[0])
close(B[1:].T@(a[1:]+h), U)
print("Full-cube loss, both gradients, stationary readout and linear correction passed.")


def normal_mean(f):
    return quad(lambda z: f(z)*np.exp(-z*z/2)/np.sqrt(2*np.pi),
                -10., 10., epsabs=1.e-13, epsrel=1.e-13)[0]


c = normal_mean(lambda z: 1-np.tanh(z)**2)
rho = normal_mean(lambda z: np.tanh(z)**2)-c**2
nu = normal_mean(lambda z: 2*z*np.tanh(z)*(1-np.tanh(z)**2))
kappa = nu**2/rho
close(nu, normal_mean(lambda z: (3*z-z**3)*np.tanh(z)))
print(f"c={c:.8f}, rho={rho:.8f}, nu={nu:.8f}, kappa={kappa:.8f}")
print(f"Predicted coefficient of d^2/log(m)^2 = {9/(16*kappa):.8f}")


def time_left(z):
    return quad(lambda x: 1/(2*kappa*np.prod(x+z*z)),
                0., np.inf, epsabs=1.e-13)[0]


def rhs(t, z):
    return kappa*np.prod(z*z)/z


for g in np.array([[1., 1., 1.], [1., 3., -2.], [.4, -.8, .75]]):
    T = time_left(g)
    lower = 9/(4*kappa*(g@g)**2)
    assert T >= lower-1.e-12
    if np.all(g == 1.):
        close(T, lower)
    times = T*np.array([.1, .3, .7, .9])
    path = solve_ivp(rhs, (0., times[-1]), g, t_eval=times,
                     atol=1.e-13, rtol=1.e-12)
    for s, z in zip(path.t, path.y.T):
        close(s+time_left(z), T)
        close(z*z-g*g, (z*z-g*g)[0])
print("Independent-row ODE, common square increment and sharp radial bound passed.")
