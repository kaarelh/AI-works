"""Finite checks for the Gaussian network paper, not tests of asymptotic convergence."""
from itertools import combinations, product
import numpy as np

rng = np.random.default_rng(184334)


def close(a, b, tol=1e-10):
    np.testing.assert_allclose(a, b, atol=tol, rtol=tol)


# A simultaneous raw-coordinate step including all biases.
d, N, p, M = 6, 23, 8, 43
x = np.array(list(product((-1., 1.), repeat=d)))
n = len(x)
y = x[:, [0, 2, 4]].prod(axis=1)
sizes = (d, N, p, M, 1)
w = [rng.normal(size=(b, a))/np.sqrt(a) for a, b in zip(sizes, sizes[1:])]
bias = [rng.normal(size=k) for k in sizes[1:]]


def forward(weights, offsets):
    h = [x]
    for mat, b in zip(weights[:-1], offsets[:-1]):
        h.append(np.tanh(h[-1] @ mat.T + b))
    return h, (h[-1] @ weights[-1].T + offsets[-1]).ravel()


h, f = forward(w, bias)
r = y - f
dw, db = [], []
for l in reversed(range(4)):
    v = r[:, None] if l == 3 else (v @ w[l+1])*(1-h[l+1]**2)
    dw.insert(0, v.T @ h[l]/n)
    db.insert(0, v.mean(0))
direction = [rng.normal(size=z.shape) for z in w + bias]


def loss(t):
    h_, f_ = forward(*[[(a + t*b) for a, b in zip(par, dr)]
                       for par, dr in [(w, direction[:4]), (bias, direction[4:])]])
    return ((y-f_)**2).mean()/2


step = 1e-6
close((loss(step)-loss(-step))/(2*step),
      -sum((a*b).sum() for a, b in zip(dw+db, direction)), 1e-7)
print("Raw Gaussian network, all weight and bias derivatives: pass")

# Jacobian product on the bottleneck, including the input layer.
V = w[2]
D = np.sqrt(p)*((w[-1]*(1-h[3]**2)) @ V)
v = r[:, None] * (1-h[2]**2)*D
part = ((1+h[1] @ h[1].T) @ v)
part += ((1+x @ x.T) @ ((v @ w[1])*(1-h[1]**2))*(1-h[1]**2)) @ w[1].T
physical = h[1] @ dw[1].T + db[1] + (((x @ dw[0].T+db[0])*(1-h[1]**2)) @ w[1].T)
close(physical, part/(n*np.sqrt(p)))
print("First preactivation derivative, both lower matrices: pass")

# The exact normalized linear and remainder terms on a small cube.
# Any zonal kernel can be used to check the Fourier algebra.
A = np.exp(x @ x.T/d)
a0 = A[0].mean()
a1 = (A[0]*x[0, 0]*x[:, 0]).mean()
rho = r.mean()
chow = x.T @ r/(rho*n)
omega = (a1/a0)*(x @ chow)
assert np.min(1+omega) > 0
P = A @ v/n
C = a0*v.mean(0)
U = d*a1*((x-chow).T @ v/n)
E0 = d*(P-C-a1*x @ (x.T @ v/n))
E = (E0 - omega[:, None]*(x @ U))/(1+omega[:, None])
close(d*P/(1+omega[:, None]), d*C+x @ U+E)
print("Score renormalization and cancellation of the parallel slopes: pass")

# Parseval counts the high-degree contribution to mixed flip differences.
H = np.sign(P) @ np.sign(P).T/p
subsets = [s for j in range(d+1) for s in combinations(range(d), j)]
characters = np.column_stack([x[:, s].prod(axis=1) for s in subsets])
close(characters.T @ characters/n, np.eye(n))
coeff = characters.T @ H/n
for k in range(1, 4):
    import math
    direct = 0
    for S in combinations(range(d), k):
        diff = H
        for i in S:
            diff = diff[np.arange(n) ^ (1 << (d-1-i))] - diff
        direct += np.mean(diff**2)
    close(direct, 4**k*sum(math.comb(len(S), k)*np.mean(c**2)
                           for S, c in zip(subsets, coeff)))
print("Summed Fourier differences, orders 1 to 3: pass")

# Each coefficient at level j is Gaussian with the same variance.
# Check the Schur square used for the degree-j multiplication test.
Z = characters[:, [len(S) == 3 for S in subsets]]
Cov = Z @ Z.T/Z.shape[1]
bound = np.linalg.eigvalsh(Cov/n).max()
assert np.linalg.eigvalsh((Cov*Cov)/n).max() <= bound+1e-12
t = (x[:, [0, 1, 2]].prod(axis=1))
close((characters.T @ t/n)[[len(S) == 3 for S in subsets]] @ Z.T, t)
print("Gaussian level covariance and Schur bound: pass")

# The conditional Gaussian integration by parts for an adapted readout
# is exact for a finite sum of tanh neurons too.
feature = V * (1-h[3][0, :, None]**2)
L = np.sqrt(p/M)*feature.T
draws = 100000
values = []
for _ in range(draws//1000):
    g = rng.normal(size=(1000, M))
    state = -np.tanh(g @ L.T)
    z = np.tanh(state @ V.T + bias[2])
    lhs = (g*z).sum(axis=1)/np.sqrt(M)
    rhs = -np.sum((1-state**2)*((1-z*z) @ (V*L.T)), axis=1)/np.sqrt(M)
    values.extend(lhs-rhs)
assert abs(np.mean(values)) < 5*np.std(values)/np.sqrt(draws)
print("Gaussian integration by parts with an adaptive input, 100000 draws: pass")
