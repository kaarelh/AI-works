#!/usr/bin/env python3
"""Finite checks and an illustration of the gated tree on the nine-bit cube."""
from itertools import product

import numpy as np


rng = np.random.default_rng(8569201)


def cube(k):
    return np.asarray(list(product((-1., 1.), repeat=k)))


for q in [3, 5]:
    bits = cube(q)
    gate = -bits.prod(axis=1)
    gate[np.abs(bits.sum(axis=1)) == q] *= -1
    a = (gate[:, None] * bits).mean(axis=0)
    np.testing.assert_allclose(a, 2.0 ** (2 - q))
    print(f"negative parity with unanimous exception, q={q}, singletons {a}")

# A finite difference check and training illustration. The learnable arrays
# have shape (nodes, antipodal pairs, channels). For an input at a node the
# ReLU features select at most one pair and give it a sign. The input
# Jacobian of the selected branch need not be computed, since its children
# are already saturated. The check verifies this at every evaluation.
m = 512
width = 1e-10
beta = .25
S = cube(3)[4:]
X = cube(9).reshape(-1, 3, 3)
odd = np.stack([X[:, 0, :].prod(axis=1),
                np.sign(X[:, 1, :].sum(axis=1)),
                -X[:, 2, :].prod(axis=1)], axis=1)
Y = np.sign(odd @ [1., -1., 1.])
oriented = odd * np.array([1., -1., 1.])
W = rng.normal(size=(4, len(S), m)) / np.sqrt(m)


def relu_features(r):
    gap = 3. - np.sum(r[..., None, :] * S, axis=-1)
    out = np.maximum(1. - gap / width, 0.)
    assert np.all((out == 0) | (out == 1))
    assert np.all(np.abs(r[out.any(axis=-1)]) == 1)
    return out


def features(r):
    return relu_features(r) - relu_features(-r)


low = features(X)


def evaluate(W, derivative=False):
    hidden = np.tanh(W * np.sqrt(m))
    value = 2 * hidden.mean(axis=2)
    z = beta * np.sum(X, axis=-1) + np.sum(low * value[:3], axis=-1)
    mid = np.clip(z, -1., 1.)
    high = features(mid)
    top = beta * np.sum(mid, axis=1) + np.sum(high * value[3], axis=1)
    F = np.clip(top, -1., 1.)
    residual = F - Y
    loss = .5 * np.mean(residual ** 2)
    if not derivative:
        return loss
    reverse = residual * (np.abs(top) < 1)
    grad = np.empty_like(value)
    grad[3] = np.mean(high * reverse[:, None], axis=0)
    grad[:3] = np.mean(low * ((np.abs(z) < 1) *
                         (beta * reverse[:, None]))[:, :, None], axis=0)
    gradW = grad[..., None] * (1. - hidden**2) * (2 / np.sqrt(m))
    return loss, gradW, np.max(np.abs(residual)), np.max(np.abs(mid-oriented)), high


def check_derivative(U, g):
    # This includes samples on which the active front runs through hidden
    # gates and others on which the upper residual branch is already active.
    step = 1e-7
    direction = rng.normal(size=U.shape)
    gfd = (evaluate(U + step * direction) - evaluate(U-step*direction)) / (2*step)
    err = abs(gfd-np.sum(direction*g))
    assert err < 1.e-7, err
    return err


print(f"d=9, q=3, full cube, m={m}, beta={beta}, physical rates in [.025,.05]")
loss, g, error, layererror, high = evaluate(W, True)
max_fd = check_derivative(W, g)
initial = loss
switch = None
complete = None
max_increase = 0.
for step in range(1, 5001):
    W -= rng.uniform(.025, .05) * g
    prev = loss
    loss, g, error, layererror, high = evaluate(W, True)
    max_increase = max(max_increase, loss-prev)
    if switch is None and np.any(high):
        switch = step
        max_fd = max(max_fd, check_derivative(W, g))
    if complete is None and layererror < 1.e-11:
        complete = step
        max_fd = max(max_fd, check_derivative(W, g))
    if error < .01 and complete is not None:
        break
assert complete is not None and error < .01
print(f"first upper activation {switch}, hidden signs all exact {complete}, steps {step}")
print(f"maximum directional derivative discrepancy {max_fd:.3g}")
print(f"initial and final half squared loss {initial:.6g}, {loss:.6g}")
print(f"maximum loss increase {max_increase:.6g}")
print(f"maximum final absolute error {error:.6g}")
