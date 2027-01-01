"""Test the algebra of the reference dynamics, with illustrative variances."""
import numpy as np
from scipy.integrate import solve_ivp

m = 7
rng = np.random.default_rng(504)
s, r = 0.018, 0.026
init = rng.normal(size=m+m*m)/np.sqrt(m)

def unpack(z):
    return z[:m], z[m:].reshape(m, m)

def energy(z):
    a, V = unpack(z)
    return (s*(a@a) + r*np.linalg.norm(V.T @ a)**2)/2

def rhs(t, z):
    a, V = unpack(z)
    u = V.T @ a
    return np.r_[-s*a-r*(V@u), (-r*np.outer(a, u)).ravel()]

ts = np.linspace(0, 50, 151)
path = solve_ivp(rhs, (0, 50), init, t_eval=ts, rtol=1e-10, atol=1e-12).y.T
for t, z in zip(ts, path):
    v = rhs(t, z)
    h = 1e-5
    assert abs((energy(z+h*v)-energy(z-h*v))/(2*h)+v@v)<1e-10
    assert np.linalg.norm(z[:m]) <= np.linalg.norm(init[:m])*np.exp(-s*t)+1e-10
assert (np.diff([energy(z) for z in path]) < 0).all()
print(f"energy {energy(init):.8f} -> {energy(path[-1]):.8f}")
print(f"matrix displacement {np.linalg.norm(path[-1,m:]-init[m:]):.8f}")
