"""Exact Boolean checks and a simulation of the two-pattern integrals."""
from itertools import product
from math import sqrt, pi
import numpy as np
from numpy.polynomial.hermite_e import hermegauss

nodes, weights = hermegauss(48)
weights /= weights.sum()


def smooth(p, variance):
    h = np.zeros_like(p)
    m = np.zeros_like(p)
    for z, w in zip(nodes, weights):
        y = np.tanh(p + z*sqrt(variance))
        h += w*y
        m += w*(1-y*y)
    return h, m


def gaussian_extension(old_z, old_q, new_q, rng):
    """Append two Gaussian calls with the empirical query Gram."""
    n = len(old_z)
    coeff = (old_q @ new_q)/(old_q @ old_q)
    residual = new_q-old_q[:, None]*coeff
    transform = np.linalg.qr(residual, mode='r')
    white = rng.normal(size=new_q.shape)
    white -= old_z[:, None]*((old_z @ white)/(old_z @ old_z))
    return old_z[:, None]*coeff + np.linalg.qr(white)[0] @ transform


def gaussian_column(query, rng):
    z = rng.normal(size=len(query))
    return z*sqrt((query @ query)/(z @ z))


def estimate(depth, factor, mu=1, seed=912, n=150000):
    rng = np.random.default_rng(seed)
    def arrays():
        return [None]*(depth+1)
    a = rng.normal(size=n)
    b = [rng.normal(size=n) for _ in range(depth+1)]
    h, mask, q, z, y = [arrays() for _ in range(5)]
    p = b[1]
    variance = 1.
    for k in range(1, depth+1):
        if k > 1:
            z[k] = gaussian_column(h[k-1], rng)
            p = b[k]+factor*z[k]
        h[k], mask[k] = smooth(p, variance)
        variance = factor**2*np.mean(1-mask[k]-h[k]**2)

    q[depth] = a*mask[depth]
    for k in range(depth, 1, -1):
        y[k-1] = gaussian_column(q[k], rng)
        q[k-1] = factor*mask[k-1]*y[k-1]

    rays = np.array([1., -1.])
    phi, new_z, new_q = [arrays() for _ in range(3)]
    phi[1] = np.sign(y[1])[:, None]*rays
    for k in range(2, depth+1):
        if k == 2:
            new_z[k] = rng.normal(size=(n, 1))*rays
        else:
            new_z[k] = gaussian_extension(z[k], h[k-1], phi[k-1], rng)
        coeff = (y[k-1] @ phi[k-1])/(y[k-1] @ y[k-1])
        shift = q[k][:, None]*coeff
        phi[k] = np.tanh(b[k][:, None] + factor*(new_z[k]+shift))

    new_q[depth] = a[:, None]*(1-phi[depth]**2)
    for k in range(depth, 2, -1):
        new_y = gaussian_extension(y[k-1], q[k], new_q[k], rng)
        inputs = np.column_stack((h[k-1], phi[k-1]))
        gauss = np.column_stack((z[k], new_z[k]))
        coeff = np.linalg.lstsq(gauss, new_q[k], rcond=None)[0]
        g = factor*(new_y + inputs @ coeff)
        new_q[k-1] = g*(1-phi[k-1]**2)

    S = phi[1]
    for k in range(2, depth):
        C = 1+phi[k-1].T @ S/n
        S = np.sign(new_q[k] @ ((mu*rays[:, None]/2)*C))
    contrast = np.mean((phi[depth-1][:, 0]-phi[depth-1][:, 1])*S[:, 0])/2
    return contrast


def examples():
    x = np.array(list(product((-1., 1.), repeat=4)))
    f = x[:, 0]*(1-2*((x[:, 1] == x[:, 2]) & (x[:, 2] == x[:, 3])))
    p = x @ (x.T @ f/len(x))
    assert np.all(p == x[:, 0]/2)
    assert np.mean(f*np.sign(p)) == .5
    print("Example projection x_1/2, sign correlation 0.5")
    for k in [3, 5, 7, 9]:
        x = np.array(list(product((-1., 1.), repeat=k)))
        f = np.sign(x.sum(axis=1))
        assert np.all(np.sign(x @ (x.T @ f)) == f)
    print("Equal-weight odd majorities pass for 3,5,7,9 bits")


if __name__ == "__main__":
    examples()
    chi = sqrt(np.sum(weights*(1-np.tanh(nodes)**2)**2))
    for depth in [3, 4, 5]:
        s = .03
        for mu in [-1, 1]:
            leading = (2/pi)*(mu*s*chi)**(depth-2)
            estimate_s = estimate(depth, s, mu)
            print(f"H={depth}, s={s}, sign={mu:+}, A={estimate_s:.7g}, "
                  f"leading={leading:.7g}")
            assert .80 < estimate_s/leading < 1.20
        unit = estimate(depth, 1.)
        print(f"H={depth}, s=1, sign=+, numerical A={unit:.7g}")
    print("Numerical checks only. No assertion about unit variance.")
