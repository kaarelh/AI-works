"""Finite checks for the tanh convolution paper. Only NumPy is needed."""
import os
os.environ['OPENBLAS_NUM_THREADS'] = '1'
os.environ['OMP_NUM_THREADS'] = '1'
import itertools
from math import comb
import numpy as np


def cube(q):
    return np.array(list(itertools.product((-1., 1.), repeat=q)))


def activation(x):
    return np.tanh(x)


def gaussian_kernel():
    # Condition on one normal. Integrate the second conditional
    # normal using a tensor-product normal quadrature.
    t, weight = np.polynomial.hermite_e.hermegauss(180)
    weight = weight / weight.sum()
    p = 1 / 3
    diag = weight @ activation(t)**2
    corr = (weight * activation(t)) @ activation(p * t[:, None]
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
    mu = 0.
    for i in range(6500):
        z = p @ w
        h = np.tanh(z)
        psi = (1 - mu * h) * (1 - h*h)
        w += eta * ((psi @ p) / len(p))
    assert min(p @ w) > .5
    print(f"Gate q={q:2d}: min score {min(p @ w):.4f}, "
          f"coefficient spread {np.ptp(w):.4g}")


def weighted_slices(q=13):
    # Conditional moments on the smallest positive slice, with
    # a less symmetric weight vector than in weighted_run().
    k = np.resize(np.array([1., 2., 3., 2., 1., 1.]), q)
    assert k.sum() % 2 == 1
    p = cube(q)
    p = p[p @ k == 1]
    avg = p.mean(axis=0)
    basis = np.linalg.qr(k[:, None], mode='complete')[0][:, 1:]
    cov = (p @ basis).T @ (p @ basis) / len(p)
    eig = np.linalg.eigvalsh(cov)
    print(f"Weighted q={q}, margin 1: max conditional mean error "
          f"{max(abs(avg - k / (k @ k))):.4f}, orthogonal second "
          f"moments [{min(eig):.4f}, {max(eig):.4f}]")
    assert min(eig) > .8 and max(eig) < 1.4
    assert min(avg) > 0


def weighted_run(q, root):
    # Keep two populations of coefficients, so the full expectation
    # reduces exactly to counts instead of enumerating all 2^q signs.
    # Work with signed votes (positive margins only).
    a, b = q // 2 + 1, q // 2
    k = np.array([1., 3.])
    p = np.array([(2*i-a, 2*j-b) for i in range(a+1)
                                  for j in range(b+1)
                                  if (2*i-a) + 3*(2*j-b) > 0])
    count = np.array([comb(a, (i+a)//2)*comb(b, (j+b)//2)
                      for i,j in p], dtype=float)
    prob = count * (2. ** (1-q))
    assert np.isclose(prob.sum(), 1)
    row = p / np.array([a, b])
    w = np.array([.0007, .0001])
    eta = .10
    for t in range(24000):
        z = p @ w
        h = np.tanh(z)
        psi = (1 - int(root) * h) * (1 - h*h)
        w += eta * ((prob * psi) @ row)
    recovered = np.round(w / w.min())
    print(f"Weighted q={q}, root={str(root):5s}: slope ratio {w[1]/w[0]:.5f}, "
          f"min score {min(p @ w):.5f}")
    assert np.allclose(recovered, k)
    assert min(p @ w) > 0


class Block:
    def __init__(self, rng, width, hidden_gain, output_gain):
        self.W = rng.normal(size=(width, 3)) / np.sqrt(3)
        self.a = rng.normal(size=width) / np.sqrt(width)
        self.g = hidden_gain
        self.b = output_gain

    def forward(self, u):
        self.u = u
        self.raw = self.g * (u @ self.W.T)
        self.H = activation(self.raw)
        self.Z = self.b * (self.H @ self.a)
        return activation(self.Z)

    def backward(self, incoming):
        multiplier = self.b * incoming * (1 - np.tanh(self.Z)**2)
        dz = self.g * multiplier[:, None] * self.a * (1 - np.tanh(self.raw)**2)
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


def finite_run(seed=4, m=512, top_width=32, gain=.35, steps=8000):
    x = cube(3)
    loc = np.array(list(itertools.product(range(8), repeat=3)))
    y0 = np.stack([x.prod(axis=1), np.sign(x.sum(axis=1)), -x[:, 1]])
    y = np.sign(np.stack([y0[j, loc[:, j]] for j in range(3)]).sum(axis=0))
    rng = np.random.default_rng(seed)
    bottom = [Block(rng, m, 1, gain) for _ in range(3)]
    top = Block(rng, top_width, gain, 1)
    orient = np.sign(top.W.T @ top.a)
    losses = []
    for t in range(steps+1):
        z = np.stack([b.forward(x) for b in bottom])
        u = np.stack([z[j, loc[:, j]] for j in range(3)], axis=1)
        error = top.forward(u) - y
        losses.append(error @ error / (2 * len(y)))
        if t in (0, 100, 500, 2000, steps):
            acc = np.min((orient[:, None] * y0) * z)
            print(f"{t:5d} half loss {losses[-1]:.6f}, min hidden score "
                  f"{acc:.4f}, max prediction error {max(abs(error)):.4f}")
        if t == steps:
            break
        adj = top.backward(error / len(y))
        for j, b in enumerate(bottom):
            b.backward(np.bincount(loc[:, j], weights=adj[:, j]))
        for b in bottom + [top]:
            b.W -= b.grad[0] / m
            b.a -= b.grad[1] / m
    assert acc > 0 and max(abs(error)) < 1 and np.diff(losses).max() < 0
    print(f"Largest loss change {np.diff(losses).max():.4g}")


if __name__ == '__main__':
    gaussian_kernel()
    for q in (3, 5, 7, 9, 11):
        majority_balance(q)
    weighted_slices()
    for root in (False, True):
        weighted_run(51, root)
        weighted_run(101, root)
    check_network()
    finite_run()
