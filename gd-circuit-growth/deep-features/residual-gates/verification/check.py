"""Finite checks and a two-level example. Requires Python 3 and NumPy."""
import os
for key in ("OMP_NUM_THREADS", "OPENBLAS_NUM_THREADS", "MKL_NUM_THREADS"):
    os.environ[key] = "1"

from itertools import product
import numpy as np


def cube(d):
    return np.array(list(product((-1., 1.), repeat=d)))


def parity(x):
    return x.prod(axis=-1)


def majority(x):
    return np.sign(x.sum(axis=-1))


def flipped(x):
    return parity(x) * (1 - 2 * (np.abs(x.sum(axis=-1)) == 1))


def check_gate():
    x = cube(5)
    g = flipped(x)
    b = g @ x / len(g)
    print("five-bit gate, Fourier coefficients of single bits", b)
    print("mistakes of first Fourier threshold", int(np.sum(np.sign(x @ b) != g)))
    assert np.all(b == -.25)
    pi = []
    for j in range(5):
        xp = x.copy()
        xp[:, j] *= -1
        pi.append(np.mean(flipped(xp) != g))
    print("influences", np.asarray(pi))
    assert np.all(np.array(pi) == .5)
    assert np.all(g == majority(x)*(2*(np.abs(x.sum(axis=-1)) == 5)-1))
    K = x @ x.T / 5
    for j in range(10):
        vote = (K @ g)/len(g)
        if j in (0, 1, 3, 6, 9):
            print("infinite-gain kernel depth %d, minimum signed vote %.6f" %
                  (j, np.min(vote*g)))
        K = (2/np.pi)*np.arcsin(np.clip(K, -1, 1))
    assert np.min(vote*g) > 0


def split(x):
    # Avoid cancellation when the unlearned nodes have tiny outputs.
    num = np.where(abs(x)<1e-4, x**3*(1/3+x**2*(-2/15+x**2*17/315)), x-np.tanh(x))
    return num/(1-np.tanh(1.))


def derivative(x):
    return np.tanh(x)**2/(1 - np.tanh(1.))


class Block:
    def __init__(self, rng, q, bottom, m, M, D, gain, small):
        self.bottom = bottom
        p = q if bottom else q*m
        self.U = [rng.normal(size=(M, p))*gain/np.sqrt(p)]
        self.U += [rng.normal(size=(M, M))*gain/np.sqrt(M) for _ in range(D-1)]
        self.A = rng.normal(size=(m, M))*small/np.sqrt(M)
        if not bottom:
            self.W = rng.normal(size=(m, p))/np.sqrt(p)

    def forward(self, x):
        self.x = x
        self.h = [split(x)]
        for U in self.U:
            self.h.append(np.tanh(self.h[-1] @ U.T))
        z = self.h[-1] @ self.A.T
        if not self.bottom:
            z += (x-self.h[0]) @ self.W.T
        self.out = np.tanh(z)
        return self.out

    def back(self, signal):
        d = signal*(1-self.out**2)
        self.grads = [(self.A, d.T @ self.h[-1])]
        v = d @ self.A
        for j in reversed(range(len(self.U))):
            v *= 1-self.h[j+1]**2
            self.grads.append((self.U[j], v.T @ self.h[j]))
            v = v @ self.U[j]
        v *= derivative(self.x)
        if not self.bottom:
            self.grads.append((self.W, d.T @ (self.x-self.h[0])))
            v += (d @ self.W)*(1-derivative(self.x))
        return v


class Net:
    def __init__(self, q=3, m=8, M=64, D=4, gain=7., small=1e-18, seed=413):
        self.q = q
        self.m = m
        rng = np.random.default_rng(seed)
        self.bottom = [Block(rng,q,True,m,M,D,gain,small) for _ in range(q)]
        self.root = Block(rng,q,False,m,M,D,gain,small)
        self.a = rng.normal(size=m)*np.sqrt(np.pi/2)
        self.a0 = self.a.copy()
        self.B = (self.root.W.T @ self.a).reshape(q,m)

    def forward(self, x):
        bits = np.hstack([b.forward(v) for b,v in zip(self.bottom,np.split(x,self.q,axis=1))])
        return self.root.forward(bits) @ self.a / self.m

    def loss(self, x, y):
        return np.mean((self.forward(x)-y)**2)/2

    def direction(self, x, y):
        r = (y-self.forward(x))/self.m/len(x)
        g = [(self.a, r @ self.root.out)]
        v = self.root.back(np.outer(r,self.a))
        g.extend(self.root.grads)
        for b, z in zip(self.bottom, np.split(v,self.q,axis=1)):
            b.back(z)
            g.extend(b.grads)
        return g

    def local_rule(self, x, y):
        self.forward(x)
        bits = []
        for b, B in zip(self.bottom,self.B):
            r = b.h[-1]
            vote = np.sign(r @ (r.T @ y))
            bits.append(np.outer(vote,np.sign(B)))
        self.root.forward(np.hstack(bits))
        R = self.root.h[-1]
        return np.sign(R @ (R.T @ y))


def data():
    x = cube(9)
    return x, majority(parity(x.reshape(-1,3,3)))


def check_gradients():
    x, y = data()
    net = Net(m=4, M=11, D=2, gain=1.4, small=.5)
    rng = np.random.default_rng(18)
    errors = []
    for w, direction in net.direction(x,y):
        v = rng.normal(size=w.shape)
        v /= np.linalg.norm(v)
        step = 1e-5
        w += step*v
        plus = net.loss(x,y)
        w -= 2*step*v
        minus = net.loss(x,y)
        w += step*v
        errors.append(abs((plus-minus)/(2*step)+np.sum(v*direction)))
    print("maximum directional error over all %d arrays %.3g" % (len(errors),max(errors)))
    assert max(errors) < 1e-8


def train():
    x, y = data()
    net = Net()
    G = net.local_rule(x,y)
    print("full cube of nine signs, bottom parity and top majority")
    print("m=8 M=64 D=4 gain=7 small=1e-18 common rate=1e5")
    for i in range(3):
        out = net.forward(x)
        pre = [b.out for b in net.bottom]
        bit = parity(x.reshape(-1,3,3))
        bottom_err = max(np.max(np.abs(h-np.outer(bit[:,j],np.sign(net.B[j]))))
                         for j,h in enumerate(pre))
        print("step %d, max bottom error %.5g, MSE %.5g, sign mistakes %d" %
              (i,bottom_err,np.mean((out-y)**2),np.sum(y*out <= 0)))
        if i == 2:
            break
        update = net.direction(x,y)
        print("norms of gradient at bottom A and root A %.4g %.4g" %
              (np.linalg.norm(net.bottom[0].grads[0][1]), np.linalg.norm(net.root.grads[0][1])))
        for w, v in update:
            w += 1e5*v
    print("mean absolute initial readout %.8f" % np.mean(abs(net.a0)))
    print("max prediction difference from empirical rule times readout scale %.3g" %
          np.max(abs(G*np.mean(abs(net.a0))-out)))
    assert np.all(np.sign(out)==G)
    assert np.all(out*y>0)


if __name__ == "__main__":
    check_gate()
    check_gradients()
    train()
