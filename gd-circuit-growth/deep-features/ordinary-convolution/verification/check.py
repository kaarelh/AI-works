#!/usr/bin/env python3
"""Independent finite calculations used in the tanh convolutional-tree paper."""
from itertools import product

import numpy as np

rng = np.random.default_rng(7531926)


def cube(d):
    return np.asarray(list(product((-1., 1.), repeat=d)))


def gate(inputs):
    return np.sign(inputs.sum(axis=-1))


def single_scalars(gain):
    # Gaussian integration on a pair of input corners at correlation 1/3.
    x, p = np.polynomial.hermite.hermgauss(225)
    p = p / np.sqrt(np.pi)
    x = gain * x * np.sqrt(2.)
    y = x[:, None] / 3 + np.sqrt(8 / 9) * x[None, :]
    u, v = np.tanh(x), np.tanh(y)
    M, N = 1 - u * u, 1 - v * v
    return p @ (u * u), p @ (u[:, None] * v) @ p, (
        p @ (u * u + 3 * gain**2 * M * M)), (
        p @ (u[:, None] * v + gain**2 * M[:, None] * N) @ p)


print("Gaussian quadrature and dynamics on all 16 odd gates")
patterns = np.ones((4, 3))
patterns[1:] -= 2 * np.eye(3)
for s in [1., 4.]:
    k, off, K, Off = single_scalars(s)
    assert k > 3 * off
    r = Off/K
    assert 3*r < 1
    print(f"s={s:.0f}, readout kernel gap {k-3*off:.6f}, tangent ratio {r:.6f}")
    if s > 1:
        assert r < .2
allgates = cube(4)
products = allgates[:, :, None] * allgates[:, None, :]
X = patterns @ patterns.T
r1 = single_scalars(1.)[3]/single_scalars(1.)[2]
r4 = single_scalars(4.)[3]/single_scalars(4.)[2]
parities = np.all(products == np.array([1, -1, -1, -1]) *
                  np.array([1, -1, -1, -1])[:, None], axis=(1, 2))
ratios = np.where(parities, r4, r1)
Q = products * np.where(np.eye(4), 1., ratios[:, None, None] * X)
zs = rng.normal(size=(16, 4)) * .8
for t in range(5000):
    d = 1 / np.cosh(zs)**2
    direction = np.einsum("nij,nj->ni", Q, d*(1 + .001 * np.sin(t+zs)))
    zs += .03 * direction
assert np.min(zs) > 0 and np.min(direction/d) > 0
print(f"minimum terminal signed score {np.min(zs):.5f}, "
      f"minimum direction / derivative {np.min(direction/d):.5f}")


# Gradients through an ordinary three-level tree. Each bottom block has
# its own weights, and at upper levels all nodes use a shared block.
X = rng.choice([-1., 1.], size=(40, 9, 3))
Y = gate(gate(X.prod(axis=-1).reshape(-1, 3, 3)))
m = 32
parameters = [rng.normal(size=(11, m, 3)) / np.sqrt(3*m),
              rng.normal(size=(11, m)) / np.sqrt(m)]
parameters[0][9:] *= .4
parameters[1][:9] /= np.sqrt(m)


def objective(params, grads=False):
    W, a = params
    hidden = np.tanh(np.sqrt(m) * np.einsum('bnj,nij->bni', X, W[:9]))
    H = np.tanh(np.einsum('bni,ni->bn', hidden, a[:9]))
    stored = []
    for i in [9, 10]:
        inputs = H.reshape(len(H), -1, 3)
        h = np.tanh(np.sqrt(m) * inputs @ W[i].T)
        H = np.tanh(h @ a[i])
        stored.append((inputs, h, H))
    residual = H[:, 0] - Y
    loss = .5 * np.mean(residual**2)
    if not grads:
        return loss
    dw = np.zeros_like(W)
    da = np.zeros_like(a)
    delta = residual[:, None] / len(Y)
    for i in [10, 9]:
        inputs, h, H = stored[i-9]
        delta = delta * (1-H**2)
        da[i] = np.einsum('bn,bni->i', delta, h)
        slope = delta[:, :, None] * a[i] * (1-h**2) * np.sqrt(m)
        dw[i] = np.einsum('bni,bnj->ij', slope, inputs)
        delta = (slope @ W[i]).reshape(len(Y), -1)
    delta = delta * (1-stored[0][0].reshape(len(Y), -1)**2)
    da[:9] = np.einsum('bn,bni->ni', delta, hidden)
    slope = delta[:, :, None] * a[:9] * (1-hidden**2) * np.sqrt(m)
    dw[:9] = np.einsum('bni,bnj->nij', slope, X)
    return dw, da


grad = objective(parameters, True)
maxerr = 0.
for arr in [0, 1]:
    for group in [slice(0, 9), 9, 10]:
        direction = [np.zeros_like(p) for p in parameters]
        direction[arr][group] = rng.normal(size=direction[arr][group].shape)
        h = 1e-6
        plus, minus = (objective([p + sign * h * v for p, v in zip(parameters, direction)])
                       for sign in [1., -1.])
        err = abs((plus - minus)/(2*h) - np.sum(grad[arr] * direction[arr]))
        maxerr = max(maxerr, err)
assert maxerr < 1.e-7
print(f"maximum physical-gradient discrepancy {maxerr:.3g}")


# Population votes on all 2^9 bottom signs, with the second hidden level
# tested at all corners even though its training inputs are small.
rng = np.random.default_rng(44513)
m = 128
sigma = .06
bits = cube(9)
truth = gate(gate(bits.reshape(-1, 3, 3)))
w = rng.normal(size=(2, m, 3)) * sigma / np.sqrt(3)
a = rng.normal(size=(2, m))/np.sqrt(m)
b = np.einsum("kij,ki->kj", w, a)
D = np.sign(b)
child_orientation = np.outer(D[1], D[0])
r = bits.reshape(-1, 3, 3) * child_orientation
low = np.tanh(np.tanh(r @ w[0].T) @ a[0])
mid = np.tanh(low @ w[1].T)
F = np.tanh(mid @ a[1])
reverse = (1-F**2)[:, None] * (((1-mid**2) * a[1]) @ w[1]) * (1-low**2)
corners = cube(3)


def kern(U):
    # Quadrature for the two scalar projections, reduced to correlation.
    x, p = np.polynomial.hermite.hermgauss(18)
    x, p = x*np.sqrt(2.), p/np.sqrt(np.pi)
    g = sigma * x
    N = np.linalg.norm(U, axis=1)
    dot = U @ corners.T
    c = dot / (np.sqrt(3.) * N[:, None])
    ans = np.zeros_like(c)
    s = np.sqrt(np.maximum(1. - c*c, 0.))
    for j in range(len(x)):
        y = np.tanh((sigma/np.sqrt(3.)) * N[:, None, None] *
                    (c[:, :, None]*x[j]+s[:, :, None]*x))
        term = (np.tanh(g[j])*y + (1-np.tanh(g[j])**2) *
                dot[:, :, None] * (1-y*y))
        ans += p[j]*(term @ p)
    return ans


print("initial slopes")
print(np.array2string(b, precision=5))
for i in range(3):
    c = ((truth-F) * reverse[:, i]) @ kern(r[:, i]) / len(bits)
    assert np.all(np.sign(c) == gate(corners * D[0]))
c = ((truth-F) * (1-F**2)) @ kern(low) / len(bits)
assert np.all(np.sign(c) == gate(corners * D[1]))
print("32/32 ideal second-update votes correct across four occurrences")
