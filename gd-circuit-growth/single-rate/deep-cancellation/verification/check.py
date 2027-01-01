"""Finite-difference checks of the linearized upper-gradient formulas."""
import numpy as np

rng = np.random.default_rng(899)
width, layers = 96, 4
V = rng.normal(size=(layers, width, width))/np.sqrt(width)
bias = rng.normal(size=(layers, width))
a = rng.normal(size=width)
x = rng.choice([-1., 1.], width)
directions = rng.normal(size=(4, width))
labels = np.array([1., -1., 1., -1.])
U = labels @ directions/4


def evaluate(x, h):
    features = [x]
    tangents = [h]
    masks = []
    dmasks = []
    for w, b in zip(V, bias):
        y = np.tanh(w @ features[-1] + b)
        mask = 1-y*y
        dy = mask*(w @ tangents[-1])
        features.append(y)
        tangents.append(dy)
        masks.append(mask)
        dmasks.append(-2*y*dy)
    out, dout = [], []
    g, dg = a, np.zeros_like(a)
    for i in reversed(range(layers)):
        q = g*masks[i]
        dq = g*dmasks[i]+dg*masks[i]
        out.append(np.outer(q, np.append(features[i], 1.)).ravel())
        dout.append((np.outer(dq, np.append(features[i], 1.))
                     + np.outer(q, np.append(tangents[i], 0.))).ravel())
        g, dg = V[i].T @ q, V[i].T @ dq
    return np.concatenate(out), np.concatenate(dout)


base, derivative = evaluate(x, U)
assert abs(labels.sum()) < 1.e-12
assert np.allclose(derivative,
                   sum(y*evaluate(x, h)[1] for y, h in zip(labels, directions))/4)
last = None
for k in [4, 6, 8, 10, 12, 14]:
    s = 2.**(-k)
    avg = sum(y*evaluate(x+s*h, U)[0] for y, h in zip(labels, directions))/4
    error = np.linalg.norm(avg/s-derivative)/np.linalg.norm(derivative)
    print(f"sigma=2^-{k}, relative error={error:.8g}, ratio={error/s:.8g}")
    assert last is None or error < 0.30*last
    last = error
print("The signed average follows the derivative to first order.")
