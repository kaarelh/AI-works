"""Finite examples for the Gaussian shift and its decomposition.

The first test checks the relative score contraction and the rotated
noise formula for a nonsymmetric linear shift. The second checks the
state held fixed during a perturbation of a four-hidden-layer network.
Requires Python and NumPy.
"""

import numpy as np
from itertools import product

rng = np.random.default_rng(5341)
norm = np.linalg.norm

# For U=A X, the law of Y_t is N(0,C_t). Compute conditional
# expectations as Gaussian regressions. Use the coordinates (X,Z).
A = rng.normal(size=(5, 5))/3
I = np.eye(5)
for t in (0.01, 0.3, 2.0):
    a, b = np.exp(-t), np.sqrt(-np.expm1(-2*t))
    Y = np.hstack([a*(I+A), b*I])
    Zp = np.hstack([b*I, -a*I])
    C = Y@Y.T
    score = I-np.linalg.inv(C)
    obs = a*np.hstack([A, np.zeros_like(A)]) + a/b*Zp
    np.testing.assert_allclose(score, obs@Y.T@np.linalg.inv(C), atol=1e-11)
    C2 = a*a*C+b*b*I
    np.testing.assert_allclose(I-np.linalg.inv(C2),
                               a*a*score@C@np.linalg.inv(C2), atol=1e-11)
print("Gaussian relative score and contraction identities passed.")

m, d, H = 41, 4, 4
X = np.array(list(product([-1., 1.], repeat=d))).T
y = X[0]*X[1]
n = y.size
D = d**.7
eta = .125
L = D/eta
w0 = rng.normal(size=(m, d))/np.sqrt(d)
b0 = rng.normal(size=(H, m, 1))
a0 = rng.normal(size=(m, 1))
G = rng.normal(size=(H-1, m, m))
R = rng.normal(size=G.shape)
root = np.sqrt(m)


def fields(first, U, b, a):
    h = [first]
    for l in range(1, H):
        h.append(np.tanh(U[l-1]@h[l-1]/root+b[l]))
    q = [None]*H
    q[-1] = a*(1-h[-1]**2)
    for l in reversed(range(H-1)):
        q[l] = (U[l].T@q[l+1]/root)*(1-h[l]**2)
    return h, q


def gradient(w, U, b, a):
    h, q = fields(np.tanh(w@X+b[0]), U, b, a)
    res = y - (a.T@h[-1]).ravel()/(m*L)
    dw = D*(q[0]*res)@X.T/n
    db = np.stack([D*u@res[:, None]/n for u in q])
    da = D*h[-1]@res[:, None]/n
    dU = np.stack([D*(q[l]*res)@h[l-1].T/(n*root)
                   for l in range(1, H)])
    return dw, dU, db, da


dw, dU, db, da = gradient(w0, G, b0, a0)
w1, b1, a1 = w0+dw, b0+db, a0+da
U2 = G+dU + gradient(w1, G+dU, b1, a1)[1]
q0 = fields(np.tanh(w0@X+b0[0]), G, b0, a0)[1][0]
projection = (X*y)@X.T/n
v = projection@X
v /= norm(v, axis=0)
first = np.tanh(d*np.sqrt(d)*q0@X.T@v/n)


def shifted(Gp):
    # w1, b1, a1 and first are held fixed.
    P = gradient(w0, Gp, b0, a0)[1]
    Q = gradient(w1, Gp+P, b1, a1)[1]
    h, q = fields(first, Gp, b0, a0)
    J = np.stack([D*(q[l]*y)@h[l-1].T/(n*root)
                  for l in range(1, H)])
    return P+Q-J, J


u, J = shifted(G)
np.testing.assert_allclose(U2, G+u+J, atol=1e-12)
assert max(np.linalg.matrix_rank(j, tol=1e-10) for j in J) <= 4
print("All raw upper matrices equal the starting Gaussian plus the two shift terms.")
step = 2.e-5
first_diff = (shifted(G+step*R)[0]-shifted(G-step*R)[0])/(2*step)
second_diff = (shifted(G+step/2*R)[0]-shifted(G-step/2*R)[0])/step
assert norm(first_diff-second_diff) < 1.e-6*norm(first_diff)
print("Frozen-state directional difference stabilized for all three upper matrices.")

# Reverse-field discrepancy as a sum of scalar preactivation gradients.
# Each tuple is (first weights, list of raw matrices, biases, readout).
def forward(params, x, inactive, prescribed):
    w, matrices, biases, readout = params
    h, masks = [], []
    for j in range(H):
        z = w@x if j == 0 else matrices[j-1]@h[j-1]/root
        v = np.tanh(z+biases[j])
        mask = 1-v**2
        v[inactive[j]] = prescribed[j][inactive[j]]
        mask[inactive[j]] = 0.
        h.append(v)
        masks.append(mask)
    g, q = [None]*H, [None]*H
    for j in reversed(range(H)):
        g[j] = readout if j == H-1 else matrices[j].T@q[j+1]/root
        q[j] = masks[j]*g[j]
    return h, masks, g, q


def affine_gradient(x, hidden, adjoints):
    parts = [adjoints[0]@x.T]
    for j in range(1, H):
        parts.append(adjoints[j]@hidden[j-1].T/root)
    parts += adjoints
    return np.concatenate([p.ravel() for p in parts])


actual = (w0, G, b0, a0)
other = tuple(p + .05*rng.normal(size=p.shape) for p in actual)
inactive = rng.random(b0.shape) < .3
inactive[0] = False
prescribed = rng.choice([-1., 1.], size=b0.shape)
x = X[:, :1]
hidden, masks, reverse, q = forward(actual, x, inactive & False, prescribed)
h, mm, gg, qq = forward(other, x, inactive, prescribed)
kept = affine_gradient(x, h, [q[j]-qq[j] for j in range(H)])
rebuilt = np.zeros_like(kept)
for l in range(H):
    source = (masks[l]-mm[l])*reverse[l]
    if l == H-1:
        source += mm[l]*(actual[-1]-other[-1])
    else:
        source += mm[l]*((G[l]-other[1][l]).T@q[l+1]/root)
    for i in range(m):
        adjoints = [np.zeros((m, 1)) for _ in range(H)]
        adjoints[l][i] = 1.
        for j in reversed(range(l)):
            adjoints[j] = mm[j]*(other[1][j].T@adjoints[j+1]/root)
        rebuilt += source[i, 0]*affine_gradient(x, h, adjoints)
np.testing.assert_allclose(kept, rebuilt, atol=1e-11)
print("Gradient discrepancy from all reverse fields equals the source-weighted atom sum.")
