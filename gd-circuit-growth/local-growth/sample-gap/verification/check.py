"""Post-fit sign error predicted by the theorem, evaluated on four targets."""
from itertools import product, combinations
import numpy as np
from scipy.special import ndtr, roots_hermitenorm

x, w = roots_hermitenorm(400)
w /= w.sum()
t = np.tanh(x)
v = w @ t**2 - ((w*t)@x)**2 - ((w*t)@(x**3-3*x))**2/6
X = np.array(list(product((-1, 1), repeat=5)))
D = np.array([X[:, a].prod(axis=1) for k in (1, 3)
              for a in combinations(range(5), k)])
assert np.allclose(D @ D.T, len(X)*np.eye(len(D)))
for name, y in [("dictator", X[:, 0]), ("parity 3", X[:, :3].prod(axis=1)),
                ("parity 5", X.prod(axis=1)), ("majority", np.sign(X.sum(axis=1)))]:
    p = D.T @ (D @ y)/len(y)
    mse = np.mean((y-p)**2)+v
    err = np.mean(ndtr(-y*p/np.sqrt(v)))
    assert err > 0 and (err == 0.5) == (name == "parity 5")
    print(f"{name:<10} mse={mse:.8f} sign error={err:.6e}")
