"""Finite tests for the three-hidden-layer calculation. Python + NumPy."""

from itertools import product
import numpy as np

rng = np.random.default_rng(1533)
m, d = 128, 6
X = np.array(list(product((-1., 1.), repeat=d))).T
f = np.sign(np.sum(X[::2]*X[1::2], axis=0))
n = X.shape[1]
B = (X*f)@X.T/n
assert np.allclose(np.diag(B), 0)
assert np.allclose(2*B, np.eye(d)[np.arange(d) ^ 1])
assert np.allclose(X@f, 0)
assert sum(f) == 0
W = rng.normal(size=(m, d))/np.sqrt(d)
U2, U3 = rng.normal(size=(2, m, m))
V2, V3 = U2/np.sqrt(m), U3/np.sqrt(m)
b1, b2, b3 = rng.normal(size=(3, m, 1))
a = rng.normal(size=(m, 1))


def fields(h1, readout):
    h2 = np.tanh(V2@h1+b2)
    h3 = np.tanh(V3@h2+b3)
    q3 = readout*(1-h3*h3)
    q2 = (V3.T@q3)*(1-h2*h2)
    q1 = (V2.T@q2)*(1-h1*h1)
    return h2, h3, q3, q2, q1


def reference(w, readout):
    h1 = np.tanh(w@X+b1)
    old = fields(h1, readout)
    G = np.sqrt(d)*old[-1]@X.T/n
    s = np.sign(G@B@X)
    h2, h3, q3, q2, _ = fields(s, readout)
    K = s.T@s/m
    S2 = np.sign((q2*f)@(1+K)/n)
    S3 = np.sign(q3@f/n)
    assert np.all(np.abs(s) == 1)
    assert np.all(np.abs(S2) == 1)
    assert np.all(np.abs(S3) == 1)
    return G, s, h2, h3, q2, q3, S2, S3, h2.T@S2/m


forward = reference(W, a)
flipped = reference(-W, -a)
for field, image, sign in zip(forward, flipped, [1,1,1,1,-1,-1,-1,-1,-1]):
    np.testing.assert_allclose(field, sign*image, atol=2e-13)
print("Every first signal and forward field is unchanged under the paired flip.")
print("Every upper reverse field, second sign and cross-time overlap flips.")

# Cross-check the simultaneous gradient formulas, using raw U parameters.
L, eta = 1.75, 0.12
D = L*eta
h1 = np.tanh(W@X+b1)
h2, h3, q3, q2, q1 = fields(h1, a)
residual = f - (a.T@h3).ravel()/(m*L)
parameters = [W,b1,U2,b2,U3,b3,a]
increments = [D*(q1*residual)@X.T/n, D*q1@residual[:,None]/n,
              D*(q2*residual)@h1.T/(n*np.sqrt(m)), D*q2@residual[:,None]/n,
              D*(q3*residual)@h2.T/(n*np.sqrt(m)), D*q3@residual[:,None]/n,
              D*h3@residual[:,None]/n]


def objective(w, b, u, c, v, e, a):
    h = np.tanh(w@X+b)
    h = np.tanh(u@h/np.sqrt(m)+c)
    h = np.tanh(v@h/np.sqrt(m)+e)
    return .5*np.mean((a.T@h/(m*L)-f)**2)


for i, x in enumerate(parameters):
    delta = rng.normal(size=x.shape)
    step = 1e-5
    plus, minus = parameters.copy(), parameters.copy()
    plus[i] = x+step*delta
    minus[i] = x-step*delta
    observed = (objective(*plus)-objective(*minus))/(2*step)
    expected = -np.sum(delta*increments[i])/(m*eta*L**2)
    np.testing.assert_allclose(observed, expected, rtol=2e-6, atol=2e-9)
print("All seven raw parameter blocks passed directional finite differences.")
