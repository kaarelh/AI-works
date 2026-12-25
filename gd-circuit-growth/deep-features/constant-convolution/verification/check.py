"""Finite checks for the hard-tanh convolution paper. Only NumPy is needed."""
import os
os.environ['OPENBLAS_NUM_THREADS'] = '1'
os.environ['OMP_NUM_THREADS'] = '1'
import itertools
from math import comb
import numpy as np


def cube(q):
    return np.array(list(itertools.product((-1., 1.), repeat=q)))


def clip(x):
    return np.clip(x, -1, 1)


def gaussian_kernel():
    # Condition on one normal. Integrate the second clipped conditional
    # normal using a tensor-product normal quadrature.
    t, weight = np.polynomial.hermite_e.hermegauss(180)
    weight = weight / weight.sum()
    p = 1 / 3
    diag = weight @ clip(t)**2
    corr = (weight * clip(t)) @ clip(p * t[:, None]
                                    + np.sqrt(1 - p*p) * t[None, :]) @ weight
    print(f"Bottom kernel by quadrature: diagonal {diag:.4f}, "
          f"off-diagonal magnitude {corr:.4f}, gap {diag-3*corr:.4f}")
    assert diag > 3*corr > 0


def majority_balance(q):
    # Simulate the population signed coefficient update, with fixed
    # illustrative constants and all possible local sign patterns.
    rng = np.random.default_rng(123 + q)
    p = cube(q)
    p = p[p.sum(axis=1) > 0]
    rho = comb(q-1, (q-1)//2) / 2**(q-1)
    assert np.allclose(p.mean(axis=0), rho)
    assert np.isclose((p.sum(axis=1) == 1).mean(), q * rho * 2 / (q+1))
    w = rng.uniform(0, .01, size=q)
    eta = .004
    mu = .04
    for i in range(50000):
        z = p @ w
        assert min(z) > -1
        if min(z) >= 1:
            break
        w += eta * (((z < 1) * (1 - mu*z)) @ p) / len(p)
    assert min(p @ w) >= 1
    print(f"Gate q={q:2d}: elapsed {eta*i:.3f}, "
          f"max coefficient error {max(abs(w-1)):.4g}")


class Block:
    def __init__(self, rng, width, hidden_gain, output_gain):
        self.W = rng.normal(size=(width, 3)) / np.sqrt(3)
        self.a = rng.normal(size=width) / np.sqrt(width)
        self.g = hidden_gain
        self.b = output_gain

    def forward(self, u):
        self.u = u
        self.raw = self.g * (u @ self.W.T)
        self.H = clip(self.raw)
        self.Z = self.b * (self.H @ self.a)
        return clip(self.Z)

    def backward(self, incoming):
        multiplier = self.b * incoming * (np.abs(self.Z) < 1)
        dz = self.g * multiplier[:, None] * self.a * (np.abs(self.raw) < 1)
        self.grad = [dz.T @ self.u, self.H.T @ multiplier]
        return dz @ self.W


def check_network():
    # A smaller height and milder gains than the asymptotic proof.
    # Separate filters at the bottom. A shared filter above them.
    rng = np.random.default_rng(444)
    n = 192
    x = rng.choice((-1., 1.), size=(n, 9, 3))
    bits = np.prod(x, axis=-1)
    y = np.sign(np.sign(bits.reshape(n, 3, 3).sum(axis=-1)).sum(axis=-1))
    bottom = [Block(rng, 30, 1, .25) for _ in range(9)]
    mid = Block(rng, 25, .4, 1)
    top = Block(rng, 12, .4, 1)

    def loss(backprop=False):
        h = np.stack([b.forward(x[:, j]) for j, b in enumerate(bottom)], axis=1)
        u = mid.forward(h.reshape(3*n, 3)).reshape(n, 3)
        error = top.forward(u) - y
        if backprop:
            z = top.backward(error/n)
            g = mid.backward(z.ravel()).reshape(n, 9)
            for j, b in enumerate(bottom):
                b.backward(g[:, j])
        return error @ error / (2*n)

    loss(True)
    worst = 0
    for block in bottom + [mid, top]:
        for param, grad in zip((block.W, block.a), block.grad):
            v = rng.normal(size=param.shape)
            v /= np.linalg.norm(v)
            tangent = (v * grad).sum()
            step = 1.e-6
            param += step * v
            plus = loss()
            param -= 2 * step * v
            minus = loss()
            param += step * v
            worst = max(worst, abs((plus - minus) / (2 * step) - tangent))
    print(f"Three-level network, worst gradient difference {worst:.3g}")
    assert worst < 1.e-6


if __name__ == '__main__':
    gaussian_kernel()
    for q in (3, 5, 7, 9, 11):
        majority_balance(q)
    check_network()
