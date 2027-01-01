"""Finite-cube projected Jacobian and relative discovery times."""
import itertools
import math
import numpy as np

for p in (3, 5):
    X = np.array(list(itertools.product([-1., 1.], repeat=p)))
    y = np.tanh(math.log(2) * X.sum(axis=1))
    yp = 1 - y*y
    J = np.column_stack((y, yp[:, None]*X))
    J -= X @ (X.T @ J) / len(X)
    # The independent nuisance Gaussian contributes one orthogonal column.
    gram = np.zeros((p+2, p+2))
    gram[:-1, :-1] = J.T @ J / len(X)
    gram[-1, -1] = yp.var()
    rank = np.linalg.matrix_rank(gram, tol=1e-9)
    print(f"{p} signs: rank {rank}/{p+2}, smallest eigenvalue {np.linalg.eigvalsh(gram)[0]:.6f}")
    assert rank == (2 if p == 3 else 7)
t3 = np.mean(y * X[:, :3].prod(axis=1))
lam = -math.comb(5, 3) * t3 / 5**1.5
times = [(c * lam)**-2 for c in [1, 0.5, 0.25]]
print("times in units of t0:", [round(float(t), 6) for t in times])
assert np.allclose(np.array(times)/times[0], [1, 4, 16])
