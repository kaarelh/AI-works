"""Walsh--Hermite power of a five-bit core with a Gaussian weak part."""
from itertools import product, combinations
from math import sqrt, pi, factorial, acos, log
import numpy as np
from scipy.special import roots_hermitenorm, eval_hermitenorm

X = np.array(list(product((-1., 1.), repeat=5)))
z, w = roots_hermitenorm(300)
w /= sqrt(2*pi)
y = np.tanh(log(2)*X.sum(axis=1)[:, None] + 0.25*z[None, :])
mass = np.zeros(13)
for r in range(13):
    g = y @ (w*eval_hermitenorm(r, z)) / sqrt(factorial(r))
    for j in range(min(5, 12-r)+1):
        for J in combinations(range(5), j):
            mass[j+r] += np.mean(g*X[:, J].prod(axis=1))**2
total = np.mean((y*y) @ w) - mass[1]
assert mass[::2].sum() < 1e-20
assert 0.99*total < mass[3:].sum() < total
for r in range(3, 12, 2):
    frac = mass[3:r+1].sum()/total
    print(f"degree {r:2} captured mass {frac:.9f} limiting error {acos(sqrt(frac))/pi:.7f}")
