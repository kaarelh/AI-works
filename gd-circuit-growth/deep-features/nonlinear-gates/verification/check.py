"""Finite checks for the tanh convolutional network. Run with Python 3 and NumPy."""
import os
for key in ("OMP_NUM_THREADS", "OPENBLAS_NUM_THREADS", "MKL_NUM_THREADS"):
    os.environ[key] = "1"
from itertools import product
import numpy as np


def cube(d):
    return np.asarray(list(product((-1., 1.), repeat=d)))


def parity(x):
    return x.prod(axis=-1)


def majority(x):
    return np.sign(x.sum(axis=-1))


def flipped(x):
    return parity(x) * (1 - 2 * (np.abs(x.sum(axis=-1)) == 1))


def norm(x):
    return np.linalg.norm(x.ravel())


def inspect_gate():
    u = cube(5)
    g = flipped(u)
    b = g @ u / len(g)
    print("five-bit central flip, correlations", b)
    print("mistakes of first Fourier threshold", int(np.sum(np.sign(u @ b) != g)))
    assert np.all(b == -.25)
    K = u @ u.T / 5
    for r in range(10):
        scores = (K @ g) / len(g)
        if r in (0, 1, 3, 6, 9):
            print("sign-kernel depth %d, minimum signed vote %.8f" % (r, np.min(scores*g)))
        K = np.arcsin(np.clip(K, -1, 1)) * (2/np.pi)
    assert np.min(scores*g) > 0


class Network:
    def __init__(self, q, m, M, D, G, tau, seed=44):
        self.q = q
        self.m = m
        self.G = G
        self.D = D
        self.tau = tau
        self.L = 2
        rng = np.random.default_rng(seed)
        self.W = []
        for block in range(self.L):
            for r in range(D+1):
                n_in = q*(1 if block == 0 else m) if r == 0 else M
                gain, n_out = (G, M) if r < D else (tau, m)
                self.W.append(rng.normal(size=(n_out, n_in)) * (gain / np.sqrt(n_in)))
        self.a = rng.normal(size=m)

    def forward(self, x):
        h = x[:, :, None]
        self.layers = []
        for i, W in enumerate(self.W):
            if i % (self.D+1) == 0:
                h = h.reshape(len(x), h.shape[1] // self.q, h.shape[2]*self.q)
            h_new = np.tanh(h @ W.T)
            self.layers.append((h, h_new))
            h = h_new
        return h[:, 0, :] @ self.a / self.m

    def loss(self, x, y):
        return np.mean((y - self.forward(x))**2)/2

    def negative_gradient(self, x, y, linear_above=False):
        F = self.forward(x)
        r = y if linear_above else y - F
        da = r @ self.layers[-1][1][:, 0, :] / self.m / len(x)
        signal = (r[:, None, None] * self.a[None, None, :]) / self.m / len(x)
        updates = []
        for i in reversed(range(len(self.W))):
            z, h = self.layers[i]
            signal = signal.reshape(h.shape)
            if not (linear_above and i >= self.D):
                signal *= 1 - h*h
            add = signal.reshape(-1,h.shape[-1]).T @ z.reshape(-1,z.shape[-1])
            updates.append(add)
            signal = signal @ self.W[i]
        return list(reversed(updates)), da

    def step(self, x, y, step_nr, P=500, small=1e-24):
        updates, da = self.negative_gradient(x,y)
        target = step_nr * (self.D+1) - 1
        for i, W in enumerate(self.W):
            rate = small
            if step_nr <= self.L and i//(self.D+1) == step_nr-1:
                size = P * (self.L if i == target and step_nr == self.L else 1)
                rate = size/norm(updates[target])
            W += rate * updates[i]
        self.a += (small if step_nr <= self.L else self.m) * da

    def leading_term(self, x, y_bottom, b_top):
        self.forward(x)
        # Contract the top block backwards, using b on its first convolution.
        B = self.a.copy()
        for W in reversed(self.W[self.D+2:]):
            B = W.T @ B
        B = b_top @ (self.W[self.D+1].T @ B).reshape(self.q,self.m)
        R = self.layers[self.D-1][1]
        w = np.mean(R * y_bottom[:,:,None], axis=(0,1))
        return B[:,None] * w[None,:] / self.m


def check_gradient():
    u = cube(9)
    y1 = parity(u.reshape(-1,3,3))
    y = majority(y1)
    top = cube(3)
    b = majority(top) @ top / len(top)
    net = Network(3,6,11,2,1.4,.35)
    update, da = net.negative_gradient(u,y)
    rng = np.random.default_rng(2026)
    errors = []
    for W, up in zip(net.W+[net.a], update+[da]):
        z = rng.normal(size=W.shape)
        z /= norm(z)
        step = 1e-5
        W += step*z
        plus = net.loss(u,y)
        W -= 2*step*z
        minus = net.loss(u,y)
        W += step*z
        errors.append(abs((plus-minus)/(2*step) + np.sum(z*up)))
    print("all-array maximum gradient error %.3g" % max(errors))
    assert max(errors) < 1e-8
    linear = net.negative_gradient(u,y,linear_above=True)[0][net.D]
    lead = net.leading_term(u,y1,b)
    diff = norm(linear-lead)/norm(lead)
    print("relative discrepancy for factored linear derivative %.3g" % diff)
    assert diff < 1e-10
    for _ in range(4):
        lead = net.leading_term(u,y1,b)
        act = net.negative_gradient(u,y)[0][net.D]
        print("gain %.7f, relative loss gradient discrepancy %.4g" %
              (net.tau, norm(lead-act)/norm(lead)))
        net.tau *= .1
        for W in net.W[net.D::net.D+1]:
            W *= .1


def demo():
    x = cube(9)
    y1 = parity(x.reshape(-1,3,3))
    y = majority(y1)
    net = Network(3,32,128,4,8.,1e-7)
    print("full cube, bottom parity and top majority, m=32 M=128 D=4")
    for i in range(2*net.L+1):
        out = net.forward(x)
        bits = net.layers[net.D][1]
        signs = np.sign((bits*y1[:,:,None]).mean(axis=(0,1)))
        row_err = (bits*signs*y1[:,:,None] < .99).mean(axis=-1).max()
        print("step %d, bottom worst channel fraction %.4f, MSE %.5g, mistakes %d" %
              (i, row_err, np.mean((out-y)**2), np.sum(y*out <= 0)))
        if i < 2*net.L:
            net.step(x,y,i+1)
    assert np.all(out*y > 0)


if __name__ == "__main__":
    inspect_gate()
    check_gradient()
    demo()
