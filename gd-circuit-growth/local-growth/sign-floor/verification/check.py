"""Finite checks of the Schur identity, extrapolator and Gaussian tail."""
from fractions import Fraction as F
from math import comb, sqrt, pi
import numpy as np

rng = np.random.default_rng(407)
for p in range(2, 18):
    # Lagrange coefficients at zero from the nodes 1,...,p.
    c = [F((-1)**(i-1)*comb(p, i)) for i in range(1, p + 1)]
    for j in range(p):
        assert sum(c[i - 1] * i ** j for i in range(1, p + 1)) == (j == 0)
print("Extrapolation moments vanish exactly through orders p-1 for p=2,...,17.")

d, m, n = 6, 64, 11
X = rng.choice([-1., 1.], (d, n))
A = rng.normal(size=(m, d)) / sqrt(d)
B, C = [rng.normal(size=(m, m)) / sqrt(m) for _ in range(2)]
a = rng.normal(size=m) / sqrt(m)
x, y = np.tanh(A @ X), None
y = np.tanh(B @ x)
z = np.tanh(C @ y)
b = (1 - y*y)*(C.T @ ((1-z*z)*a[:, None]))
J = np.einsum("ij,kj->ikj", b, x).reshape(m*m, n)
G = (x.T @ x)*(b.T @ b)
assert np.max(abs(J.T @ J-G)) < 1e-10
lower = np.linalg.eigvalsh(x.T @ x)[0] * np.min(np.sum(b*b, axis=0))
assert np.linalg.eigvalsh(G)[0] >= lower - 1e-9
D = rng.normal(size=B.shape)
step = 1e-6
def output(W):
    return a @ np.tanh(C @ np.tanh(W @ x))
assert np.max(abs((output(B+step*D)-output(B-step*D))/(2*step)
                  - D.ravel() @ J)) < 1e-7
print("Three hidden layers: second-matrix derivatives, Schur Gram and minimum eigenvalue bound pass.")

# Cubic Hermite tail of a unit-variance input tanh, after one layer.
u, w = np.polynomial.hermite_e.hermegauss(220)
w = w / sqrt(2*pi)
v = w @ (np.tanh(u)**2) - (w @ (u*np.tanh(u)))**2
assert .02 < v < .04
print(f"Numerical tail after the linear term of tanh: {v:.8f}.")

# Powers in the all-depth entropy estimate, avoiding limits at finite d.
for e in (F(1, 100), F(1, 10), F(1), F(3)):
    for i in range(10, 201):
        # d^b examples, d^(b+e) neurons.
        b = F(i, 10)
        width = b+e
        k = max(k for k in range(1, 27, 2) if k <= width-e/10)
        power_mu = -min(width, k+2)
        assert power_mu + max(k, b + 2*e/5, width-2*e/5) < 0
print("Entropy times Gaussian covariance has a negative exponent on the tested grid.")

# Verify the two-Laplace correction for tanh via independent quadrature.
nodes, weights = np.polynomial.laguerre.laggauss(80)
noise = np.concatenate((nodes, -nodes))
probs = np.concatenate((weights, weights)) / 2
for scale in (0.02, 0.07, 0.15):
    for s in (-2., -.4, .7, 3.):
        u = np.tanh(s + scale * (noise[:, None] + noise[None, :]))
        d2 = -2*u + 2*u**3
        d4 = 16*u - 40*u**3 + 24*u**5
        estimate = probs @ (u - 2*scale**2*d2 + scale**4*d4) @ probs
        assert abs(estimate - np.tanh(s)) < 1e-10
print("Laplace correction with the fourth derivative of tanh passes quadrature.")

# Unroll the response through the scalar readout. Here A stays fixed.
E, F = [.04*rng.normal(size=(m, m)) / sqrt(m) for _ in range(2)]
da = .04*rng.normal(size=m)/sqrt(m)
d2 = E @ x
y1 = np.tanh((B+E) @ x)
d3 = F @ y1 + C @ (y1-y)
z1 = np.tanh((C+F) @ y1)
r2 = (y1-y) - (1-y*y)*d2
r3 = (z1-z) - (1-z*z)*d3
residual = (a+da) @ z1 - a @ z - da @ z - a @ (
    (1-z*z)*(F @ y + C @ ((1-y*y)*d2)))
sources = da @ (z1-z) + a @ (r3 + (1-z*z)*(F @ (y1-y) + C @ r2))
assert np.max(abs(residual-sources)) < 1e-12
print("The nonlinear response equals the sum of the propagated quadratic terms.")

# A concrete fit by the remainder alone. Use the same last-layer row
# change across all neurons, solving for each column's preactivation offset.
R = 4*(n/m)**.25
da = R*np.ones(m)/sqrt(m)
labels = rng.choice([-1., 1.], n)
def direct(t):
    delta = np.tanh(C @ y + t) - z
    return (a+da) @ delta - a @ ((1-z*z)*t)
lo, hi = -np.ones(n), np.ones(n)
assert np.all(direct(lo) < labels) and np.all(direct(hi) > labels)
for _ in range(70):
    mid = (lo+hi)/2
    small = direct(mid) < labels
    lo, hi = np.where(small, mid, lo), np.where(small, hi, mid)
s = np.linalg.lstsq(y.T, mid, rcond=None)[0]
U = np.tile(s, (m, 1))
z1 = np.tanh((C+U) @ y)
fit = (a+da) @ z1 - a @ z - da @ z - a @ ((1-z*z)*(U @ y))
assert np.max(abs(fit-labels)) < 1e-10
print("A common row change and a readout change fit all signs with the remainder.")

# Matrix multiplicative weights transcript for a finite list of quadratic tests.
p, J, zeta = 9, 40, .12
u = rng.normal(size=p)
u /= np.linalg.norm(u)
tests = rng.normal(size=(J, p, p))
tests += tests.transpose((0, 2, 1))
tests /= np.max(abs(np.linalg.eigvalsh(tests)), axis=1)[:, None, None]
truth = np.einsum('j,ijk,k->i', u, tests, u)
Y = np.zeros((p,p))
for t in range(1 + int(4*np.log(p)/zeta**2)):
    eig, Q = np.linalg.eigh(Y)
    probs = np.exp(eig - np.max(eig))
    sigma = (Q * (probs/probs.sum())) @ Q.T
    err = truth - np.einsum('ijk,kj->i', tests, sigma)
    j = np.argmax(abs(err))
    if abs(err[j]) <= zeta:
        break
    Y += (zeta/2) * np.sign(err[j]) * tests[j]
assert np.max(abs(err)) <= zeta
print(f"All {J} quadratic tests pass after {t} index-and-sign updates.")
