"""Finite checks for gradient descent in a two-level tree. Requires NumPy."""
import os
os.environ["OPENBLAS_NUM_THREADS"] = "1"
os.environ["OMP_NUM_THREADS"] = "1"
import itertools
import numpy as np


def cube(q):
    return np.array(list(itertools.product((-1., 1.), repeat=q)))


def gate_check():
    x = cube(5)
    y = np.prod(x, axis=1)
    y[np.abs(x.sum(axis=1)) == 5] *= -1
    assert np.all(x.T @ y / 32 == -1/8)
    print("Five-bit gate correlations", x.T @ y / 32)


class Block:
    def __init__(self, rng, m, gain, beta):
        self.W = rng.normal(size=(m, 3)) / np.sqrt(3)
        self.a = rng.normal(size=m) / m
        self.gain, self.beta = gain, beta

    def forward(self, x):
        self.x = x
        self.h = np.tanh((x @ self.W.T) * self.gain)
        self.z = self.beta * x.sum(axis=1) + self.h @ self.a
        return np.clip(self.z, -1, 1)

    def backward(self, adj):
        z_adj = adj * (np.abs(self.z) < 1)
        w_adj = z_adj[:, None] * self.a * (1 - self.h**2) * self.gain
        self.grad = (w_adj.T @ self.x, self.h.T @ z_adj)
        return self.beta * z_adj[:, None] + w_adj @ self.W

    def move(self, displacements, scale):
        self.W += displacements[0] * scale
        self.a += displacements[1] * scale


def test(seed, m=64, factor=32, gain=2.5, beta=.18, rate=.8, steps=2000):
    rng = np.random.default_rng(seed)
    x = cube(3)
    idx = np.array(list(itertools.product(range(8), repeat=3)))
    labels = np.array([np.prod(x, axis=1), x[:, 1],
                       np.sign(x.sum(axis=1))])
    bits = np.stack([labels[i, idx[:, i]] for i in range(3)], axis=1)
    y = np.sign(bits.sum(axis=1))
    bottom = [Block(rng, m * factor, gain, beta) for _ in range(3)]
    root = Block(rng, m, gain, beta)
    blocks = bottom + [root]

    def evaluate(grad=False):
        leaves = np.stack([b.forward(x) for b in bottom])
        u = np.stack([leaves[i, idx[:, i]] for i in range(3)], axis=1)
        error = root.forward(u) - y
        if grad:
            child_adj = root.backward(error / len(y))
            for j, b in enumerate(bottom):
                b.backward(np.bincount(idx[:, j], weights=child_adj[:, j]))
        return (error @ error / (2*len(y)), np.max(np.abs(error)),
                np.max(np.abs(leaves - labels), axis=1))

    evaluate(True)
    worst = 0
    for b in blocks:
        for j in range(2):
            h = 1.e-6
            direction = [np.zeros_like(v) for v in b.grad]
            direction[j] = rng.normal(size=b.grad[j].shape)
            direction[j] /= np.linalg.norm(direction[j])
            tangent = np.sum(direction[j] * b.grad[j])
            b.move(direction, h)
            plus = evaluate()[0]
            b.move(direction, -2 * h)
            minus = evaluate()[0]
            b.move(direction, h)
            worst = max(worst, abs((plus - minus) / (2*h) - tangent))
    print(f"Maximum directional gradient discrepancy {worst:.3g}")
    assert worst < 1.e-6

    eta = rate / (m * factor)
    loss = []
    first = np.full(3, -1)
    print(f"seed {seed}, widths {m * factor} and {m}, rate {eta:.6g}")
    for i in range(steps + 1):
        risk, err, local = evaluate(True)
        loss.append(risk)
        first[(local == 0) & (first < 0)] = i
        if i in (0, 50, 100, 250, 500, 1000, steps):
            print(f"{i:5d}  half loss {risk:.6g}, root max error "
                  f"{err:.6g}, bottom max errors {local.round(4)}")
        if i < steps:
            for b in blocks:
                b.move(b.grad, -eta)
    assert np.all(local == 0) and err < .01
    print("First exact steps", first)
    print(f"Total upward variation {np.diff(loss).clip(0).sum():.6g}")


if __name__ == "__main__":
    gate_check()
    test(11)
