#!/usr/bin/env python3
"""Checks for Which Boolean rules does a deep tanh network learn first?
Python 3 with NumPy.
"""
from itertools import product
from math import sqrt, pi, log

import numpy as np


def constants():
    zz, aa = np.polynomial.hermite.hermgauss(110)
    zz *= sqrt(2.)
    aa /= sqrt(pi)
    v = np.tanh(zz)**2 @ aa
    k = (1-v)**2
    mu = (1-np.tanh(sqrt(v)*zz)**2) @ aa
    assert 0 < k < v < 1 and 0 < mu < 1
    omega = mu * sqrt(2/pi)
    print(f"v={v:.7f}, kappa={k:.7f}, mu={mu:.7f}, omega*={omega:.7f}")
    print(f"Leading multiplier of d R log d: {1/(2*k*omega):.7f}")
    return k, v


def finite(k):
    rng = np.random.default_rng(27)
    d, m, n = 5, 8, 13
    rscale = 2.5
    x = rng.choice([-1., 1.], size=(n, d))
    y = np.sign(x.sum(1))
    b = rng.standard_normal((m, d))/sqrt(d)
    w = rng.standard_normal((m, m))/sqrt(m)
    a = rng.standard_normal(m)/sqrt(m)
    scale = sqrt(k)/(rscale*sqrt(m*d))
    step = k/(d*rscale)
    h = np.tanh(x @ b.T)
    z = h @ w.T
    phi = np.tanh(z)
    f = scale * (phi @ a)
    r = y-f
    dz = -scale*r[:, None]*(1-phi**2)*a/n
    grad = [((dz @ w)*(1-h**2)).T @ x, dz.T @ h, -scale*(phi.T @ r)/n]

    def loss():
        pred = scale * (np.tanh(np.tanh(x @ b.T) @ w.T) @ a)
        return .5*np.mean((y-pred)**2)

    for par, g in zip((b, w, a), grad):
        eps = 1e-5
        for j in np.ndindex(par.shape):
            save = par[j]
            par[j] = save + eps
            plus = loss()
            par[j] = save - eps
            minus = loss()
            par[j] = save
            assert abs((plus-minus)/(2*eps) - g[j]) < 1e-9
    bnorm = sqrt(k*m/d)*a
    np.testing.assert_allclose(sqrt(k*m/d)*(a-grad[-1]),
                               bnorm+step*(phi.T @ r)/n, atol=1e-13)
    kernel = (h @ h.T)/m
    # Exact second preactivation change before including the B increment.
    expected = z + step*bnorm * ((d/k)*kernel @ (r[:, None]*(1-phi**2)))/n
    np.testing.assert_allclose(expected, h @ (w-grad[1]).T, atol=1e-13)
    # The constant-bit lifting preserves every sample loss and gradient.
    flip = rng.choice([-1., 1.], n)
    x *= flip[:, None]
    y *= flip
    np.testing.assert_allclose(loss(), .5*np.mean(r*r), atol=1e-13)
    hz = np.tanh(x @ b.T)
    phiz = np.tanh(hz @ w.T)
    dz2 = -scale*(y-scale*(phiz @ a))[:, None]*(1-phiz**2)*a/n
    np.testing.assert_allclose(dz2.T @ hz, grad[1], atol=1e-13)
    np.testing.assert_allclose(((dz2 @ w)*(1-hz**2)).T @ x, grad[0], atol=1e-13)
    np.testing.assert_allclose(-scale*(phiz.T @ (y-scale*(phiz @ a)))/n,
                               grad[2], atol=1e-13)
    print("Physical gradients, normalized updates and independent sign lift passed.")


def parity_spectrum():
    count = 0
    for d in range(3, 11):
        x = np.asarray(list(product([-1., 1.], repeat=d)))
        for j in range(3, 20, 2):
            u = x.mean(1)**j
            lam = np.array([(u * x[:, :k].prod(1)).mean()
                            for k in range(d+1)])
            assert min(lam) >= -1e-13
            assert max(lam[2:]-lam[:-2]) < 1e-13
            assert lam[1] <= 3/d**2 + 1e-13
            assert lam[3] <= 6/(d*(d-1)*(d-2)) + 1e-13
            count += 1
    print(f"Walsh eigenvalue bounds passed {count} tests.")


def energy():
    rng = np.random.default_rng(39)
    for _ in range(1000):
        beta = rng.standard_normal(17)
        beta *= rng.uniform(.01, .99)/np.sqrt(np.mean(beta**2))
        p = np.sqrt(np.mean(beta**2))
        phi = np.tanh(rng.normal(size=(19, len(beta))))
        f = rng.choice([-1., 1.], len(phi))
        pred = phi @ beta/len(beta)
        loss = .5*np.mean((f-pred)**2)
        h = (f-pred) @ phi/len(phi)
        drift = beta @ h/(p*len(beta))
        u = f*pred/p
        A, Q = np.mean(1-u), np.mean((1-u)**2)
        assert abs(loss-(1-p)**2/2-p*(1-p)*A-p*p*Q/2) < 1e-12
        assert abs(drift-(1-p)+(1-2*p)*A+p*Q) < 1e-12
        assert abs(drift-1+p) <= A+1e-12
    print("Radial loss and readout identities passed 1000 random tests.")


def saddle(k, v):
    # Quadrature for the limiting row ascent. The signal is a three-bit vote.
    x = np.asarray(list(product([-1., 1.], repeat=3)))
    votes = np.abs(x.sum(1))/sqrt(3)
    grid, weights = np.polynomial.hermite.hermgauss(96)
    grid = grid * sqrt(2.)
    weights /= sqrt(pi)
    q, length, b = .01, sqrt(k), .01
    step = .01
    last = 0
    for _ in range(2500):
        dev = sqrt(v-k+length**2)
        activation = np.tanh(votes[:, None]*q + grid*dev)
        corr = (activation @ weights).mean()
        grad_q = (votes*((1-activation**2) @ weights)).mean()
        grad_l = length/dev * ((1-activation**2) @ (weights*grid)).mean()
        assert corr >= last - 1e-9 and grad_q > 0 and grad_l < 1e-9
        last = corr
        b, q, length = b+step*corr, q+step*b*grad_q, length+step*b*grad_l
    assert last > .98
    print("Three-bit vote, single-neuron limiting ascent at time 25")
    print(f"correlation={last:.6f}, readout={b:.6f}, vote coefficient={q:.6f}")


if __name__ == "__main__":
    k, v = constants()
    finite(k)
    parity_spectrum()
    energy()
    saddle(k, v)
