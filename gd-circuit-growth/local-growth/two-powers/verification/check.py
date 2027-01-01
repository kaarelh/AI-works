"""Hermite kernel composition for the two residual frame variances."""
from math import factorial, sqrt, pi
import numpy as np
from scipy.special import roots_hermitenorm, eval_hermitenorm
from numpy.polynomial import Polynomial as Poly

x, v = roots_hermitenorm(360)
v /= sqrt(2*pi)
def coeff(y, i):
    return (v*y) @ eval_hermitenorm(i, x) / sqrt(factorial(i))
def kernel(y):
    return Poly([coeff(y, i)**2 if i%2 else 0. for i in range(10)])
y = np.tanh(x)
q = v @ y**2
z = np.tanh(sqrt(q)*x)
kappa = v @ (1-z**2)
p = z - kappa*sqrt(q)*x
assert abs(coeff(p, 1)) < 1e-10
K = kernel(y)
G = kernel(p)(K/q)
H = kernel(z)(K/q)
for k in [1, 3, 5, 7, 9]:
    s = q - sum(K.coef[:k+1])
    t = v @ p**2 - sum(G.coef[:k+1])
    u = v @ z**2 - sum(H.coef[:k+1])
    assert min(s, t)>0 and abs(u - t - kappa**2*s)<1e-10
    print(f"k={k} sigma1^2={s:.9f} sigma2^2={t:.9f} total={u:.9f}")
